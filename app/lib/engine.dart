// The Rust engine and tutor (libmajorbac), run on a dedicated isolate so the interface
// never waits. The model is loaded once, on that isolate.

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

typedef _LoadC = Pointer<Void> Function(Pointer<Utf8>);
typedef _AskC = Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>);
typedef _RunC = Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>);
typedef _QuizC = Pointer<Utf8> Function(Pointer<Utf8>, Uint64, Pointer<Utf8>);
typedef _QuizD = Pointer<Utf8> Function(Pointer<Utf8>, int, Pointer<Utf8>);
typedef _FreeC = Void Function(Pointer<Utf8>);
typedef _QuizCmdC = Pointer<Utf8> Function(Pointer<Utf8>, Uint64, Pointer<Utf8>);
typedef _PlotC = Pointer<Utf8> Function(Pointer<Utf8>, Double, Double, Uint32);
typedef _PlotD = Pointer<Utf8> Function(Pointer<Utf8>, double, double, int);
typedef _FreeD = void Function(Pointer<Utf8>);

DynamicLibrary _open() {
  if (Platform.isAndroid) return DynamicLibrary.open('libmajorbac.so');
  // Desktop (development): next to the executable, or the Rust build output.
  final exe = File(Platform.resolvedExecutable).parent.path;
  final candidates = [
    Platform.environment['MAJORBAC_LIB'],
    '$exe/lib/libmajorbac.so',
    '${Directory.current.path}/../core/target/release/libmajorbac.so',
  ];
  for (final c in candidates) {
    if (c != null && File(c).existsSync()) return DynamicLibrary.open(c);
  }
  return DynamicLibrary.open('libmajorbac.so');
}

class _Native {
  _Native(this.lib)
      : load = lib.lookupFunction<_LoadC, _LoadC>('mb_load'),
        ask = lib.lookupFunction<_AskC, _AskC>('mb_ask'),
        run = lib.lookupFunction<_RunC, _RunC>('mb_run'),
        quiz = lib.lookupFunction<_QuizC, _QuizD>('mb_quiz'),
        quizCmd = lib.lookupFunction<_QuizCmdC, _QuizD>('mb_quiz_cmd'),
        plot = lib.lookupFunction<_PlotC, _PlotD>('mb_plot'),
        free = lib.lookupFunction<_FreeC, _FreeD>('mb_free');

  final DynamicLibrary lib;
  final _LoadC load;
  final _AskC ask;
  final _RunC run;
  final _QuizD quiz;
  final _QuizD quizCmd;
  final _PlotD plot;
  final _FreeD free;

  String take(Pointer<Utf8> p) {
    if (p == nullptr) return '{"ok":false,"error":"Internal"}';
    final s = p.toDartString();
    free(p);
    return s;
  }
}

/// Runs on the engine isolate: answers [id, op, args…] with [id, json].
void _worker(List<Object> init) {
  final reply = init[0] as SendPort;
  final modelPath = init[1] as String;
  final _Native n;
  try {
    n = _Native(_open());
  } catch (e) {
    // A missing or outdated native library: say so instead of loading forever.
    reply.send(['error', '$e']);
    return;
  }
  final model = modelPath.toNativeUtf8();
  final tutor = n.load(model);
  malloc.free(model);
  final inbox = ReceivePort();
  reply.send([inbox.sendPort, tutor != nullptr]);
  inbox.listen((msg) {
    final m = msg as List;
    final id = m[0] as int;
    final op = m[1] as String;
    final a = (m[2] as String).toNativeUtf8();
    final lang = (m[3] as String).toNativeUtf8();
    String out;
    switch (op) {
      case 'ask':
        out = n.take(n.ask(tutor, a, lang));
      case 'quiz':
        out = n.take(n.quiz(a, m[4] as int, lang));
      case 'quizcmd':
        out = n.take(n.quizCmd(a, m[4] as int, lang));
      case 'plot':
        out = n.take(n.plot(a, m[5] as double, m[6] as double, 400));
      default:
        out = n.take(n.run(a, lang));
    }
    malloc.free(a);
    malloc.free(lang);
    reply.send([id, out]);
  });
}

/// One worked answer from the engine.
class Answer {
  Answer(this.json);
  final Map<String, dynamic> json;
  bool get ok => json['ok'] == true;
  String get call => json['call'] as String? ?? '';
  String get question => json['question'] as String? ?? '';
  List<String> get steps => (json['steps'] as List? ?? const []).cast<String>();
  String get answer => json['answer'] as String? ?? '';
  bool get verified => json['verified'] == true;
  String get error => json['error'] as String? ?? '';
}

class Quiz {
  Quiz(this.json);
  final Map<String, dynamic> json;
  bool get ok => json['ok'] == true;
  String get question => json['question'] as String? ?? '';
  List<String> get choices => (json['choices'] as List? ?? const []).cast<String>();
  int get right => json['right'] as int? ?? 0;
  List<String> get steps => (json['steps'] as List? ?? const []).cast<String>();
  String get answer => json['answer'] as String? ?? '';
  /// Engine questions are checked by the engine; questions written in a lesson are not.
  bool get verified => json['verified'] != false;
  /// Written in a lesson from the textbook (its answer is the book's).
  bool get fromBook => json['source'] == 'book';
}

class Engine {
  Engine._(this._send, this.hasModel, this._pending);
  final SendPort _send;
  final Map<int, Completer<String>> _pending;
  final bool hasModel;
  int _next = 0;

  static Future<Engine> start(String modelPath) async {
    final port = ReceivePort();
    final pending = <int, Completer<String>>{};
    final ready = Completer<List>();
    port.listen((msg) {
      final m = msg as List;
      if (m[0] is SendPort) {
        ready.complete(m);
      } else if (m[0] == 'error') {
        ready.completeError(StateError(m[1] as String));
      } else {
        pending.remove(m[0] as int)?.complete(m[1] as String);
      }
    });
    await Isolate.spawn(_worker, [port.sendPort, modelPath]);
    final r = await ready.future;
    return Engine._(r[0] as SendPort, r[1] as bool, pending);
  }

  Future<String> _call(String op, String arg, String lang, [int seed = 0, double lo = 0, double hi = 0]) {
    final id = _next++;
    final c = Completer<String>();
    _pending[id] = c;
    _send.send([id, op, arg, lang, seed, lo, hi]);
    return c.future;
  }

  /// The curve of f on [lo, hi] (null where f is not defined).
  Future<List<(double, double?)>> plot(String f, double lo, double hi) async {
    final j = jsonDecode(await _call('plot', f, 'fr', 0, lo, hi)) as Map<String, dynamic>;
    if (j['ok'] != true) return const [];
    final xs = (j['x'] as List).cast<num>(), ys = j['y'] as List;
    return [for (var i = 0; i < xs.length; i++) (xs[i].toDouble(), (ys[i] as num?)?.toDouble())];
  }

  Future<Answer> ask(String question, String lang) async => Answer(jsonDecode(await _call('ask', question, lang)));
  Future<Answer> run(String command, String lang) async => Answer(jsonDecode(await _call('run', command, lang)));
  Future<Quiz> quiz(String chapter, int seed, String lang) async => Quiz(jsonDecode(await _call('quiz', chapter, lang, seed)));

  /// A multiple-choice question on a given exercise, with its numbers varied.
  Future<Quiz> quizOn(String command, int seed, String lang) async => Quiz(jsonDecode(await _call('quizcmd', command, lang, seed)));
}
