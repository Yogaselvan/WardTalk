import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../services/conversation.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/talk_widgets.dart';
import 'nurse_reply_screen.dart';
import 'question_screen.dart';
import 'talk_flow.dart';

/// The nurse-facing screen: the patient's message, huge, in Lithuanian, with
/// ready-made replies for the nurse to tap.
class ShowScreen extends StatefulWidget {
  const ShowScreen({
    super.key,
    required this.phrase,
    required this.replies,
    this.urgent = false,
    this.machine = false,
    this.checked = false,
    this.backTranslation,
  });

  final Phrase phrase;
  final List<NurseReply> replies;
  final bool urgent;

  /// The patient spoke or typed freely; [phrase] is a machine translation
  /// and `phrase.en` is in the patient's own language.
  final bool machine;

  /// The patient spoke or typed freely, and it matched one of our checked
  /// phrases, so [phrase] is hand-written, not machine-translated.
  final bool checked;

  /// For [machine]: the Lithuanian translated back into the patient's
  /// language, so the patient can check what the nurse will read.
  final String? backTranslation;

  /// The replies that fit a need first, then the common ones.
  static List<NurseReply> repliesFor(List<NurseReply> specific) {
    final seen = <String>{};
    return [
      for (final r in [...specific, ...Phrases.commonReplies])
        if (seen.add(r.phrase.lt)) r,
    ].take(8).toList();
  }

  @override
  State<ShowScreen> createState() => _ShowScreenState();
}

class _ShowScreenState extends State<ShowScreen> {
  bool _logged = false;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    if (widget.urgent) HapticFeedback.heavyImpact();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_logged) return;
    _logged = true;
    final scope = AppScope.of(context);
    // After the first frame: other screens listening to the conversation
    // must not rebuild while this one is still being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scope.conversation.add(Speaker.patient, widget.phrase, machine: widget.machine, talk: widget.checked);
      scope.speech.speakLithuanian(widget.phrase.lt);
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _reply(NurseReply reply) {
    final scope = AppScope.of(context);
    scope.speech.stop();
    scope.conversation.add(Speaker.nurse, reply.phrase);
    final next = reply.asks == null
        ? NurseReplyScreen(phrase: reply.phrase)
        : QuestionScreen(phrase: reply.phrase, kind: reply.asks!);
    Navigator.of(context).pushReplacement(_fade(next));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final accent = widget.urgent ? Palette.urgent : Palette.primary;
    final speech = AppScope.of(context).speech;

    return Scaffold(
      backgroundColor: widget.urgent ? Palette.urgentSoft : Palette.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.sm, Space.sm, Space.sm, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    iconSize: 28,
                    onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const Spacer(),
                  Flexible(
                    flex: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.visibility_rounded, size: 16, color: accent),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              context.tr('Show to your nurse'),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w800, color: accent, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Say it again',
                    iconSize: 28,
                    onPressed: () => speech.speakLithuanian(widget.phrase.lt),
                    icon: Icon(Icons.volume_up_rounded, color: accent),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xl),
                children: [
                  _MessageCard(
                    phrase: widget.phrase,
                    accent: accent,
                    urgent: widget.urgent,
                    machine: widget.machine,
                    checked: widget.checked,
                    backTranslation: widget.backTranslation,
                  ),
                  const SizedBox(height: Space.xl),
                  Row(
                    children: [
                      const Icon(Icons.touch_app_rounded, color: Palette.nurse, size: 22),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Atsakykite paliesdami', style: text.titleMedium?.copyWith(color: Palette.nurse)),
                            Text(
                              context.tr('Nurse: tap a reply'),
                              style: text.bodySmall?.copyWith(color: Palette.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  _SpeakReplyButton(
                    onTap: () {
                      AppScope.of(context).speech.stop();
                      TalkFlow.nurse(context, replace: true);
                    },
                  ),
                  const SizedBox(height: Space.sm),
                  for (final reply in widget.replies) ...[
                    _ReplyButton(reply: reply, onTap: () => _reply(reply)),
                    const SizedBox(height: Space.sm),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.phrase,
    required this.accent,
    required this.urgent,
    required this.machine,
    this.checked = false,
    this.backTranslation,
  });

  final Phrase phrase;
  final Color accent;
  final bool urgent;
  final bool machine;
  final bool checked;
  final String? backTranslation;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final back = backTranslation;
    return Container(
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(
          color: accent.withValues(alpha: urgent ? 0.6 : 0.18),
          width: urgent ? 2.5 : 1.5,
        ),
        boxShadow: const [BoxShadow(color: Color(0x1A0B2E3A), blurRadius: 24, offset: Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 8, color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xl, Space.lg, Space.xl, Space.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const LangTag.lt(),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        machine
                            ? 'Automatinis vertimas'
                            : checked
                            ? 'Patikrinta frazė'
                            : 'Pacientas sako',
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelMedium?.copyWith(color: Palette.inkMuted, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.lg),
                Text(
                  phrase.lt,
                  style: text.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: urgent ? Palette.urgent : Palette.ink,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: Space.lg),
                const Divider(color: Palette.outline, height: 1),
                const SizedBox(height: Space.md),
                LangTag.en(label: AppScope.of(context).localizer.language.nativeName.toUpperCase()),
                const SizedBox(height: Space.xs),
                Text(
                  machine ? phrase.en : context.tr(phrase.en),
                  style: text.titleMedium?.copyWith(color: Palette.inkMuted, fontWeight: FontWeight.w600),
                ),
                if (checked) ...[const SizedBox(height: Space.md), const CheckedNote()],
                if (machine && back != null && back.trim().isNotEmpty) ...[
                  const SizedBox(height: Space.md),
                  BackTranslation(text: back),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReplyButton extends StatelessWidget {
  const _ReplyButton({required this.reply, required this.onTap});

  final NurseReply reply;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: '${reply.phrase.lt}. ${reply.phrase.en}',
      color: Palette.surface,
      borderColor: Palette.nurseSoft,
      radius: Radii.button,
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
      elevated: false,
      child: Row(
        children: [
          IconBadge(
            reply.asks == null ? Icons.chat_rounded : Icons.help_rounded,
            color: Palette.nurse,
            background: Palette.nurseSoft,
            size: 40,
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reply.phrase.lt, style: text.titleMedium?.copyWith(fontSize: 18)),
                Text(context.tr(reply.phrase.en), style: text.bodySmall?.copyWith(color: Palette.inkMuted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Palette.inkMuted),
        ],
      ),
    );
  }
}

/// Lets the nurse answer in their own words, by voice.
class _SpeakReplyButton extends StatelessWidget {
  const _SpeakReplyButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: 'Atsakyti balsu. Answer by voice',
    color: Palette.nurse,
    radius: Radii.button,
    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
          child: const Icon(Icons.mic_rounded, color: Colors.white),
        ),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Atsakyti balsu',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Text(
                context.tr('Nurse: answer by voice'),
                style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 13),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: Colors.white),
      ],
    ),
  );
}

/// A gentle fade + slight upward slide between conversation screens.
PageRoute<void> _fade(Widget page) => PageRouteBuilder<void>(
  transitionDuration: const Duration(milliseconds: 260),
  reverseTransitionDuration: const Duration(milliseconds: 180),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, animation, _, child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  },
);

PageRoute<void> conversationRoute(Widget page) => _fade(page);
