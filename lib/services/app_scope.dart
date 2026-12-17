import 'package:flutter/widgets.dart';

import 'conversation.dart';
import 'localizer.dart';
import 'records.dart';
import 'scanner.dart';
import 'speech.dart';
import 'speech_input.dart';

/// Every app-wide service, created once in main() (or with fakes in tests).
class AppServices {
  AppServices({
    required this.speech,
    required this.conversation,
    required this.localizer,
    required this.speechInput,
    required this.scanner,
    required this.card,
    required this.diary,
    required this.documents,
  });

  final Speech speech;
  final Conversation conversation;
  final Localizer localizer;
  final SpeechInput speechInput;
  final TextScanner scanner;
  final CardStore card;
  final Diary diary;
  final DocumentStore documents;

  Future<void> load() async {
    await Future.wait([
      conversation.load(),
      localizer.load(),
      card.load(),
      diary.load(),
      documents.load(),
      diary.scheduler.init(),
    ]);
  }
}

/// Hands the services down the widget tree. Widgets that use it rebuild
/// when the patient's language (or a fresh translation) changes.
class AppScope extends InheritedNotifier<Localizer> {
  AppScope({super.key, required this.services, required super.child}) : super(notifier: services.localizer);

  final AppServices services;

  static AppServices of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;
}

extension Translate on BuildContext {
  /// [english] in the patient's chosen language.
  String tr(String english) => AppScope.of(this).localizer.tr(english);
}
