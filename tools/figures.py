"""Figures of the physics-chemistry and natural-science lessons, written as SVG into
app/assets/figures/. Graphs are computed from the lessons' own formulas and numbers (the
worked examples), diagrams are drawn by hand. Labels are symbols and numbers only, so one
figure serves the three languages; the captions (FIGURES) carry the words.

    python3 tools/figures.py      (also run by tools/lessons.py)
"""

import math
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "app" / "assets" / "figures"
W, H = 360, 240
INK, BLUE, RED, GREEN, GREY, ORANGE = "#1f2933", "#1d4ed8", "#c2410c", "#15803d", "#9aa5b1", "#b45309"


def L(fr, ar, en):
    return {"fr": fr, "ar": ar, "en": en}


def svg(body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" '
            f'font-family="sans-serif" font-size="12">'
            f'<rect width="{W}" height="{H}" rx="10" fill="#ffffff"/>{body}</svg>')


def text(x, y, s, color=INK, size=12, anchor="middle", weight="normal", italic=False):
    st = ' font-style="italic"' if italic else ""
    return f'<text x="{x:.1f}" y="{y:.1f}" fill="{color}" font-size="{size}" text-anchor="{anchor}" font-weight="{weight}"{st}>{s}</text>'


def line(x1, y1, x2, y2, color=INK, w=1.5, dash=None):
    d = f' stroke-dasharray="{dash}"' if dash else ""
    return f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{color}" stroke-width="{w}"{d}/>'


def arrow(x1, y1, x2, y2, color=INK, w=2, head=8):
    a = math.atan2(y2 - y1, x2 - x1)
    p1 = (x2 - head * math.cos(a - 0.4), y2 - head * math.sin(a - 0.4))
    p2 = (x2 - head * math.cos(a + 0.4), y2 - head * math.sin(a + 0.4))
    return line(x1, y1, x2, y2, color, w) + f'<polygon points="{x2:.1f},{y2:.1f} {p1[0]:.1f},{p1[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}" fill="{color}"/>'


def poly(pts, color=BLUE, w=2.2, fill="none", close=False):
    tag = "polygon" if close else "polyline"
    return f'<{tag} points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="{fill}" stroke="{color}" stroke-width="{w}" stroke-linejoin="round"/>'


class Plot:
    """Axes in a box; maps data (x, y) to pixels."""

    def __init__(self, x0, x1, y0, y1, box=(46, 18, 340, 200)):
        self.x0, self.x1, self.y0, self.y1 = x0, x1, y0, y1
        self.l, self.t, self.r, self.b = box

    def px(self, x):
        return self.l + (x - self.x0) / (self.x1 - self.x0) * (self.r - self.l)

    def py(self, y):
        return self.b - (y - self.y0) / (self.y1 - self.y0) * (self.b - self.t)

    def axes(self, xlabel, ylabel, xticks=(), yticks=()):
        ox = self.px(max(self.x0, min(0, self.x1)))
        oy = self.py(max(self.y0, min(0, self.y1)))
        s = arrow(self.l, oy, self.r + 8, oy, INK, 1.3, 6) + arrow(ox, self.b, ox, self.t - 8, INK, 1.3, 6)
        s += text(self.r + 6, oy + 16, xlabel, anchor="end", italic=True) + text(ox + 6, self.t - 4, ylabel, anchor="start", italic=True)
        for v, lab in xticks:
            s += line(self.px(v), oy - 3, self.px(v), oy + 3) + text(self.px(v), oy + 15, lab, size=11)
        for v, lab in yticks:
            s += line(ox - 3, self.py(v), ox + 3, self.py(v)) + text(ox - 6, self.py(v) + 4, lab, size=11, anchor="end")
        return s

    def curve(self, f, n=200, color=BLUE, a=None, b=None):
        a = self.x0 if a is None else a
        b = self.x1 if b is None else b
        pts = [(self.px(a + (b - a) * k / n), self.py(f(a + (b - a) * k / n))) for k in range(n + 1)]
        return poly(pts, color)

    def guide(self, x, y, color=GREY):
        """Dashed lines from a point to both axes."""
        ox, oy = self.px(max(self.x0, min(0, self.x1))), self.py(max(self.y0, min(0, self.y1)))
        return line(self.px(x), self.py(y), self.px(x), oy, color, 1, "4 3") + line(self.px(x), self.py(y), ox, self.py(y), color, 1, "4 3")


