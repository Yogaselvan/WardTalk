import 'reminders.dart';
import 'scanner.dart';
import 'speech_input.dart';
import 'translator.dart';

// Stand-ins for the phone-only services, used by tests and the web preview.

class FakeTranslator implements Translator {
  FakeTranslator({this.dictionary = const {}, this.modelsAvailable = true});

  /// Known translations; anything else comes back tagged with the language.
  final Map<String, String> dictionary;
  bool modelsAvailable;
  final downloaded = <String>{'en'};

  @override
  Future<bool> hasModel(String code) async => downloaded.contains(code);

  @override
  Future<bool> ensureModel(String code) async {
    if (!modelsAvailable) return false;
    downloaded.add(code);
    return true;
  }

  @override
  Future<String> translate(String text, {required String from, required String to}) async {
    if (from == to) return text;
    return dictionary[text] ?? '[$to] $text';
  }

  @override
  void dispose() {}
}

class FakeSpeechInput implements SpeechInput {
  FakeSpeechInput({this.words, this.available = true});

  /// What the "speaker" says.
  String? words;
  bool available;

  /// Why listening fails to start (when [available] is false).
  SpeechProblem problem = SpeechProblem.unavailable;
  String? lastLocale;

  @override
  SpeechProblem? lastProblem;

  @override
  Future<SpeechProblem?> listen({
    required String localeId,
    required void Function(String words, bool done) onWords,
  }) async {
    lastLocale = localeId;
    if (!available) return problem;
    final said = words ?? '';
    lastProblem = said.isEmpty ? SpeechProblem.notHeard : null;
    Future<void>.delayed(const Duration(milliseconds: 50), () => onWords(said, true));
    return null;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

class FakeScanner implements TextScanner {
  FakeScanner([this.text]);

  String? text;

  @override
  Future<String?> scan({required bool camera}) async => text;
}

class FakeReminderScheduler implements ReminderScheduler {
  final scheduled = <int, String>{};

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async => scheduled[id] = '$hour:$minute $body';

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
}
