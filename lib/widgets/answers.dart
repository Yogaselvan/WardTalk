import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../theme.dart';
import 'common.dart';

/// Two big answer buttons.
class YesNoButtons extends StatelessWidget {
  const YesNoButtons({super.key, required this.onAnswer});

  final ValueChanged<Phrase> onAnswer;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _BigAnswer(
          icon: Icons.check_rounded,
          label: 'Yes',
          sub: 'Taip',
          color: const Color(0xFF15803D),
          onTap: () => onAnswer(Phrases.yes),
        ),
      ),
      const SizedBox(width: Space.md),
      Expanded(
        child: _BigAnswer(
          icon: Icons.close_rounded,
          label: 'No',
          sub: 'Ne',
          color: Palette.urgent,
          onTap: () => onAnswer(Phrases.no),
        ),
      ),
    ],
  );
}

class AcknowledgeButtons extends StatelessWidget {
  const AcknowledgeButtons({super.key, required this.onAnswer});

  final ValueChanged<Phrase> onAnswer;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _BigAnswer(
        icon: Icons.thumb_up_alt_rounded,
        label: 'OK, I understand',
        sub: 'Gerai, supratau',
        color: const Color(0xFF15803D),
        onTap: () => onAnswer(Phrases.understood),
      ),
      const SizedBox(height: Space.md),
      _BigAnswer(
        icon: Icons.help_outline_rounded,
        label: 'I don\'t understand',
        sub: 'Nesuprantu',
        color: Palette.inkMuted,
        onTap: () => onAnswer(Phrases.basics[3]),
      ),
    ],
  );
}

class _BigAnswer extends StatelessWidget {
  const _BigAnswer({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    color: Palette.surface,
    borderColor: color.withValues(alpha: 0.35),
    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xl),
    child: Column(
      children: [
        IconBadge(icon, color: Colors.white, background: color, size: 56),
        const SizedBox(height: Space.md),
        Text(
          context.tr(label),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
        ),
        Text(sub, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Palette.inkMuted)),
      ],
    ),
  );
}

/// The 1–10 pain scale: big round numbers coloured from green to red.
class PainScale extends StatelessWidget {
  const PainScale({super.key, required this.selected, required this.onSelect});

  final int? selected;
  final ValueChanged<int> onSelect;

  static String describe(int level) => switch (level) {
    <= 3 => 'Mild',
    <= 6 => 'Moderate',
    <= 8 => 'Severe',
    _ => 'Worst possible',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final row in const [
          [1, 2, 3, 4, 5],
          [6, 7, 8, 9, 10],
        ]) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (final n in row) _PainDot(level: n, selected: selected == n, onTap: () => onSelect(n))],
          ),
          const SizedBox(height: Space.md),
        ],
        Row(
          children: [
            Text(context.tr('No pain'), style: text.labelMedium?.copyWith(color: Palette.inkMuted)),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  selected == null ? context.tr('Tap a number') : '$selected · ${context.tr(describe(selected!))}',
                  key: ValueKey(selected),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: text.titleMedium?.copyWith(color: selected == null ? Palette.inkMuted : painColor(selected!)),
                ),
              ),
            ),
            Text(context.tr('Worst'), style: text.labelMedium?.copyWith(color: Palette.inkMuted)),
          ],
        ),
      ],
    );
  }
}

class _PainDot extends StatelessWidget {
  const _PainDot({required this.level, required this.selected, required this.onTap});

  final int level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = painColor(level);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Pain $level',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color : color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: selected ? 3 : 1.5),
            boxShadow: selected
                ? [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))]
                : const [],
          ),
          child: Text(
            '$level',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: selected ? Colors.white : color),
          ),
        ),
      ),
    );
  }
}

/// Where it hurts.
class BodyAreaGrid extends StatelessWidget {
  const BodyAreaGrid({super.key, required this.selected, required this.onSelect});

  final BodyArea? selected;
  final ValueChanged<BodyArea> onSelect;

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: Space.sm,
    crossAxisSpacing: Space.sm,
    childAspectRatio: 2.7,
    children: [
      for (final area in Phrases.bodyAreas)
        _AreaChip(area: area, selected: selected == area, onTap: () => onSelect(area)),
    ],
  );
}

class _AreaChip extends StatelessWidget {
  const _AreaChip({required this.area, required this.selected, required this.onTap});

  final BodyArea area;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFC2410C);
    return Pressable(
      onTap: onTap,
      semanticLabel: area.en,
      elevated: false,
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      color: selected ? color : Palette.surface,
      borderColor: selected ? color : Palette.outline,
      child: Row(
        children: [
          Icon(area.icon, color: selected ? Colors.white : color, size: 22),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              context.tr(area.en),
              maxLines: 2,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: selected ? Colors.white : Palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}