# ---- physics ------------------------------------------------------------------------------

def incline():
    a = math.radians(30)
    x0, y0, x1 = 40, 210, 320
    y1 = y0 - (x1 - x0) * math.tan(a)
    s = poly([(x0, y0), (x1, y0), (x1, y1)], INK, 1.6, "#eef2f7", True)
    s += f'<path d="M {x0 + 42} {y0} A 42 42 0 0 0 {x0 + 42 * math.cos(a):.1f} {y0 - 42 * math.sin(a):.1f}" fill="none" stroke="{INK}"/>' + text(x0 + 56, y0 - 8, "α", size=14)
    # Block on the slope.
    cx, cy = 185, y0 - (185 - x0) * math.tan(a)
    ux, uy = math.cos(a), -math.sin(a)  # along the slope, up
    nx, ny = -math.sin(a), -math.cos(a)  # normal, outward
    w, h = 44, 28
    corners = [(cx - ux * w / 2, cy - uy * w / 2), (cx + ux * w / 2, cy + uy * w / 2)]
    corners += [(corners[1][0] + nx * h, corners[1][1] + ny * h), (corners[0][0] + nx * h, corners[0][1] + ny * h)]
    s += poly(corners, INK, 1.6, "#dbe4f0", True)
    gx, gy = cx + nx * h / 2, cy + ny * h / 2
    s += arrow(gx, gy, gx, gy + 70, RED) + text(gx + 10, gy + 72, "P", RED, 14, "start", "bold")
    s += arrow(gx, gy, gx + nx * 62, gy + ny * 62, GREEN) + text(gx + nx * 66 - 4, gy + ny * 66, "R", GREEN, 14, "end", "bold")
    px_, py_ = gx - ux * 35, gy - uy * 35
    s += arrow(gx, gy, px_, py_, ORANGE, 2) + text(px_ - 6, py_ + 16, "P·sin α", ORANGE, 12, "end")
    s += arrow(cx + ux * 40, cy + uy * 40 - 40, cx + ux * 80, cy + uy * 80 - 40, BLUE) + text(cx + ux * 84, cy + uy * 84 - 44, "x", BLUE, 13, "start", italic=True)
    return svg(s)


def projectile():
    v0, al, g = 20, math.radians(45), 9.8
    D = v0 ** 2 * math.sin(2 * al) / g
    Hm = (v0 * math.sin(al)) ** 2 / (2 * g)
    p = Plot(0, 46, 0, 14)
    f = lambda x: -g * x * x / (2 * v0 ** 2 * math.cos(al) ** 2) + x * math.tan(al)
    s = p.axes("x (m)", "y (m)", [(20.4, "20,4"), (D, "40,8")], [(Hm, "10,2")])
    s += p.curve(f, a=0, b=D)
    s += p.guide(D / 2, Hm) + text(p.px(D / 2), p.py(Hm) - 8, "H", RED, 13, weight="bold")
    s += arrow(p.px(0), p.py(0), p.px(7), p.py(7), RED) + text(p.px(7.5), p.py(7.6), "v₀", RED, 13, "start", "bold")
    s += f'<path d="M {p.px(4):.1f} {p.py(0):.1f} A 26 26 0 0 0 {p.px(2.9):.1f} {p.py(2.8):.1f}" fill="none" stroke="{INK}"/>' + text(p.px(5.2), p.py(1.2), "α", size=13)
    s += line(p.px(0), p.py(0) + 22, p.px(D), p.py(0) + 22, GREEN, 1.2) + text(p.px(D / 2), p.py(0) + 34, "D", GREEN, 13, weight="bold")
    return svg(s)


