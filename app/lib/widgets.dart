import 'package:flutter/material.dart';

import 'l10n.dart';
import 'tts.dart';

/// Math lines (tables, formulas) always read left to right, even in Arabic.
class MathText extends StatelessWidget {
  const MathText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final table = text.contains('│');
    final base = style ?? Theme.of(context).textTheme.bodyLarge!;
    // Each text in its own direction: a French question stays left to right in the Arabic UI.
    final t = Text(table ? text : isolateMath(text), textDirection: table ? null : textDir(text), style: table ? base.copyWith(fontFamily: 'monospace', height: 1.35, fontSize: (base.fontSize ?? 14) * 0.82) : base);
    if (!table) return t;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: t),
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge(this.verified, {super.key, this.lang, this.book = false});
  final bool verified;
  final String? lang;
  /// A question copied from the textbook: its answer is the book's, not computed.
  final bool book;

  @override
  Widget build(BuildContext context) {
    final c = verified ? const Color(0xFF1B8A4B) : Theme.of(context).colorScheme.outline;
    if (book) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.menu_book_outlined, size: 15, color: c),
          const SizedBox(width: 4),
          Text(tr('from_book', lang), style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(verified ? Icons.verified : Icons.help_outline, size: 15, color: c),
        const SizedBox(width: 4),
        Text(tr(verified ? 'verified' : 'unverified', lang), style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// A worked exercise: the restated question, numbered steps, the answer.
class WorkedCard extends StatelessWidget {
  const WorkedCard({super.key, required this.question, required this.steps, required this.answer, required this.verified, this.call, this.lang, this.book = false});

  /// From the textbook (multiple-choice questions of the text subjects), not computed.
  final bool book;

  /// The language of the answer (the question's), for the card's own labels.
  final String? lang;
  final String question;
  final List<String> steps;
  final String answer;
  final bool verified;
  final String? call;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: cs.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: MathText(question, style: tt.titleSmall!.copyWith(fontWeight: FontWeight.w700))),
            const SizedBox(width: 8),
            VerifiedBadge(verified, lang: lang, book: book),
            SpeakButton(text: [question, ...steps, answer].join('. '), lang: lang ?? appLang.value),
          ]),
          if (steps.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(tr('steps', lang), style: tt.labelLarge!.copyWith(color: cs.primary)),
            const SizedBox(height: 6),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: tt.labelSmall!.copyWith(color: cs.onPrimaryContainer)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: MathText(steps[i], style: tt.bodyMedium)),
                ]),
              ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cs.primaryContainer.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('answer', lang), style: tt.labelMedium!.copyWith(color: cs.onPrimaryContainer)),
              const SizedBox(height: 4),
              MathText(answer, style: tt.titleMedium!.copyWith(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class ChoiceTile extends StatelessWidget {
  const ChoiceTile({super.key, required this.text, required this.state, required this.onTap});
  final String text;

  /// null: not judged; true: the right one; false: picked and wrong.
  final bool? state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = state == null ? cs.outlineVariant : (state! ? const Color(0xFF1B8A4B) : cs.error);
    return Material(
      color: state == null ? cs.surface : color.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: color, width: state == null ? 1 : 2)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(child: MathText(text)),
            if (state != null) Icon(state! ? Icons.check_circle : Icons.cancel, color: color),
          ]),
        ),
      ),
    );
  }
}

/// Reads a text aloud with the phone's voice (tap again to stop).
class SpeakButton extends StatelessWidget {
  const SpeakButton({super.key, required this.text, required this.lang});
  final String text, lang;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tr('speak', lang),
        icon: const Icon(Icons.volume_up_outlined),
        onPressed: () => speak(text, lang),
      );
}
