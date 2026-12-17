import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// A tappable surface that shrinks slightly while pressed and gives a light
/// haptic tick, so every tap feels acknowledged.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.color = Palette.surface,
    this.borderColor,
    this.radius = Radii.tile,
    this.padding = const EdgeInsets.all(Space.lg),
    this.semanticLabel,
    this.elevated = true,
  });

  final Widget child;
  final VoidCallback onTap;
  final Color color;
  final Color? borderColor;
  final double radius;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final bool elevated;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down && !reduceMotion ? 0.965 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: widget.padding,
            decoration: BoxDecoration(
              color: _down ? Color.lerp(widget.color, Palette.ink, 0.05) : widget.color,
              borderRadius: BorderRadius.circular(widget.radius),
              border: widget.borderColor == null ? null : Border.all(color: widget.borderColor!, width: 1.5),
              boxShadow: widget.elevated && !_down
                  ? const [BoxShadow(color: Color(0x1F8F4A2A), blurRadius: 18, offset: Offset(0, 6))]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// The Lithuanian tricolour, as a small badge.
class LtFlag extends StatelessWidget {
  const LtFlag({super.key, this.width = 22});

  final double width;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: SizedBox(
      width: width,
      height: width * 0.6,
      child: const Column(
        children: [
          Expanded(
            child: ColoredBox(color: Color(0xFFFDB913), child: SizedBox.expand()),
          ),
          Expanded(
            child: ColoredBox(color: Color(0xFF006A44), child: SizedBox.expand()),
          ),
          Expanded(
            child: ColoredBox(color: Color(0xFFC1272D), child: SizedBox.expand()),
          ),
        ],
      ),
    ),
  );
}

/// A small language tag: "LT" with the flag, or "EN".
class LangTag extends StatelessWidget {
  const LangTag.lt({super.key}) : lithuanian = true, label = 'LIETUVIŠKAI';
  const LangTag.en({super.key, this.label = 'ENGLISH'}) : lithuanian = false;

  final bool lithuanian;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Palette.background, borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (lithuanian) ...[const LtFlag(width: 16), const SizedBox(width: 5)],
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: Palette.inkMuted,
          ),
        ),
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                if (subtitle != null) Text(subtitle!, style: text.bodySmall?.copyWith(color: Palette.inkMuted)),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A round icon badge on a soft background.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, required this.color, required this.background, this.size = 52});

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: Icon(icon, color: color, size: size * 0.54),
  );
}

/// The title block at the top of a tab.
class TabHeader extends StatelessWidget {
  const TabHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.sm, Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.headlineSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: Space.xs),
                  Text(subtitle!, style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A white rounded card with a hairline border.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(Space.lg), this.color});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Palette.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.card),
      side: const BorderSide(color: Palette.outline),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

/// A row in a settings-style list: icon, title, subtitle, chevron.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.color = Palette.primary,
    this.soft = Palette.primarySoft,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color color;
  final Color soft;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      radius: Radii.button,
      elevated: false,
      borderColor: Palette.outline,
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
      child: Row(
        children: [
          IconBadge(icon, color: color, background: soft, size: 44),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                if (subtitle != null) Text(subtitle!, style: text.bodySmall?.copyWith(color: Palette.inkMuted)),
              ],
            ),
          ),
          trailing ?? const Icon(Icons.chevron_right_rounded, color: Palette.inkMuted),
        ],
      ),
    );
  }
}

/// "Machine translation" — always shown next to machine-translated text.
class MachineTag extends StatelessWidget {
  const MachineTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: const Color(0xFFFFF4E5), borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.auto_awesome_rounded, size: 13, color: Color(0xFF9A4A06)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF9A4A06)),
          ),
        ),
      ],
    ),
  );
}