def spring():
    Xm, w = 0.02, 10
    T0 = 2 * math.pi / w
    p = Plot(0, 1.4, -0.026, 0.026, box=(46, 60, 340, 220))
    s = p.axes("t (s)", "x (m)", [(T0 / 2, "T₀/2"), (T0, "T₀ ≈ 0,63"), (2 * T0, "2T₀")], [(Xm, "Xm"), (-Xm, "-Xm")])
    s += p.curve(lambda t: Xm * math.cos(w * t), n=300)
    # The spring pendulum above the graph.
    y = 24
    s += line(20, y - 14, 20, y + 14, INK, 3)
    zig = [(20, y)] + [(30 + 8 * k, y + (8 if k % 2 else -8)) for k in range(12)] + [(126, y)]
    s += poly(zig, INK, 1.5)
    s += poly([(126, y - 12), (160, y - 12), (160, y + 12), (126, y + 12)], INK, 1.5, "#dbe4f0", True) + text(143, y + 4, "m", size=12, italic=True)
    s += text(78, y - 12, "k", size=12, italic=True)
    s += arrow(170, y, 205, y, BLUE, 1.6, 6) + text(210, y + 4, "x", BLUE, 12, "start", italic=True)
    return svg(s)


def rc():
    E, tau = 12, 0.01
    p = Plot(0, 0.05, 0, 14, box=(196, 22, 340, 205))
    s = p.axes("t (s)", "uC (V)", [(tau, "τ")], [(E, "E"), (0.63 * E, "0,63E")])
    s += p.curve(lambda t: E * (1 - math.exp(-t / tau)))
    s += line(p.px(0), p.py(E), p.r, p.py(E), GREY, 1, "4 3")
    s += line(p.px(0), p.py(0), p.px(tau), p.py(E), RED, 1.2, "5 3")
    s += p.guide(tau, 0.63 * E, ORANGE)
    # The circuit on the left: E, switch K, R, C in series.
    s += poly([(20, 60), (20, 180), (110, 180), (110, 60), (20, 60)], INK, 1.5)
    s += f'<rect x="10" y="111" width="20" height="16" fill="#ffffff"/>' + line(10, 112, 30, 112, INK, 3) + line(14, 124, 26, 124, INK, 2) + text(36, 122, "E", size=13, anchor="start", weight="bold")
    s += f'<rect x="47" y="53" width="36" height="14" fill="#ffffff" stroke="{INK}" stroke-width="1.5"/>' + text(65, 47, "R", size=13, weight="bold")
    s += f'<rect x="98" y="108" width="24" height="24" fill="#ffffff" stroke="none"/>' + line(98, 116, 122, 116, INK, 2.5) + line(98, 124, 122, 124, INK, 2.5) + text(128, 124, "C", size=13, anchor="start", weight="bold")
    s += f'<rect x="52" y="174" width="26" height="12" fill="#ffffff"/>' + line(52, 180, 74, 170, INK, 1.8) + text(64, 198, "K", size=12)
    return svg(s)


def titration():
    Ca, Va, Cb, pKa = 0.1, 0.020, 0.1, 4.8
    Ka, Kw = 10 ** -pKa, 1e-14

    def pH(vb):
        v = vb / 1000
        tot = Va + v
        ca, na = Ca * Va / tot, Cb * v / tot
        lo, hi = 0.0, 14.0
        for _ in range(80):  # charge balance: [Na+] + [H3O+] = [OH-] + [A-]
            m = (lo + hi) / 2
            h = 10 ** -m
            f = na + h - Kw / h - ca * Ka / (Ka + h)
            lo, hi = (m, hi) if f > 0 else (lo, m)
        return (lo + hi) / 2

    p = Plot(0, 30, 0, 14)
    s = p.axes("Vb (mL)", "pH", [(10, "VbE/2"), (20, "VbE = 20")], [(pKa, "pKa"), (7, "7"), (12, "12")])
    s += p.curve(pH, n=400, a=0.05)
    s += p.guide(10, pH(10), ORANGE) + p.guide(20, pH(20), RED)
    s += f'<circle cx="{p.px(20):.1f}" cy="{p.py(pH(20)):.1f}" r="4" fill="{RED}"/>' + text(p.px(20) + 8, p.py(pH(20)) + 4, "E", RED, 13, "start", "bold")
    s += f'<circle cx="{p.px(10):.1f}" cy="{p.py(pH(10)):.1f}" r="4" fill="{ORANGE}"/>'
    return svg(s)


def decay():
    p = Plot(0, 4.3, 0, 1.15)
    s = p.axes("t", "N", [(1, "t½"), (2, "2t½"), (3, "3t½")], [(1, "N₀"), (0.5, "N₀/2"), (0.25, "N₀/4")])
    s += p.curve(lambda t: 2 ** -t)
    s += p.guide(1, 0.5, ORANGE) + p.guide(2, 0.25, ORANGE) + p.guide(3, 0.125, GREY)
    return svg(s)


