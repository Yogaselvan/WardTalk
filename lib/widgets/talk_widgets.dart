import 'package:flutter/material.dart';

import '../services/app_scope.dart';
import '../theme.dart';

/// "Checked phrase": free speech matched a hand-written phrase, so the
/// Lithuanian is not a machine translation.
class CheckedNote extends StatelessWidget {
  const CheckedNote({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: compact ? 3 : 8),
    decoration: BoxDecoration(color: Palette.nurseSoft, borderRadius: BorderRadius.circular(compact ? 20 : 14)),
    child: Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Icon(Icons.verified_rounded, size: compact ? 14 : 18, color: Palette.nurse),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            compact ? context.tr('Checked phrase') : context.tr('Checked phrase — not a machine translation'),
            style: TextStyle(
              fontSize: compact ? 11 : 13,
              fontWeight: FontWeight.w800,
              color: Palette.nurse,
            ),
          ),
        ),
      ],
    ),
  );
}

/// What the nurse will understand, translated back into the patient's
/// language — so a wrong machine translation can be caught before the
/// phone is handed over.
class BackTranslation extends StatelessWidget {
  const BackTranslation({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(color: const Color(0xFFFFF8EC), borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.swap_vert_rounded, size: 20, color: Color(0xFF9A4A06)),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Check: the nurse will understand'),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF9A4A06)),
                ),
                const SizedBox(height: 2),
                Text('“$text”', style: style.bodyLarge?.copyWith(color: Palette.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
