import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Speaks Lithuanian (and English) with the phone's own offline voice.
/// If no Lithuanian voice is installed, the app still shows the text.
class Speech extends ChangeNotifier {
  Speech([this._tts]);

  FlutterTts? _tts;
  bool enabled = true;

  /// Null until checked.
  bool? lithuanianAvailable;

  Future<void> init() async {
    try {
      final tts = _tts ??= FlutterTts();
      await tts.setSpeechRate(0.42);
      await tts.setPitch(1.0);
      final available = await tts.isLanguageAvailable('lt-LT');
      lithuanianAvailable = available == true || available == 1;
    } catch (_) {
      lithuanianAvailable = false;
    }
    notifyListeners();
  }

  Future<void> speakLithuanian(String text) => _say(text, 'lt-LT', requireLanguage: true);

  Future<void> speakEnglish(String text) => _say(text, 'en-US');

  /// Speaks in any language the phone has a voice for (the patient's own).
  Future<void> speak(String text, String locale) => _say(text, locale);

  Future<void> _say(String text, String language, {bool requireLanguage = false}) async {
    final tts = _tts;
    if (!enabled || tts == null) return;
    if (requireLanguage && lithuanianAvailable == false) return;
    try {
      await tts.stop();
      await tts.setLanguage(language);
      await tts.speak(text);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  void setEnabled(bool value) {
    enabled = value;
    if (!value) stop();
    notifyListeners();
  }
}