def wave():
    p = Plot(0, 2.3, -1.5, 1.5, box=(30, 30, 340, 200))
    s = p.axes("x", "y", [], [(1, "A"), (-1, "-A")])
    s += p.curve(lambda x: math.sin(2 * math.pi * x), n=300)
    y = p.py(1) - 10
    s += arrow(p.px(0.25), y, p.px(1.25), y, RED, 1.5, 6) + arrow(p.px(1.25), y, p.px(0.25), y, RED, 1.5, 6) + text(p.px(0.75), y - 6, "λ", RED, 15, weight="bold")
    s += line(p.px(0.25), p.py(1), p.px(0.25), y - 4, GREY, 1, "3 3") + line(p.px(1.25), p.py(1), p.px(1.25), y - 4, GREY, 1, "3 3")
    return svg(s)


def young():
    s = line(70, 20, 70, 220, INK, 4)
    for y0, y1 in [(20, 98), (106, 134), (142, 220)]:
        s += line(70, y0, 70, y1, INK, 4)
    s += f'<rect x="66" y="98" width="8" height="8" fill="#ffffff"/><rect x="66" y="134" width="8" height="8" fill="#ffffff"/>'
    s += text(58, 106, "S₁", size=12, anchor="end") + text(58, 142, "S₂", size=12, anchor="end")
    s += line(84, 102, 84, 138, ORANGE, 1.3) + text(90, 124, "a", ORANGE, 13, "start", italic=True)
    s += arrow(10, 120, 50, 120, RED, 2, 7) + text(16, 110, "λ", RED, 14, "start", weight="bold")
    s += line(300, 20, 300, 220, INK, 2)
    for k in range(-4, 5):  # bright fringes every i
        yk = 120 + 22 * k
        s += f'<rect x="303" y="{yk - 5}" width="30" height="10" fill="{BLUE}" opacity="{0.9 - 0.1 * abs(k):.2f}"/>'
    s += line(74, 102, 300, 164, GREY, 1, "4 3") + line(74, 138, 300, 164, GREY, 1, "4 3")
    s += f'<circle cx="300" cy="164" r="3" fill="{RED}"/>' + text(296, 178, "M", RED, 12, "end")
    s += line(74, 230 - 8, 300, 230 - 8, GREEN, 1.2) + text(187, 234 - 18, "D", GREEN, 13, weight="bold")
    s += line(340, 120, 340, 142, ORANGE, 2) + text(345, 135, "i", ORANGE, 14, "start", "bold", True)
    return svg(s)


def levels():
    s = ""
    E = {n: -13.6 / n ** 2 for n in range(1, 6)}
    py = lambda e: 30 + (-e) / 13.6 * 190
    for n, e in E.items():
        s += line(90, py(e), 250, py(e), INK, 1.6)
        if n <= 3:
            s += text(84, py(e) + 4, f"n = {n}", size=11, anchor="end") + text(256, py(e) + 4, f"{e:.2f} eV".replace(".", ","), size=11, anchor="start")
    s += line(90, py(0) - 8, 250, py(0) - 8, GREY, 1.2, "4 3") + text(84, py(0) - 10, "n = ∞", size=11, anchor="end") + text(256, py(0) - 10, "0 eV", size=11, anchor="start")
    s += arrow(150, py(E[3]), 150, py(E[2]), RED, 2.2) + text(144, (py(E[3]) + py(E[2])) / 2 + 4, "658 nm", RED, 11, "end")
    s += arrow(200, py(E[2]), 200, py(E[1]), BLUE, 2.2) + text(206, (py(E[2]) + py(E[1])) / 2 + 4, "UV", BLUE, 11, "start")
    s += arrow(120, py(E[1]), 120, py(0) - 8, GREY, 1.4) + text(114, 120, "13,6 eV", GREY, 10, "end")
    return svg(s)


