import 'package:flutter/material.dart';

import '../services/app_scope.dart';
import '../services/conversation.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Everything said so far, in both languages. Useful to show a doctor later.
class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  Future<void> _confirmClear(BuildContext context, Conversation conversation) async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Clear history?')),
        content: Text(context.tr('All messages on this phone will be deleted.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('Cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Palette.urgent),
            child: Text(context.tr('Clear')),
          ),
        ],
      ),
    );
    if (clear ?? false) conversation.clear();
  }

  @override
  Widget build(BuildContext context) {
    final conversation = AppScope.of(context).conversation;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: conversation,
      builder: (context, _) {
        final messages = conversation.messages.reversed.toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.sm, Space.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('History'), style: text.headlineSmall),
                        Text(
                          context.tr('Stays on this phone only'),
                          style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  if (messages.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => _confirmClear(context, conversation),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(context.tr('Clear')),
                      style: TextButton.styleFrom(foregroundColor: Palette.inkMuted),
                    ),
                ],
              ),
            ),
            Expanded(
              child: messages.isEmpty
                  ? const _Empty()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xl),
                      itemCount: messages.length,
                      itemBuilder: (context, i) => _Bubble(message: messages[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final Message message;

  @override
  Widget build(BuildContext context) {
    final patient = message.speaker == Speaker.patient;
    final color = patient ? Palette.primary : Palette.nurse;
    final time = '${message.time.hour.toString().padLeft(2, '0')}:${message.time.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: patient ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        child: Container(
          margin: const EdgeInsets.only(bottom: Space.sm),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: patient ? Palette.primarySoft : Palette.nurseSoft,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(patient ? 18 : 4),
              bottomRight: Radius.circular(patient ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(patient ? Icons.person_rounded : Icons.medical_services_rounded, size: 14, color: color),
                  const SizedBox(width: 4),
                  Text(
                    '${context.tr(patient ? 'You' : 'Nurse')} · $time',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                message.machine ? message.phrase.en : context.tr(message.phrase.en),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Palette.ink),
              ),
              Text(message.phrase.lt, style: const TextStyle(fontSize: 13, color: Palette.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const IconBadge(Icons.forum_rounded, color: Palette.primary, background: Palette.primarySoft, size: 88),
            const SizedBox(height: Space.lg),
            Text(context.tr('No messages yet'), style: text.titleLarge),
            const SizedBox(height: Space.xs),
            Text(
              context.tr('Everything you and your nurse say will appear here, in your language and Lithuanian.'),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: Palette.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
