import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why voice input didn't work, so the app can say so plainly instead of
/// failing silently (a common complaint about translator apps).
enum SpeechProblem {
  /// The microphone permission is off.
  noPermission,

  /// The phone has no speech recognition at all.
  unavailable,

  /// The phone can't recognise this language.
  languageMissing,

  /// Recognition for this language needs internet, and there is none.
  network,

  /// Nothing was heard.
  notHeard,
}

/// Turns speech into text, for one language at a time.
///
/// The language is always chosen by which button was pressed (patient or
/// nurse), never auto-detected, so it can't switch to the wrong one.
abstract class SpeechInput {
  /// Starts listening. [onWords] gets the words so far; [done] is true once
  /// listening has ended (the speaker tapped "Done", or stayed silent).
  /// Returns null if listening started, or the reason it couldn't.
  Future<SpeechProblem?> listen({
    required String localeId,
    required void Function(String words, bool done) onWords,
  });

  /// Why the last listen ended with no words, if known.
  SpeechProblem? get lastProblem;

  /// Ends listening; whatever was heard so far is kept and delivered.
  Future<void> stop();

  /// Ends listening and throws away what was heard.
  Future<void> cancel();
}

/// The phone's own speech recognition (free, built into Android).
class PhoneSpeechInput implements SpeechInput {
  final _stt = SpeechToText();
  bool? _ready;
  List<String> _locales = const [];
  void Function(String words, bool done)? _onWords;
  String _last = '';
  SpeechProblem? _problem;

  @override
  SpeechProblem? get lastProblem => _problem;

  Future<bool> _init() async {
    if (_ready == true) return true;
    try {
      _ready = await _stt.initialize(
        onError: _onError,
        onStatus: (status) {
          if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) _finish();
        },
      );
      if (_ready!) _locales = [for (final l in await _stt.locales()) l.localeId.replaceAll('-', '_')];
    } catch (_) {
      _ready = false;
    }
    return _ready!;
  }

  void _onError(SpeechRecognitionError error) {
    _problem = switch (error.errorMsg) {
      'error_permission' || 'error_insufficient_permissions' => SpeechProblem.noPermission,
      'error_language_not_supported' || 'error_language_unavailable' => SpeechProblem.languageMissing,
      'error_network' || 'error_network_timeout' || 'error_server' || 'error_server_disconnected' =>
        SpeechProblem.network,
      _ => SpeechProblem.notHeard,
    };
    // Keep whatever was heard before the error, so a cut-off never loses words.
    _finish();
  }

  void _finish() {
    final callback = _onWords;
    _onWords = null;
    callback?.call(_last, true);
  }

  @override
  Future<SpeechProblem?> listen({
    required String localeId,
    required void Function(String words, bool done) onWords,
  }) async {
    if (!await _init()) {
      // initialize() is false both when permission is refused and when the
      // phone has no recognizer; hasPermission tells them apart.
      bool permitted = false;
      try {
        permitted = await _stt.hasPermission;
      } catch (_) {}
      return permitted ? SpeechProblem.unavailable : SpeechProblem.noPermission;
    }
    // Some phones list only the language ("lt"), not "lt_LT".
    final language = localeId.split('_').first;
    final locale = _locales.contains(localeId)
        ? localeId
        : _locales.where((l) => l.split('_').first == language).firstOrNull ?? localeId;
    _last = '';
    _problem = null;
    _onWords = onWords;
    try {
      await _stt.listen(
        onResult: (result) {
          _last = result.recognizedWords;
          if (result.finalResult) {
            _finish();
          } else {
            _onWords?.call(_last, false);
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: locale,
          partialResults: true,
          // Dictation tolerates thinking pauses better than short commands.
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 60),
          // Patients in pain pause mid-sentence; don't cut them off.
          pauseFor: const Duration(seconds: 6),
        ),
      );
      return null;
    } catch (_) {
      _onWords = null;
      return SpeechProblem.unavailable;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
    _finish();
  }

  @override
  Future<void> cancel() async {
    _onWords = null;
    try {
      await _stt.cancel();
    } catch (_) {}
  }
}