def photoelectric():
    h, e = 6.63e-34, 1.6e-19
    W0 = 2.3  # eV
    nu0 = W0 * e / h / 1e14  # in 10^14 Hz
    p = Plot(0, 13.5, -3, 3)
    s = p.axes("ν (10¹⁴ Hz)", "Ec max (eV)", [(nu0, "ν₀ ≈ 5,56"), (10, "10")], [(-W0, "-W₀"), (1.84, "1,84")])
    s += p.curve(lambda v: h * v * 1e14 / e - W0, a=0, b=nu0, color=GREY)
    s += p.curve(lambda v: h * v * 1e14 / e - W0, a=nu0, b=12.5)
    s += p.guide(10, h * 1e15 / e - W0, ORANGE)
    s += text(p.px(8.4), p.py(2.2), "pente h", INK, 11, "end")
    return svg(s)


def lorentz():
    s = ""
    for x in range(30, 340, 34):
        for y in range(26, 230, 34):
            s += line(x - 4, y - 4, x + 4, y + 4, GREY, 1.2) + line(x - 4, y + 4, x + 4, y - 4, GREY, 1.2)
    s += text(338, 18, "B", GREY, 14, "end", "bold")
    cx, cy, r = 180, 124, 78
    s += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{BLUE}" stroke-width="2.2"/>'
    s += f'<circle cx="{cx}" cy="{cy}" r="2.5" fill="{INK}"/>' + text(cx + 6, cy + 16, "O", size=12, anchor="start")
    mx, my = cx, cy - r
    s += f'<circle cx="{mx}" cy="{my}" r="5" fill="{RED}"/>' + text(mx - 8, my - 8, "e⁻", RED, 12, "end")
    s += arrow(mx, my, mx + 60, my, GREEN) + text(mx + 64, my + 4, "v", GREEN, 14, "start", "bold")
    s += arrow(mx, my, mx, my + 46, RED) + text(mx + 8, my + 46, "F", RED, 14, "start", "bold")
    s += line(cx, cy, cx + r * math.cos(0.6), cy + r * math.sin(0.6), ORANGE, 1.2, "4 3") + text(cx + 40, cy + 40, "R", ORANGE, 13, weight="bold")
    return svg(s)


def rails():
    s = ""
    for x in range(40, 330, 30):
        for y in range(40, 210, 30):
            s += line(x - 4, y - 4, x + 4, y + 4, GREY, 1.2) + line(x - 4, y + 4, x + 4, y - 4, GREY, 1.2)
    s += text(338, 22, "B", GREY, 14, "end", "bold")
    s += line(30, 60, 330, 60, INK, 3) + line(30, 180, 330, 180, INK, 3) + line(30, 60, 30, 180, INK, 3)
    s += line(200, 52, 200, 188, RED, 6)
    s += arrow(206, 120, 270, 120, GREEN) + text(272, 124, "v", GREEN, 14, "start", "bold")
    s += line(222, 60, 222, 180, ORANGE, 1.2) + text(228, 160, "l", ORANGE, 15, "start", "bold", True)
    s += text(200, 205, "e = B·l·v", INK, 13)
    return svg(s)


# ---- natural sciences -----------------------------------------------------------------------

def action_potential():
    def v(t):  # schematic shape in mV, t in ms (stimulus at 1 ms)
        if t < 1:
            return -70
        u = t - 1
        up = 100 * math.exp(-((u - 0.6) / 0.28) ** 2)
        down = -12 * math.exp(-((u - 1.6) / 0.55) ** 2)
        return -70 + up + down

    p = Plot(0, 5, -90, 45)
    s = p.axes("t (ms)", "V (mV)", [(1, "1"), (2, "2"), (3, "3"), (4, "4")], [(30, "+30"), (-70, "-70")])
    s += p.curve(v, n=400)
    s += line(p.px(0), p.py(-70), p.r, p.py(-70), GREY, 1, "4 3")
    s += arrow(p.px(1), p.py(-88), p.px(1), p.py(-74), RED, 1.6, 6)
    for x, y, n in [(1.12, 14, "1"), (2.08, 14, "2"), (2.75, -86, "3"), (4.2, -64, "4")]:
        s += f'<circle cx="{p.px(x):.1f}" cy="{p.py(y):.1f}" r="9" fill="#fff7ed" stroke="{ORANGE}"/>' + text(p.px(x), p.py(y) + 4, n, ORANGE, 11, weight="bold")
    return svg(s)


