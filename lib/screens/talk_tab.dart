import 'package:flutter/material.dart';

import '../services/app_scope.dart';
import '../services/conversation.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/talk_widgets.dart';
import 'talk_flow.dart';

/// Say anything: free speech or typing, translated on the phone.
class TalkTab extends StatelessWidget {
  const TalkTab({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final language = scope.localizer.language;
    return Column(
      children: [
        TabHeader(
          context.tr('Speak & translate'),
          subtitle: context.tr('For anything the buttons don\'t cover. Translated on your phone.'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: Row(
            children: [
              _LanguagePill(label: language.nativeName, color: Palette.primary, soft: Palette.primarySoft),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: Space.sm),
                child: Icon(Icons.swap_horiz_rounded, color: Palette.inkMuted),
              ),
              const _LanguagePill(label: 'Lietuvių', color: Palette.nurse, soft: Palette.nurseSoft, flag: true),
              const SizedBox(width: Space.sm),
              Flexible(child: MachineTag(context.tr('Machine translation'))),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: ListenableBuilder(
            listenable: scope.conversation,
            builder: (context, _) {
              final messages = scope.conversation.messages.where((m) => m.talk).toList().reversed.toList();
              if (messages.isEmpty) return const _EmptyTalk();
              return ListView.separated(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.lg),
                itemCount: messages.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
                itemBuilder: (context, i) => _Bubble(message: messages[i]),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xs),
          decoration: const BoxDecoration(
            color: Palette.surface,
            border: Border(top: BorderSide(color: Palette.outline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SpeakButton(
                  title: context.tr('I speak'),
                  subtitle: language.nativeName,
                  color: Palette.primary,
                  onSpeak: () => TalkFlow.patient(context),
                  onType: () => TalkFlow.patient(context, typing: true),
                  typeLabel: context.tr('Type'),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: _SpeakButton(
                  title: 'Slaugytoja',
                  subtitle: context.tr('Nurse speaks'),
                  color: Palette.nurse,
                  onSpeak: () => TalkFlow.nurse(context),
                  onType: () => TalkFlow.nurse(context, typing: true),
                  typeLabel: 'Rašyti',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LanguagePill extends StatelessWidget {
  const _LanguagePill({required this.label, required this.color, required this.soft, this.flag = false});

  final String label;
  final Color color;
  final Color soft;
  final bool flag;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (flag) ...[const LtFlag(width: 16), const SizedBox(width: 6)],
        Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13),
        ),
      ],
    ),
  );
}

class _SpeakButton extends StatelessWidget {
  const _SpeakButton({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onSpeak,
    required this.onType,
    required this.typeLabel,
  });

  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onSpeak;
  final VoidCallback onType;
  final String typeLabel;

  @override
  Widget build(BuildContext context) {
    // Phone turned sideways: a shorter button with the mic beside the words.
    final compact = MediaQuery.sizeOf(context).height < 500;
    final mic = Container(
      width: compact ? 40 : 52,
      height: compact ? 40 : 52,
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
      child: Icon(Icons.mic_rounded, color: Colors.white, size: compact ? 24 : 30),
    );
    final words = [
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
      ),
      Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Pressable(
          onTap: onSpeak,
          semanticLabel: '$title, $subtitle',
          color: color,
          radius: Radii.tile,
          padding: EdgeInsets.symmetric(horizontal: Space.md, vertical: compact ? Space.sm : Space.lg),
          child: compact
              ? Row(
                  children: [
                    mic,
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: words),
                    ),
                  ],
                )
              : Column(children: [mic, const SizedBox(height: Space.sm), ...words]),
        ),
        TextButton.icon(
          onPressed: onType,
          style: TextButton.styleFrom(foregroundColor: color, minimumSize: Size.fromHeight(compact ? 36 : 44)),
          icon: const Icon(Icons.keyboard_rounded, size: 20),
          label: Text(typeLabel),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final Message message;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final patient = message.speaker == Speaker.patient;
    final color = patient ? Palette.primary : Palette.nurse;
    final soft = patient ? Palette.primarySoft : Palette.nurseSoft;
    final text = Theme.of(context).textTheme;
    final time = TimeOfDay.fromDateTime(message.time).format(context);
    // Checked phrases are stored in English; machine ones in the patient's language.
    final own = message.machine ? message.phrase.en : context.tr(message.phrase.en);
    // What the patient reads big; the Lithuanian is underneath.
    return Align(
      alignment: patient ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        child: Material(
          color: soft,
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(20),
            topEnd: const Radius.circular(20),
            bottomStart: Radius.circular(patient ? 20 : 6),
            bottomEnd: Radius.circular(patient ? 6 : 20),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => patient
                ? scope.speech.speakLithuanian(message.phrase.lt)
                : scope.speech.speak(own, scope.localizer.language.ttsLocale),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.md, Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${patient ? context.tr('You') : context.tr('Nurse')} · $time',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
                        ),
                      ),
                      if (message.checked) ...[const CheckedNote(compact: true), const SizedBox(width: Space.sm)],
                      Icon(Icons.volume_up_rounded, size: 18, color: color),
                    ],
                  ),
                  const SizedBox(height: Space.xs),
                  Text(own, style: text.titleMedium?.copyWith(fontSize: 18)),
                  const SizedBox(height: Space.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(padding: EdgeInsets.only(top: 4), child: LtFlag(width: 14)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(message.phrase.lt, style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyTalk extends StatelessWidget {
  const _EmptyTalk();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          children: [
            const IconBadge(
              Icons.record_voice_over_rounded,
              color: Palette.primary,
              background: Palette.primarySoft,
              size: 96,
            ),
            const SizedBox(height: Space.lg),
            Text(context.tr('Talk in your own words'), style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: Space.sm),
            Text(
              context.tr(
                'Tap “I speak” and talk. The nurse sees and hears it in Lithuanian. '
                'The nurse can answer the same way.',
              ),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
