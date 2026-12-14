#!/usr/bin/env python3
"""Trains the tutor model: question → engine command.

    python3 train.py --data ../data/intents.jsonl --tok tokenizer.json --steps 6000
    python3 train.py --export ckpt.pt --out tutor.mbai     # int8 weights for the app

Validation uses phrasings the model never saw in training (one held out per command and
language), so the score measures understanding, not memory.
"""
import argparse
import json
import math
import random
import struct
import time

import torch
import torch.nn.functional as F

from model import Config, Tutor
from tokenizer import BOS, EOS, PAD, SEP, Tokenizer


def load(path, tok, ctx):
    rows = [json.loads(l) for l in open(path, encoding="utf-8")]
    # The last phrasing of each (lang, command) family is kept out of training.
    last = {}
    for r in rows:
        lang, cmd, i = r["tpl"].split("|")
        last[(lang, cmd)] = max(last.get((lang, cmd), 0), int(i))
    train, held = [], []
    for r in rows:
        lang, cmd, i = r["tpl"].split("|")
        q, c = tok.encode(r["q"]), tok.encode(r["call"])
        seq = [BOS] + q + [SEP] + c + [EOS]
        if len(seq) > ctx:
            continue
        item = (seq, len(q) + 2, r)
        (held if last[(lang, cmd)] > 0 and int(i) == last[(lang, cmd)] else train).append(item)
    return train, held


def batch(items, device):
    t = max(len(s) for s, _, _ in items)
    x = torch.full((len(items), t), PAD, dtype=torch.long)
    y = torch.full((len(items), t), -100, dtype=torch.long)
    for i, (s, start, _) in enumerate(items):
        x[i, :len(s)] = torch.tensor(s)
        # Loss only on the command and its end mark.
        tgt = s[1:] + [PAD]
        for j in range(start - 1, len(s) - 1):
            y[i, j] = tgt[j]
    return x.to(device), y.to(device)


def exact_match(model, tok, items, device, n=300):
    model.eval()
    ok = 0
    sample = items[:n]
    for s, start, r in sample:
        out = model.generate(s[:start], EOS)
        ok += tok.decode(out) == r["call"]
    model.train()
    return ok / max(1, len(sample))


def train(a):
    device = "cuda" if torch.cuda.is_available() else "cpu"
    tok = Tokenizer.load(a.tok)
    c = Config(vocab=len(tok.vocab), ctx=a.ctx, d=a.d, layers=a.layers, heads=a.heads)
    tr, held = load(a.data, tok, c.ctx)
    random.Random(0).shuffle(tr)
    val = tr[: len(tr) // 50]
    tr = tr[len(tr) // 50:]
    print(f"{device}: {len(tr)} train, {len(val)} val, {len(held)} held-out phrasings")
    model = Tutor(c).to(device)
    print(f"{sum(p.numel() for p in model.parameters()) / 1e6:.2f}M parameters")
    opt = torch.optim.AdamW(model.parameters(), lr=a.lr, weight_decay=0.05, betas=(0.9, 0.98))
    r = random.Random(1)
    t0 = time.time()
    for step in range(1, a.steps + 1):
        lr = a.lr * min(1, step / 300) * 0.5 * (1 + math.cos(math.pi * min(1, step / a.steps)))
        for g in opt.param_groups:
            g["lr"] = lr
        x, y = batch(r.sample(tr, a.batch), device)
        loss = F.cross_entropy(model(x).flatten(0, 1), y.flatten(), ignore_index=-100)
        opt.zero_grad(set_to_none=True)
        loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        if step % a.every == 0 or step == a.steps:
            em_v = exact_match(model, tok, val, device, 200)
            em_h = exact_match(model, tok, held, device, 300)
            print(f"step {step}  loss {loss.item():.4f}  exact: seen phrasings {em_v:.1%}, new phrasings {em_h:.1%}  ({time.time() - t0:.0f}s)", flush=True)
            torch.save({"config": c.__dict__, "model": model.state_dict()}, a.ckpt)
    return model


# ---- export: the binary format read by the Rust engine -------------------------------------
#
# "MBAI" u32 version=1, u32 vocab, ctx, d, layers, heads; then the tensors in a fixed order.
# A matrix is i8 values (row-major, rows = outputs) preceded by one f32 scale per row;
# vectors (biases, norms) are f32. Then the tokenizer (see the end of `export`).

def export(ckpt, out, tok_path="tokenizer.json"):
    st = torch.load(ckpt, map_location="cpu")
    c = Config(**st["config"])
    w = st["model"]
    buf = bytearray(b"MBAI" + struct.pack("<6I", 1, c.vocab, c.ctx, c.d, c.layers, c.heads))

    def mat(t):
        t = t.float()
        scale = t.abs().amax(dim=1).clamp(min=1e-8) / 127
        q = torch.round(t / scale[:, None]).clamp(-127, 127).to(torch.int8)
        buf.extend(scale.numpy().astype("<f4").tobytes())
        buf.extend(q.numpy().tobytes())

    def vec(t):
        buf.extend(t.float().numpy().astype("<f4").tobytes())

    mat(w["tok.weight"])
    mat(w["pos.weight"])
    for i in range(c.layers):
        p = f"blocks.{i}."
        vec(w[p + "ln1.weight"]); vec(w[p + "ln1.bias"])
        mat(w[p + "qkv.weight"]); vec(w[p + "qkv.bias"])
        mat(w[p + "proj.weight"]); vec(w[p + "proj.bias"])
        vec(w[p + "ln2.weight"]); vec(w[p + "ln2.bias"])
        mat(w[p + "fc.weight"]); vec(w[p + "fc.bias"])
        mat(w[p + "out.weight"]); vec(w[p + "out.bias"])
    vec(w["ln.weight"]); vec(w["ln.bias"])
    # Tokenizer: tokens (u32 length + UTF-8), then merges as pairs of token ids, by rank.
    tok = Tokenizer.load(tok_path)
    buf.extend(struct.pack("<I", len(tok.vocab)))
    for t in tok.vocab:
        b = t.encode("utf-8")
        buf.extend(struct.pack("<I", len(b)) + b)
    buf.extend(struct.pack("<I", len(tok.merges)))
    for a_, b_ in tok.merges:
        buf.extend(struct.pack("<II", tok.id[a_], tok.id[b_]))
    open(out, "wb").write(buf)
    print(f"{out}: {len(buf) / 1e6:.2f} MB")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--data")
    ap.add_argument("--tok", default="tokenizer.json")
    ap.add_argument("--steps", type=int, default=6000)
    ap.add_argument("--batch", type=int, default=128)
    ap.add_argument("--lr", type=float, default=1e-3)
    ap.add_argument("--ctx", type=int, default=192)
    ap.add_argument("--d", type=int, default=256)
    ap.add_argument("--layers", type=int, default=6)
    ap.add_argument("--heads", type=int, default=8)
    ap.add_argument("--every", type=int, default=500)
    ap.add_argument("--ckpt", default="ckpt.pt")
    ap.add_argument("--export")
    ap.add_argument("--out", default="tutor.mbai")
    a = ap.parse_args()
    if a.export:
        export(a.export, a.out, a.tok)
    else:
        train(a)
