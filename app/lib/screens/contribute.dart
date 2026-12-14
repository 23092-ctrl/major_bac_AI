// "Help translate into Hassaniya": Hassaniya is barely written and no AI model knows it, so
// its sentences come from the people who speak it. One sentence at a time, kept on the phone,
// sent in one tap (WhatsApp, e-mail…) to be merged with tools/hassaniya.py collect.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n.dart';

class ContributeScreen extends StatefulWidget {
  const ContributeScreen({super.key});

  @override
  State<ContributeScreen> createState() => _ContributeScreenState();
}

class _ContributeScreenState extends State<ContributeScreen> {
  List<List<String>> _todo = [];
  Map<String, String> _done = {};
  int _at = 0;
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<File> _file() async => File('${(await getApplicationSupportDirectory()).path}/mey_contrib.json');

  Future<void> _load() async {
    final todo = (jsonDecode(await rootBundle.loadString('assets/mey_todo.json')) as List).map((e) => (e as List).cast<String>()).toList();
    var done = <String, String>{};
    try {
      final f = await _file();
      if (f.existsSync()) done = ((jsonDecode(await f.readAsString()) as Map)['sentences'] as Map).cast<String, String>();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _todo = todo;
      _done = done;
      _at = todo.indexWhere((t) => !done.containsKey(t[0])).clamp(0, todo.length);
    });
  }

  Future<void> _save() async {
    await (await _file()).writeAsString(jsonEncode({'app': 'MajorBacAI', 'lang': 'mey', 'v': 1, 'sentences': _done}));
  }

  static Set<String> _marks(String s) => RegExp(r'\{\d\}').allMatches(s).map((m) => m[0]!).toSet();

  Future<void> _next({bool skip = false}) async {
    if (_at >= _todo.length) return;
    final t = _input.text.trim();
    if (!skip) {
      if (t.isEmpty) return;
      // The formulas ({0}, {1}…) must stay in the sentence.
      if (!_marks(t).containsAll(_marks(_todo[_at][1]))) {
        setState(() => _error = tr('mey.marks'));
        return;
      }
      _done[_todo[_at][0]] = t;
      await _save();
    }
    _input.clear();
    setState(() {
      _error = null;
      _at = _nextFree(_at + 1);
    });
  }

  int _nextFree(int from) {
    for (var i = from; i < _todo.length; i++) {
      if (!_done.containsKey(_todo[i][0])) return i;
    }
    return _todo.length;
  }

  Future<void> _send() async {
    await _save();
    // A name of its own, so files sent by different people do not overwrite each other.
    final dir = await getTemporaryDirectory();
    final out = File('${dir.path}/majorbac_hassaniya_${DateTime.now().millisecondsSinceEpoch}.json');
    await (await _file()).copy(out.path);
    await SharePlus.instance.share(ShareParams(files: [XFile(out.path, mimeType: 'application/json')], text: tr('mey.share_text')));
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('mey.title'))),
      body: _todo.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              Text(tr('mey.why'), style: tt.bodyMedium),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: _done.length / _todo.length, minHeight: 6, borderRadius: BorderRadius.circular(3)),
              const SizedBox(height: 4),
              Text('${_done.length} ${tr('mey.count')}', style: tt.labelMedium),
              const SizedBox(height: 16),
              if (_at < _todo.length) ...[
                Card(
                  elevation: 0,
                  color: cs.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('العربية', style: tt.labelMedium!.copyWith(color: cs.primary), textDirection: TextDirection.rtl),
                      Text(isolateMath(_todo[_at][1]), style: tt.titleMedium, textDirection: TextDirection.rtl),
                      if (_todo[_at][2].isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(_todo[_at][2], style: tt.bodySmall, textDirection: TextDirection.ltr),
                      ],
                    ]),
                  ),
                ),
                if (_marks(_todo[_at][1]).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(tr('mey.marks'), style: tt.bodySmall)),
                const SizedBox(height: 12),
                TextField(
                  controller: _input,
                  textDirection: TextDirection.rtl,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(labelText: tr('mey.yours'), border: const OutlineInputBorder(), errorText: _error),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  TextButton(onPressed: () => _next(skip: true), child: Text(tr('mey.skip'))),
                  const Spacer(),
                  FilledButton.icon(onPressed: _next, icon: const Icon(Icons.check), label: Text(tr('mey.save'))),
                ]),
              ] else
                Text(tr('mey.all_done'), style: tt.titleMedium),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _done.isEmpty ? null : _send,
                icon: const Icon(Icons.send),
                label: Text('${tr('mey.send')} (${_done.length})'),
              ),
              const SizedBox(height: 8),
              Text(tr('mey.privacy'), style: tt.bodySmall),
            ]),
    );
  }
}
