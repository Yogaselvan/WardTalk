import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'pain_screen.dart';
import 'show_screen.dart';

/// The patient's main screen: what do you need?
class NeedTab extends StatelessWidget {
  const NeedTab({super.key, required this.onNight});

  final VoidCallback onNight;

  void _open(BuildContext context, Need need) {
    if (need.id == 'pain') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PainScreen()));
      return;
    }
    if (need.options.length == 1) {
      _show(context, need.options.first, need);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => _OptionSheet(need: need, onPick: (p) => _show(context, p, need)),
    );
  }

  void _show(BuildContext context, Phrase phrase, Need need) => Navigator.of(context).push(
    conversationRoute(
      ShowScreen(phrase: phrase, replies: ShowScreen.repliesFor(need.replies), urgent: need.tone == NeedTone.urgent),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(Space.lg, _isWide(context) ? Space.md : Space.lg, Space.lg, Space.md),
                sliver: SliverToBoxAdapter(child: _Greeting(onNight: onNight)),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                // Two columns upright, four or more when the phone is turned.
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 230,
                    mainAxisSpacing: Space.md,
                    crossAxisSpacing: Space.md,
                    // Sideways there's little height: shorter cards, so a whole row fits.
                    childAspectRatio: _isWide(context) ? 1.5 : 1.05,
                  ),
                  delegate: SliverChildListDelegate([
                    for (final need in Phrases.needs) _NeedTile(need: need, onTap: () => _open(context, need)),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.lg),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionTitle(context.tr('Quick words'), subtitle: context.tr('Shown big in Lithuanian')),
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.sm,
                        children: [
                          for (final word in Phrases.basics)
                            _WordChip(
                              phrase: word,
                              onTap: () => Navigator.of(context).push(
                                conversationRoute(ShowScreen(phrase: word, replies: ShowScreen.repliesFor(const []))),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Always within reach, whatever the scroll position.
        Padding(
          padding: EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, _isWide(context) ? Space.sm : Space.md),
          child: _UrgentButton(onTap: () => _show(context, Phrases.urgent.options.first, Phrases.urgent)),
        ),
      ],
    );
  }
}

/// Phone turned sideways (short and wide).
bool _isWide(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width > size.height && size.width >= 560;
}

/// A friendly picture for each need, shown big on its card.
const _emoji = {
  'pain': '🤕',
  'toilet': '🚻',
  'water': '💧',
  'sick': '🤢',
  'medicine': '💊',
  'wound': '🩹',
  'temperature': '🌡️',
  'food': '🍲',
  'move': '🚶',
  'sleep': '😴',
  'urgent': '🚨',
};

/// "Good morning 👋 / What do you need?", with the night-mode moon.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.onNight});

  final VoidCallback onNight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hour = DateTime.now().hour;
    final hello = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${context.tr(hello)} 👋',
                style: text.titleMedium?.copyWith(color: Palette.inkMuted, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(context.tr('What do you need?'), style: text.headlineSmall?.copyWith(fontSize: 30, height: 1.1)),
              if (!_isWide(context)) ...[
                const SizedBox(height: Space.sm),
                Text(
                  context.tr('Tap a card. Your phone shows it to the nurse in Lithuanian.'),
                  style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: Space.sm),
        Tooltip(
          message: context.tr('Night mode'),
          child: Material(
            color: const Color(0xFF3B3355),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onNight,
              child: const SizedBox(
                width: 52,
                height: 52,
                child: Icon(Icons.dark_mode_rounded, color: Palette.sun, size: 26),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NeedTile extends StatelessWidget {
  const _NeedTile({required this.need, required this.onTap});

  final Need need;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = need.tone;
    final emoji = _emoji[need.id];
    return Pressable(
      onTap: onTap,
      semanticLabel: context.tr(need.label),
      color: tone.soft,
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.md, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: _isWide(context) ? 50 : 62,
                height: _isWide(context) ? 50 : 62,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: tone.color.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                alignment: Alignment.center,
                child: emoji == null
                    ? Icon(need.icon, color: tone.color, size: 32)
                    : Text(emoji, style: TextStyle(fontSize: _isWide(context) ? 26 : 32, height: 1.1)),
              ),
              const SizedBox(width: Space.sm),
              if (need.options.length > 1)
                Expanded(
                  child: Align(
                    alignment: Alignment.topRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          '${need.options.length} ${context.tr('options')}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: tone.color),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(
            context.tr(need.label),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20, height: 1.15, fontWeight: FontWeight.w900),
          ),
          Text(
            need.ltLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tone.color),
          ),
        ],
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({required this.phrase, required this.onTap});

  final Phrase phrase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: context.tr(phrase.en),
    radius: 40,
    elevated: false,
    color: Palette.surface,
    borderColor: Palette.outline,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.tr(phrase.en),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Palette.ink),
        ),
        Text(phrase.lt, style: const TextStyle(fontSize: 12, color: Palette.inkMuted)),
      ],
    ),
  );
}

class _UrgentButton extends StatelessWidget {
  const _UrgentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: 'Call a doctor now, urgent',
    color: Palette.urgent,
    radius: 40,
    padding: EdgeInsets.symmetric(horizontal: Space.md, vertical: _isWide(context) ? 6 : 12),
    child: Row(
      children: [
        Container(
          width: _isWide(context) ? 36 : 44,
          height: _isWide(context) ? 36 : 44,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
          child: const Icon(Icons.emergency_rounded, color: Colors.white),
        ),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Call a doctor now'),
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const Text(
                'Urgent — Skubiai',
                style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: Colors.white),
      ],
    ),
  );
}

/// Pick the exact sentence for a need with several options.
class _OptionSheet extends StatelessWidget {
  const _OptionSheet({required this.need, required this.onPick});

  final Need need;
  final ValueChanged<Phrase> onPick;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(need.icon, color: need.tone.color, background: need.tone.soft, size: 44),
                const SizedBox(width: Space.md),
                Expanded(child: Text(context.tr(need.label), style: text.titleLarge)),
              ],
            ),
            const SizedBox(height: Space.lg),
            for (final option in need.options) ...[
              Pressable(
                onTap: () {
                  Navigator.of(context).pop();
                  onPick(option);
                },
                semanticLabel: context.tr(option.en),
                radius: Radii.button,
                elevated: false,
                color: need.tone.soft.withValues(alpha: 0.6),
                padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.tr(option.en), style: text.titleMedium),
                          const SizedBox(height: 2),
                          Text(option.lt, style: text.bodySmall?.copyWith(color: Palette.inkMuted)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: need.tone.color),
                  ],
                ),
              ),
              const SizedBox(height: Space.sm),
            ],
          ],
        ),
      ),
    );
  }
}