def cycle():
    p = Plot(0, 31, 0, 1.15)
    s = p.axes("j", "", [(1, "1"), (14, "14"), (28, "28")], [])
    lh = lambda d: 0.08 + 0.9 * math.exp(-((d - 14) / 0.9) ** 2)
    oes = lambda d: 0.1 + 0.55 * math.exp(-((d - 12.5) / 2.6) ** 2) + 0.28 * math.exp(-((d - 21) / 3.5) ** 2)
    prog = lambda d: 0.05 + 0.6 * math.exp(-((d - 21) / 3.6) ** 2)
    s += p.curve(lh, n=300, color=RED) + p.curve(oes, n=300, color=BLUE) + p.curve(prog, n=300, color=GREEN)
    s += line(p.px(14), p.py(0), p.px(14), p.py(1.1), GREY, 1, "4 3")
    s += text(p.px(15), p.py(0.95), "LH", RED, 12, "start", "bold") + text(p.px(9), p.py(0.6), "œ", BLUE, 13, weight="bold")
    s += text(p.px(23.5), p.py(0.62), "P", GREEN, 13, weight="bold")
    return svg(s)


def punnett():
    s = ""
    x0, y0, c = 120, 60, 70
    for i in range(3):
        s += line(x0, y0 + c * i, x0 + 2 * c, y0 + c * i, INK, 1.4) + line(x0 + c * i, y0, x0 + c * i, y0 + 2 * c, INK, 1.4)
    s += text(x0 - 40, y0 - 18, "♀ \\ ♂", size=13)
    for k, g in enumerate(["A", "a"]):
        s += text(x0 + c * k + c / 2, y0 - 14, f"({g})", BLUE, 15, weight="bold")
        s += text(x0 - 22, y0 + c * k + c / 2 + 5, f"({g})", RED, 15, weight="bold")
    cells = [["AA", "Aa"], ["Aa", "aa"]]
    for i in range(2):
        for j in range(2):
            fill = "#dcfce7" if cells[i][j] != "aa" else "#fee2e2"
            s += f'<rect x="{x0 + c * j + 2}" y="{y0 + c * i + 2}" width="{c - 4}" height="{c - 4}" fill="{fill}"/>'
            s += text(x0 + c * j + c / 2, y0 + c * i + c / 2 - 2, cells[i][j], INK, 15, weight="bold")
            s += text(x0 + c * j + c / 2, y0 + c * i + c / 2 + 16, "[A]" if cells[i][j] != "aa" else "[a]", GREEN if cells[i][j] != "aa" else RED, 12)
    s += text(180, 226, "[A] : 3/4   [a] : 1/4", INK, 14, weight="bold")
    return svg(s)


def section():
    def fold(y, x):
        return y + 18 * math.sin((x - 20) / 320 * 2 * math.pi)

    s = ""
    layers = [("A", "#e7d3b0", 190), ("B", "#cfe0c3", 158), ("C", "#d6d3ea", 126)]
    top = 100
    xs = [20 + 4 * k for k in range(81)]
    bounds = [[fold(y, x) for x in xs] for _, _, y in layers] + [[fold(top, x) for x in xs]]
    for i, (name, color, _) in enumerate(layers):
        lower = list(zip(xs, bounds[i]))
        upper = list(zip(xs, bounds[i + 1]))
        s += poly(lower + upper[::-1], INK, 1, color, True)
        s += text(40, (bounds[i][5] + bounds[i + 1][5]) / 2 + 4, name, INK, 13, weight="bold")
    s += poly([(20, 220), (340, 220), (340, bounds[0][-1]), *list(zip(xs, bounds[0]))[::-1]], INK, 1, "#bfbfbf", True)
    # Erosion surface cuts the fold flat at y = 92, then layer D on top.
    s += f'<rect x="20" y="60" width="320" height="34" fill="#f6e7c1" stroke="{INK}"/>' + text(40, 82, "D", INK, 13, weight="bold")
    s += line(20, 94, 340, 94, RED, 2, "6 3")
    s += line(230, 94, 270, 220, INK, 2.5) + text(276, 210, "F", INK, 14, "start", "bold")
    return svg(s)


