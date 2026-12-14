import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../curriculum.dart';
import '../l10n.dart';
import 'contribute.dart';
import 'exam.dart';
import 'lesson.dart';
import '../updates.dart';
import '../main.dart';

/// Days left, readiness, and today's chapters: the weakest first, alternating analysis
/// (functions, integrals…) and algebra (complex, arithmetic…).
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key, required this.state});
  final AppState state;


  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state.store,
      builder: (context, _) {
        final s = state.store;
        final tt = Theme.of(context).textTheme;
        final cs = Theme.of(context).colorScheme;
        final chapters = allChapters(s.series);
        final days = s.bacDate.difference(DateTime.now()).inDays.clamp(0, 9999);
        final readiness = chapters.isEmpty ? 0.0 : chapters.map((c) => s.mastery(c.quiz)).reduce((a, b) => a + b) / chapters.length;
        // The weakest chapter of each subject of the series.
        final weakest = [for (final sub in subjectsFor(s.series)) [...chaptersFor(s.series, sub)]..sort((a, b) => s.mastery(a.quiz).compareTo(s.mastery(b.quiz)))];
        final today = <Chapter>[for (final l in weakest) if (l.isNotEmpty) l.first];
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text(tr('tab.plan'), style: tt.headlineSmall!.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Stat(value: '$days', label: tr('plan.days'), color: cs.primary)),
            const SizedBox(width: 12),
            Expanded(child: _Stat(value: '${(readiness * 100).round()} %', label: tr('plan.readiness'), color: cs.secondary)),
          ]),
          const SizedBox(height: 20),
          Text(tr('plan.today'), style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
          Text(tr('plan.why'), style: tt.bodySmall),
          const SizedBox(height: 8),
          for (final c in today)
            Card(
              elevation: 0,
              color: cs.surfaceContainerLow,
              child: ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(chapterName(c, s.series)),
                subtitle: Text('${(s.mastery(c.quiz) * 100).round()} % ${tr('mastery')}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  state.practice.value = c.quiz;
                  state.tab.value = 2;
                },
              ),
            ),
          const SizedBox(height: 20),
          // Mock bac: one subject, timed, marked out of 20.
          Text(tr('exam.title'), style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
          Text(tr('exam.what'), style: tt.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final sub in subjectsFor(s.series))
              FilledButton.tonalIcon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExamScreen(state: state, subject: sub))),
                icon: const Icon(Icons.timer_outlined),
                label: Text(tr('subject.$sub')),
              ),
          ]),
          for (final (sub, mark, d) in s.exams.reversed.take(3))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.history, color: mark >= 10 ? const Color(0xFF1B8A4B) : cs.error),
              title: Text('${tr('subject.$sub')} · ${mark.toStringAsFixed(mark == mark.roundToDouble() ? 0 : 1)}/20'),
              subtitle: Text('${d.day}/${d.month}/${d.year}'),
            ),
          const SizedBox(height: 20),
          const _UpdateTile(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.volunteer_activism_outlined),
            title: Text(tr('mey.tile')),
            subtitle: Text(tr('mey.tile_sub')),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContributeScreen())),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(tr('plan.date')),
            subtitle: Text('${s.bacDate.day}/${s.bacDate.month}/${s.bacDate.year}'),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: s.bacDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 800)));
              if (d != null) s.bacDate = d;
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.translate),
            title: Text(tr('lang')),
            subtitle: SegmentedButton<String>(
              showSelectedIcon: false,
              // Hassaniya ('mey') is offered once native speakers have written its sentences
              // (assets/mey.json); until then it would only show Arabic under another name.
              segments: [
                const ButtonSegment(value: 'ar', label: Text('ع')),
                if (meyUi.isNotEmpty) const ButtonSegment(value: 'mey', label: Text('حس')),
                const ButtonSegment(value: 'fr', label: Text('FR')),
                const ButtonSegment(value: 'en', label: Text('EN')),
              ],
              selected: {appLang.value},
              onSelectionChanged: (v) {
                appLang.value = v.first;
                s.lang = v.first;
              },
            ),
          ),
        ]);
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: Theme.of(context).textTheme.headlineMedium!.copyWith(color: color, fontWeight: FontWeight.w800)),
        Text(label),
      ]),
    );
  }
}


/// Online mode, optional: download newer lessons. Everything else stays offline.
class _UpdateTile extends StatefulWidget {
  const _UpdateTile();

  @override
  State<_UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends State<_UpdateTile> {
  bool _busy = false;
  String? _status;

  Future<void> _update() async {
    setState(() => _busy = true);
    final ver = lessonsVersion(jsonDecode(await rootBundle.loadString('assets/lessons.json')) as Map<String, dynamic>);
    final dl = await downloadedLessons();
    final current = dl != null && lessonsVersion(dl) > ver ? lessonsVersion(dl) : ver;
    final r = await updateLessons(current);
    if (r == UpdateResult.updated) reloadLessons();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = tr('upd.${r.name}');
    });
  }

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: _busy ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.cloud_download_outlined),
        title: Text(tr('upd.title')),
        subtitle: Text(_status ?? tr('upd.what')),
        onTap: _busy ? null : _update,
      );
}
