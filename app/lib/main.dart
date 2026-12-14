import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'engine.dart';
import 'l10n.dart';
import 'screens/plan.dart';
import 'screens/quiz.dart';
import 'screens/roadmap.dart';
import 'screens/tutor.dart';
import 'store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MajorBacApp());
}

/// Copies the model from the app's assets to a file the native code can read (once).
Future<String> _modelFile() async {
  final dir = await getApplicationSupportDirectory();
  final f = File('${dir.path}/tutor.mbai');
  try {
    meyUi = (jsonDecode(await rootBundle.loadString('assets/mey.json')) as Map).cast<String, String>();
  } catch (_) {}
  final data = await rootBundle.load('assets/tutor.mbai');
  if (!f.existsSync() || f.lengthSync() != data.lengthInBytes) {
    await f.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
  }
  return f.path;
}

class AppState {
  AppState(this.engine, this.store);
  final Engine engine;
  final Store store;

  /// Lets the syllabus send an example to the tutor, or open a quiz on a chapter.
  final ask = ValueNotifier<String?>(null);
  final practice = ValueNotifier<String?>(null);
  final tab = ValueNotifier<int>(0);
}

class MajorBacApp extends StatefulWidget {
  const MajorBacApp({super.key});

  @override
  State<MajorBacApp> createState() => _MajorBacAppState();
}

class _MajorBacAppState extends State<MajorBacApp> {
  AppState? _state;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      final store = await Store.open();
      final phone = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      appLang.value = store.lang ?? (['ar', 'fr', 'en'].contains(phone) ? phone : 'fr');
      // Hassaniya only once its sentences exist; otherwise Arabic.
      if (appLang.value == 'mey' && meyUi.isEmpty) appLang.value = 'ar';
      final engine = await Engine.start(await _modelFile());
      if (mounted) setState(() => _state = AppState(engine, store));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: appLang,
      builder: (context, lang, _) => MaterialApp(
        title: 'MajorBacAI',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        builder: (context, child) => Directionality(textDirection: rtlLang(lang) ? TextDirection.rtl : TextDirection.ltr, child: child!),
        home: _state == null ? _Splash(error: _error) : Home(state: _state!),
      ),
    );
  }

  ThemeData _theme(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0E7C3A), brightness: b, secondary: const Color(0xFFD9A400));
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: b == Brightness.light ? const Color(0xFFF7F8F4) : scheme.surface,
      appBarTheme: const AppBarTheme(centerTitle: false),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({this.error});
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.school_rounded, size: 72, color: cs.primary),
            const SizedBox(height: 16),
            Text('MajorBacAI', style: Theme.of(context).textTheme.headlineMedium!.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(tr('tagline'), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            if (error == null) const CircularProgressIndicator() else Text('$error', style: TextStyle(color: cs.error)),
          ]),
        ),
      ),
    );
  }
}

class Home extends StatelessWidget {
  const Home({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: state.tab,
      builder: (context, tab, _) => Scaffold(
        body: SafeArea(
          child: IndexedStack(index: tab, children: [
            TutorScreen(state: state),
            RoadmapScreen(state: state),
            QuizScreen(state: state),
            PlanScreen(state: state),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => state.tab.value = i,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.chat_bubble_outline), selectedIcon: const Icon(Icons.chat_bubble), label: tr('tab.tutor')),
            NavigationDestination(icon: const Icon(Icons.map_outlined), selectedIcon: const Icon(Icons.map), label: tr('tab.roadmap')),
            NavigationDestination(icon: const Icon(Icons.quiz_outlined), selectedIcon: const Icon(Icons.quiz), label: tr('tab.quiz')),
            NavigationDestination(icon: const Icon(Icons.event_note_outlined), selectedIcon: const Icon(Icons.event_note), label: tr('tab.plan')),
          ],
        ),
      ),
    );
  }
}