FIGURES = {
    "newton": [("incline.svg", L("Plan incliné : le poids P, la réaction R et la composante P·sin α le long du plan.", "المستوي المائل: الثقل P ورد الفعل R والمركبة P·sin α على طول المستوي.", "Inclined plane: weight P, reaction R and the component P·sin α along the slope."))],
    "projectile": [("projectile.svg", L("Trajectoire parabolique pour v₀ = 20 m/s et α = 45° : flèche H ≈ 10,2 m, portée D ≈ 40,8 m.", "المسار المكافئ من أجل v₀ = 20 m/s و α = 45°: الذروة H ≈ 10,2 m والمدى D ≈ 40,8 m.", "Parabolic path for v₀ = 20 m/s and α = 45°: height H ≈ 10.2 m, range D ≈ 40.8 m."))],
    "oscillators": [("spring.svg", L("Pendule élastique et son élongation x(t) = 0,02·cos(10t) : amplitude Xm, période T₀ ≈ 0,63 s.", "النواس المرن ومطاله x(t) = 0,02·cos(10t): السعة Xm والدور T₀ ≈ 0,63 s.", "Spring pendulum and its displacement x(t) = 0.02·cos(10t): amplitude Xm, period T₀ ≈ 0.63 s."))],
    "rc_rl": [("rc.svg", L("Circuit RC et charge du condensateur (E = 12 V, τ = 10 ms) : à t = τ, uC = 63 % de E ; la tangente à l'origine coupe uC = E en t = τ.", "الدارة RC وشحن المكثفة (E = 12 V و τ = 10 ms): عند t = τ يكون uC = 63 % من E؛ والمماس عند المبدأ يقطع uC = E عند t = τ.", "RC circuit and capacitor charging (E = 12 V, τ = 10 ms): at t = τ, uC = 63 % of E; the tangent at the origin meets uC = E at t = τ."))],
    "acids": [("titration.svg", L("Dosage d'un acide faible (Ca = 0,1 mol/L, Va = 20 mL, pKa = 4,8) par la soude (Cb = 0,1 mol/L) : équivalence E à VbE = 20 mL, et pH = pKa à la demi-équivalence.", "معايرة حمض ضعيف (Ca = 0,1 mol/L و Va = 20 mL و pKa = 4,8) بالصودا (Cb = 0,1 mol/L): التكافؤ E عند VbE = 20 mL، و pH = pKa عند نصف التكافؤ.", "Titration of a weak acid (Ca = 0.1 mol/L, Va = 20 mL, pKa = 4.8) by sodium hydroxide (Cb = 0.1 mol/L): equivalence E at VbE = 20 mL, and pH = pKa at half-equivalence."))],
    "nuclear": [("decay.svg", L("Décroissance radioactive : le nombre de noyaux est divisé par 2 à chaque demi-vie t½.", "التناقص الإشعاعي: يقسم عدد الأنوية على 2 بعد كل عمر نصف t½.", "Radioactive decay: the number of nuclei halves every half-life t½."))],
    "waves": [("wave.svg", L("Onde sinusoïdale : λ est la distance entre deux points qui vibrent en phase, A l'amplitude.", "موجة جيبية: λ هي المسافة بين نقطتين تهتزان على توافق في الطور، و A السعة.", "Sine wave: λ is the distance between two points vibrating in phase, A the amplitude."))],
    "young": [("young.svg", L("Fentes de Young : deux fentes S₁ et S₂ distantes de a, un écran à la distance D, des franges brillantes espacées de i = λD/a.", "شقا يونغ: شقان S₁ و S₂ بينهما a، وشاشة على بعد D، وهدب مضيئة بينها i = λD/a.", "Young's slits: two slits S₁ and S₂ a apart, a screen at distance D, bright fringes spaced i = λD/a."))],
    "levels": [("levels.svg", L("Niveaux d'énergie de l'hydrogène, En = -13,6/n² eV : la transition 3 → 2 émet la raie rouge (≈ 658 nm), les transitions vers n = 1 émettent dans l'UV.", "مستويات طاقة الهيدروجين En = -13,6/n² eV: الانتقال 3 ← 2 يبعث الخط الأحمر (≈ 658 nm)، والانتقالات نحو n = 1 تبعث في فوق البنفسجي.", "Hydrogen energy levels, En = -13.6/n² eV: the 3 → 2 transition emits the red line (≈ 658 nm), transitions to n = 1 emit UV."))],
    "photoelectric": [("photoelectric.svg", L("Ec max = hν - W₀ (W₀ = 2,3 eV) : une droite de pente h ; aucun électron n'est émis sous la fréquence seuil ν₀.", "Ec max = hν - W₀ (W₀ = 2,3 eV): مستقيم ميله h؛ لا ينبعث أي إلكترون تحت تواتر العتبة ν₀.", "Ec max = hν - W₀ (W₀ = 2.3 eV): a line of slope h; no electron comes out below the threshold frequency ν₀."))],
    "lorentz": [("lorentz.svg", L("Électron dans un champ B uniforme (entrant) : la force F, perpendiculaire à v, le fait tourner sur un cercle de rayon R.", "إلكترون في حقل B منتظم (داخل): القوة F العمودية على v تجعله يدور على دائرة نصف قطرها R.", "Electron in a uniform field B (into the page): the force F, perpendicular to v, turns it on a circle of radius R."))],
    "induction": [("rails.svg", L("Rails de Laplace : la tige de longueur l glisse à la vitesse v dans B (entrant), une f.é.m. e = B·l·v apparaît.", "سكتا لابلاس: الساق ذات الطول l تنزلق بسرعة v في B (داخل)، فتظهر ق.م.ك e = B·l·v.", "Laplace rails: the rod of length l slides at speed v in B (into the page), and an emf e = B·l·v appears."))],
    "nerve": [("action_potential.svg", L("Potentiel d'action (schéma) : 1 dépolarisation (entrée de Na⁺), 2 repolarisation (sortie de K⁺), 3 hyperpolarisation, 4 retour au repos (-70 mV). La flèche rouge marque la stimulation.", "كمون العمل (رسم تخطيطي): 1 زوال الاستقطاب (دخول Na⁺)، 2 عودة الاستقطاب (خروج K⁺)، 3 فرط الاستقطاب، 4 العودة إلى الراحة (-70 mV). السهم الأحمر يشير إلى التنبيه.", "Action potential (diagram): 1 depolarisation (Na⁺ in), 2 repolarisation (K⁺ out), 3 hyperpolarisation, 4 back to rest (-70 mV). The red arrow marks the stimulus."))],
    "reproduction": [("cycle.svg", L("Cycle de 28 jours (schéma) : œstrogènes (œ) en phase folliculaire, pic de LH qui déclenche l'ovulation vers le 14ᵉ jour, progestérone (P) du corps jaune ensuite.", "دورة 28 يوما (رسم تخطيطي): الأستروجينات (œ) في الطور الجريبي، ذروة LH التي تحدث الإباضة حوالي اليوم 14، ثم البروجسترون (P) من الجسم الأصفر.", "28-day cycle (diagram): oestrogens (œ) in the follicular phase, the LH surge that triggers ovulation around day 14, then progesterone (P) from the corpus luteum."))],
    "monohybrid": [("punnett.svg", L("Échiquier de croisement Aa × Aa : 3/4 de phénotype dominant [A], 1/4 de récessif [a].", "شبكة التزاوج Aa × Aa: 3/4 نمط ظاهري سائد [A] و 1/4 متنح [a].", "Punnett square Aa × Aa: 3/4 dominant phenotype [A], 1/4 recessive [a]."))],
    "geology": [("section.svg", L("Coupe : couches A, B, C plissées puis recoupées par la faille F, surface d'érosion (rouge), puis couche D horizontale : discordance.", "مقطع: طبقات A و B و C مطوية ثم قطعها الفالق F، ثم سطح تعرية (أحمر)، ثم الطبقة D أفقية: عدم توافق.", "Cross-section: layers A, B, C folded then cut by fault F, an erosion surface (red), then flat layer D: an unconformity."))],
}

DRAW = {"incline.svg": incline, "projectile.svg": projectile, "spring.svg": spring, "rc.svg": rc, "titration.svg": titration,
        "decay.svg": decay, "wave.svg": wave, "young.svg": young, "levels.svg": levels, "photoelectric.svg": photoelectric,
        "lorentz.svg": lorentz, "rails.svg": rails, "action_potential.svg": action_potential, "cycle.svg": cycle,
        "punnett.svg": punnett, "section.svg": section}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in DRAW.items():
        (OUT / name).write_text(draw(), encoding="utf-8")
    missing = [f for figs in FIGURES.values() for f, _ in figs if f not in DRAW]
    assert not missing, missing
    print(f"{len(DRAW)} figures → {OUT}")


if __name__ == "__main__":
    main()
