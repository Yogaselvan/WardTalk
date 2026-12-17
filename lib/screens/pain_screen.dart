import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../theme.dart';
import '../widgets/answers.dart';
import 'show_screen.dart';

/// Tell the nurse where it hurts and how much.
class PainScreen extends StatefulWidget {
  const PainScreen({super.key});

  @override
  State<PainScreen> createState() => _PainScreenState();
}

class _PainScreenState extends State<PainScreen> {
  BodyArea? _area;
  int? _level;

  Phrase get _phrase {
    final parts = <Phrase>[
      _area == null ? Phrases.needs.first.options.first : Phrases.hurtsIn(_area!),
      if (_level != null) Phrases.painLevel(_level!),
    ];
    return Phrase(parts.map((p) => p.en).join(' '), parts.map((p) => p.lt).join(' '));
  }

  void _show() {
    // Every pain report also goes into the recovery diary.
    if (_level != null) AppScope.of(context).diary.logPain(_level!, area: _area?.en);
    final pain = Phrases.needs.firstWhere((n) => n.id == 'pain');
    final replies = ShowScreen.repliesFor([
      Phrases.bringMedicine,
      if (_area == null) Phrases.whereHurts,
      if (_level == null) Phrases.howBad,
      ...pain.replies,
    ]);
    Navigator.of(context)
        .pushReplacement(conversationRoute(ShowScreen(phrase: _phrase, replies: replies, urgent: (_level ?? 0) >= 9)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const tone = NeedTone.pain;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Pain')), titleTextStyle: text.titleLarge),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = MediaQuery.sizeOf(context);
            final wide = size.width > size.height && constraints.maxWidth >= 560;
            final where = [
              Text(context.tr('Where does it hurt?'), style: text.titleMedium),
              Text(
                context.tr('Optional — skip if you can\'t say'),
                style: text.bodySmall?.copyWith(color: Palette.inkMuted),
              ),
              const SizedBox(height: Space.md),
              BodyAreaGrid(selected: _area, onSelect: (a) => setState(() => _area = _area == a ? null : a)),
            ];
            final howStrong = [
              Text(context.tr('How strong is the pain?'), style: text.titleMedium),
              const SizedBox(height: Space.md),
              Container(
                padding: const EdgeInsets.all(Space.lg),
                decoration: BoxDecoration(
                  color: Palette.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: Palette.outline),
                ),
                child: PainScale(selected: _level, onSelect: (n) => setState(() => _level = n)),
              ),
            ];
            final sentence = AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _phrase.lt,
                key: ValueKey(_phrase.lt),
                textAlign: wide ? TextAlign.start : TextAlign.center,
                style: text.titleMedium?.copyWith(color: tone.color),
              ),
            );
            final showButton = FilledButton.icon(
              onPressed: _show,
              style: FilledButton.styleFrom(
                backgroundColor: tone.color,
                minimumSize: wide ? const Size(200, 52) : const Size.fromHeight(60),
              ),
              icon: const Icon(Icons.visibility_rounded),
              label: Text(context.tr('Show to nurse')),
            );
            return Column(
              children: [
                Expanded(
                  child: wide
                      // Sideways: where it hurts on the left, how much on the right.
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.sm, Space.lg),
                                children: where,
                              ),
                            ),
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(Space.sm, 0, Space.lg, Space.lg),
                                children: howStrong,
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
                          children: [...where, const SizedBox(height: Space.xl), ...howStrong],
                        ),
                ),
                Container(
                  padding: wide
                      ? const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.sm)
                      : const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.lg),
                  decoration: const BoxDecoration(
                    color: Palette.surface,
                    border: Border(top: BorderSide(color: Palette.outline)),
                  ),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(child: sentence),
                            const SizedBox(width: Space.md),
                            showButton,
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [sentence, const SizedBox(height: Space.sm), showButton],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
