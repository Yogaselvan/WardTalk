import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../services/conversation.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'question_screen.dart';
import 'show_screen.dart';

/// For the nurse: questions and instructions in Lithuanian. The patient
/// then sees them in English and answers with a tap.
class NurseTab extends StatelessWidget {
  const NurseTab({super.key});

  void _ask(BuildContext context, NurseQuestion question) {
    AppScope.of(context).conversation.add(Speaker.nurse, question.phrase);
    Navigator.of(context).push(conversationRoute(QuestionScreen(phrase: question.phrase, kind: question.answer)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, Space.md),
          sliver: SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(Space.lg),
              decoration: BoxDecoration(color: Palette.nurse, borderRadius: BorderRadius.circular(Radii.card)),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), shape: BoxShape.circle),
                    child: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const LtFlag(width: 18),
                            const SizedBox(width: Space.sm),
                            Flexible(
                              child: Text('Slaugytojai', style: text.titleLarge?.copyWith(color: Colors.white)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Paspauskite klausimą — pacientas jį matys savo kalba ir atsakys.',
                          style: text.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.92)),
                        ),
                        const SizedBox(height: Space.xs),
                        Text(
                          'For the nurse: tap a question — the patient sees it in their language and answers.',
                          style: text.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.75)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final topic in Phrases.nurseTopics)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
            sliver: SliverList.list(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm, left: Space.xs),
                  child: Row(
                    children: [
                      Icon(topic.icon, color: Palette.nurse, size: 20),
                      const SizedBox(width: Space.sm),
                      Flexible(
                        child: Text(topic.ltTitle, style: text.titleMedium?.copyWith(color: Palette.nurse)),
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Text(
                          '· ${topic.enTitle}',
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: Palette.inkMuted),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final q in topic.questions) ...[
                  Pressable(
                    onTap: () => _ask(context, q),
                    semanticLabel: '${q.phrase.lt}. ${q.phrase.en}',
                    radius: Radii.button,
                    elevated: false,
                    borderColor: Palette.outline,
                    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(q.phrase.lt, style: text.titleMedium?.copyWith(fontSize: 17)),
                              Text(q.phrase.en, style: text.bodySmall?.copyWith(color: Palette.inkMuted)),
                            ],
                          ),
                        ),
                        Icon(
                          q.answer == AnswerKind.acknowledge ? Icons.info_outline_rounded : Icons.help_outline_rounded,
                          color: Palette.nurse,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.sm),
                ],
              ],
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
      ],
    );
  }
}
