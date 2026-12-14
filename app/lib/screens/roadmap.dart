import 'package:flutter/material.dart';

import '../curriculum.dart';
import '../l10n.dart';
import '../main.dart';
import 'lesson.dart';

class RoadmapScreen extends StatelessWidget {
  const RoadmapScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state.store,
      builder: (context, _) {
        final s = state.store;
        final chapters = chaptersFor(s.series, s.subject);
        final tt = Theme.of(context).textTheme;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text(tr('tab.roadmap'), style: tt.headlineSmall!.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('7AS · IPN', style: tt.bodySmall),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [for (final x in allSeries) ButtonSegment(value: x, label: Text(x))],
            selected: {s.series},
            onSelectionChanged: (v) => s.series = v.first,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('${tr('series')} : ${tr('series.${s.series}')}', style: tt.bodySmall),
          ),
          const SizedBox(height: 8),
          // Up to six subjects: chips that wrap rather than a segmented bar.
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final sub in subjectsFor(s.series))
              ChoiceChip(
                showCheckmark: false,
                avatar: Icon(_icons[sub], size: 18),
                label: Text(tr('subject.$sub')),
                selected: s.subject == sub,
                onSelected: (_) => s.subject = sub,
              ),
          ]),
          const SizedBox(height: 16),
          for (var i = 0; i < chapters.length; i++) _ChapterTile(index: i + 1, chapter: chapters[i], state: state),
        ]);
      },
    );
  }
}

const _icons = {
  'math': Icons.functions,
  'pc': Icons.science_outlined,
  'sn': Icons.biotech_outlined,
  'arabic': Icons.translate,
  'islamic': Icons.mosque_outlined,
  'tashri': Icons.balance,
  'tafsir': Icons.menu_book_outlined,
  'histgeo': Icons.public,
  'philo': Icons.psychology_outlined,
  'french': Icons.menu_book,
  'english': Icons.language,
};

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({required this.index, required this.chapter, required this.state});
  final int index;
  final Chapter chapter;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final m = state.store.mastery(chapter.quiz);
    final lang = appLang.value;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        shape: const Border(),
        leading: SizedBox(
          width: 40,
          height: 40,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: m, strokeWidth: 4, backgroundColor: cs.outlineVariant),
            Text('$index', style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
        title: Text(chapterName(chapter, state.store.series), textDirection: rtlLang(teachLangOf(chapter.id, state.store.series)) ? TextDirection.rtl : TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${(m * 100).round()} % ${tr('mastery')}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => LessonScreen(state: state, chapterId: chapter.id, quizId: chapter.quiz, chapterName: chapterName(chapter, state.store.series))),
            ),
            icon: const Icon(Icons.school),
            label: Text(tr('lesson.learn')),
          ),
          const SizedBox(height: 12),
          Text(tr('chapter.examples'), style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          for (final e in chapter.examplesIn(lang))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.play_circle_outline),
              title: Text(isolateMath(e)),
              onTap: () {
                state.tab.value = 0;
                state.ask.value = e;
              },
            ),
          const SizedBox(height: 4),
          FilledButton.tonalIcon(
            onPressed: () {
              state.practice.value = chapter.quiz;
              state.tab.value = 2;
            },
            icon: const Icon(Icons.quiz),
            label: Text(tr('chapter.practice')),
          ),
        ],
      ),
    );
  }
}
