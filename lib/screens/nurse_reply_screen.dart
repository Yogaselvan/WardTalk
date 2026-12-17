import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'show_screen.dart';
import 'talk_flow.dart';

/// The patient-facing screen: what the nurse said, big, in English.
class NurseReplyScreen extends StatelessWidget {
  const NurseReplyScreen({super.key, required this.phrase, this.machine = false});

  final Phrase phrase;

  /// The nurse spoke freely; `phrase.en` is a machine translation into the
  /// patient's language.
  final bool machine;

  void _say(BuildContext context, Phrase answer) =>
      Navigator.of(context)
          .pushReplacement(conversationRoute(ShowScreen(phrase: answer, replies: ShowScreen.repliesFor(const []))));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Palette.nurseSoft,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(Space.sm),
                child: IconButton(
                  tooltip: 'Close',
                  iconSize: 28,
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xl),
                children: [
                  Row(
                    children: [
                      const IconBadge(
                        Icons.medical_services_rounded,
                        color: Colors.white,
                        background: Palette.nurse,
                        size: 48,
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Text(
                          context.tr('Your nurse says'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Palette.nurse),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.xl),
                  Text(
                    machine ? phrase.en : context.tr(phrase.en),
                    style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: Space.md),
                  Row(
                    children: [
                      const LtFlag(width: 18),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Text(phrase.lt, style: text.titleMedium?.copyWith(color: Palette.inkMuted)),
                      ),
                    ],
                  ),
                  if (machine) ...[const SizedBox(height: Space.md), _MachineNote()],
                  const SizedBox(height: 48),
                  Text(context.tr('Reply'), style: text.titleMedium),
                  const SizedBox(height: Space.md),
                  _ReplyChoice(
                    icon: Icons.mic_rounded,
                    label: 'Answer by voice',
                    sub: 'Atsakyti balsu',
                    onTap: () => TalkFlow.patient(context, replace: true),
                  ),
                  const SizedBox(height: Space.sm),
                  _ReplyChoice(
                    icon: Icons.favorite_rounded,
                    label: 'Thank you',
                    sub: 'Ačiū',
                    onTap: () => _say(context, Phrases.basics[2]),
                  ),
                  const SizedBox(height: Space.sm),
                  _ReplyChoice(
                    icon: Icons.help_outline_rounded,
                    label: 'I don\'t understand',
                    sub: 'Nesuprantu',
                    onTap: () => _say(context, Phrases.basics[3]),
                  ),
                  const SizedBox(height: Space.xl),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(context.tr('Done')),
                    style: FilledButton.styleFrom(backgroundColor: Palette.nurse),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplyChoice extends StatelessWidget {
  const _ReplyChoice({required this.icon, required this.label, required this.sub, required this.onTap});

  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    radius: Radii.button,
    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
    child: Row(
      children: [
        IconBadge(icon, color: Palette.primary, background: Palette.primarySoft, size: 40),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr(label), style: Theme.of(context).textTheme.titleMedium),
              Text(sub, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Palette.inkMuted)),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: Palette.inkMuted),
      ],
    ),
  );
}

class _MachineNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.auto_awesome_rounded, size: 16, color: Palette.inkMuted),
      const SizedBox(width: Space.xs),
      Expanded(
        child: Text(
          context.tr('Machine translation — if something seems wrong, ask again.'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Palette.inkMuted),
        ),
      ),
    ],
  );
}
