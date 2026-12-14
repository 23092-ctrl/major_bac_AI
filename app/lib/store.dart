// Progress, kept on the phone in a small JSON file: quiz results per chapter, the series,
// the language and the bac date.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'curriculum.dart';

class Store extends ChangeNotifier {
  Store._(this._file, this._data);
  final File _file;
  final Map<String, dynamic> _data;

  static Future<Store> open() async {
    final dir = await getApplicationSupportDirectory();
    final f = File('${dir.path}/progress.json');
    Map<String, dynamic> data = {};
    try {
      if (f.existsSync()) data = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      // A damaged file starts over rather than blocking the app.
    }
    return Store._(f, data);
  }

  Future<void> _save() async {
    notifyListeners();
    try {
      await _file.writeAsString(jsonEncode(_data));
    } catch (_) {}
  }

  String get series => _data['series'] as String? ?? 'C';
  set series(String s) {
    _data['series'] = s;
    _save();
  }

  /// Subject shown in the roadmap: math, pc (physics-chemistry) or sn (natural sciences).
  /// The subject shown in the roadmap, one the series has.
  String get subject {
    final s = _data['subject'] as String? ?? 'math';
    return subjectsFor(series).contains(s) ? s : 'math';
  }
  set subject(String s) {
    _data['subject'] = s;
    _save();
  }

  String? get lang => _data['lang'] as String?;
  set lang(String? l) {
    _data['lang'] = l;
    _save();
  }

  DateTime get bacDate => DateTime.tryParse(_data['bac'] as String? ?? '') ?? DateTime(DateTime.now().year + (DateTime.now().month > 7 ? 1 : 0), 6, 22);
  set bacDate(DateTime d) {
    _data['bac'] = d.toIso8601String();
    _save();
  }

  Map<String, dynamic> get _quiz => (_data['quiz'] ??= <String, dynamic>{}) as Map<String, dynamic>;

  /// (right, total) for a chapter.
  (int, int) score(String chapter) {
    final s = _quiz[chapter] as Map<String, dynamic>?;
    return ((s?['right'] as int?) ?? 0, (s?['total'] as int?) ?? 0);
  }

  /// Mastery in [0, 1]: recent results count, and a few answers are not enough for 100 %.
  double mastery(String chapter) {
    final (r, t) = score(chapter);
    if (t == 0) return 0;
    // Recent answers count most (an early mistake fades), times a confidence that grows
    // with the number of answers.
    final recent = ((_quiz[chapter] as Map?)?['recent'] as num?)?.toDouble() ?? r / t;
    return recent * (t / (t + 3));
  }

  void record(String chapter, bool right) {
    final s = (_quiz[chapter] ??= <String, dynamic>{'right': 0, 'total': 0}) as Map<String, dynamic>;
    // Moving average of the last answers (about the last five weigh most); an older record
    // starts from its overall rate.
    final t0 = s['total'] as int;
    final now = right ? 1.0 : 0.0;
    final before = (s['recent'] as num?)?.toDouble() ?? (t0 == 0 ? now : (s['right'] as int) / t0);
    s['recent'] = t0 == 0 ? now : 0.7 * before + 0.3 * now;
    s['total'] = t0 + 1;
    if (right) s['right'] = (s['right'] as int) + 1;
    _save();
  }

  Set<String> get lessonsDone => ((_data['lessons'] as List?) ?? const []).cast<String>().toSet();

  void lessonDone(String id) {
    final l = lessonsDone..add(id);
    _data['lessons'] = l.toList();
    _save();
  }

  /// Mock-bac results, newest last: (subject, mark /20, date).
  List<(String, double, DateTime)> get exams => [
        for (final e in (_data['exams'] as List?) ?? const [])
          ((e as Map)['s'] as String, (e['m'] as num).toDouble(), DateTime.tryParse(e['d'] as String? ?? '') ?? DateTime(2000)),
      ];

  void examDone(String subject, double mark) {
    final l = ((_data['exams'] as List?) ?? []).toList()..add({'s': subject, 'm': mark, 'd': DateTime.now().toIso8601String()});
    _data['exams'] = l.length > 50 ? l.sublist(l.length - 50) : l;
    _save();
  }

  int get seed {
    final v = (_data['seed'] as int? ?? DateTime.now().millisecondsSinceEpoch % 100000) + 1;
    _data['seed'] = v;
    return v;
  }
}
