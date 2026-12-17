import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../theme.dart';
import '../widgets/answers.dart';
import '../widgets/common.dart';
import 'show_screen.dart';

/// The patient-facing screen for a nurse's question: the question in
/// English, and big answer buttons. The answer is then shown to the nurse
/// in Lithuanian.
class QuestionScreen extends StatefulWidget {
  const QuestionScreen({super.key, required this.phrase, required this.kind});

  final Phrase phrase;
  final AnswerKind kind;

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  int? _pain;

  void _answer(Phrase answer) {
    final replies = ShowScreen.repliesFor(switch (widget.kind) {
      AnswerKind.painScale || AnswerKind.bodyArea => const [Phrases.bringMedicine, Phrases.callDoctor],
      _ => const [Phrases.okay],
    });
    Navigator.of(context).pushReplacement(conversationRoute(ShowScreen(phrase: answer, replies: replies)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isInfo = widget.kind == AnswerKind.acknowledge;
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
                padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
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
                          context.tr(isInfo ? 'Your nurse tells you' : 'Your nurse asks'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Palette.nurse),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.xl),
                  Text(
                    context.tr(widget.phrase.en),
                    style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: Space.md),
                  Row(
                    children: [
                      const LtFlag(width: 18),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Text(widget.phrase.lt, style: text.titleMedium?.copyWith(color: Palette.inkMuted)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Text(context.tr(isInfo ? 'Let your nurse know' : 'Your answer'), style: text.titleMedium),
                  const SizedBox(height: Space.md),
                  switch (widget.kind) {
                    AnswerKind.yesNo => YesNoButtons(onAnswer: _answer),
                    AnswerKind.acknowledge => AcknowledgeButtons(onAnswer: _answer),
                    AnswerKind.bodyArea => BodyAreaGrid(selected: null, onSelect: (a) => _answer(Phrases.hurtsIn(a))),
                    AnswerKind.painScale => Container(
                      padding: const EdgeInsets.all(Space.lg),
                      decoration: BoxDecoration(
                        color: Palette.surface,
                        borderRadius: BorderRadius.circular(Radii.card),
                      ),
                      child: Column(
                        children: [
                          PainScale(selected: _pain, onSelect: (n) => setState(() => _pain = n)),
                          const SizedBox(height: Space.lg),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _pain == null ? null : () => _answer(Phrases.painLevel(_pain!)),
                              icon: const Icon(Icons.visibility_rounded),
                              label: Text(context.tr('Show to nurse')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
