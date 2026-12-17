import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'languages.dart';
import 'translator.dart';

/// Shows the patient side of the app in the patient's own language.
///
/// English and Lithuanian texts are written by hand. Other patient
/// languages are machine-translated from English once, on the phone, and
/// cached — so after setup everything works offline.
class Localizer extends ChangeNotifier {
  Localizer(this.translator);

  final Translator translator;
  PatientLanguage language = PatientLanguage.english;

  final _cache = <String, String>{};
  final _pending = <String>{};

  static const _languageKey = 'patient_language';
  String get _cacheKey => 'translations_${language.code}';

  bool get isEnglish => language.isEnglish;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    language = PatientLanguage.fromCode(prefs.getString(_languageKey));
    final raw = prefs.getString(_cacheKey);
    if (raw != null) {
      try {
        _cache.addAll((jsonDecode(raw) as Map).cast<String, String>());
      } catch (_) {}
    }
    notifyListeners();
  }

  /// [english] in the patient's language. Unknown texts are translated in
  /// the background; until then the English text is shown.
  String tr(String english) {
    if (isEnglish || english.trim().isEmpty) return english;
    final cached = _cache[english];
    if (cached != null) return cached;
    _translateLater(english);
    return english;
  }

  /// [english] in the patient's language if already known, without
  /// starting a translation.
  String? known(String english) => isEnglish ? english : _cache[english];

  void _translateLater(String english) {
    if (!_pending.add(english)) return;
    final lang = language;
    translator
        .translate(english, from: 'en', to: lang.code)
        .then(
          (value) {
            _pending.remove(english);
            if (lang != language) return;
            _cache[english] = value;
            _notifySoon();
            _scheduleSave();
          },
          onError: (Object _) {
            _pending.remove(english);
          },
        );
  }

  bool _notifyScheduled = false;

  /// Translations arrive one by one; rebuild the screen once for a batch.
  void _notifySoon() {
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      _notifyScheduled = false;
      notifyListeners();
    });
  }

  bool _saveScheduled = false;

  void _scheduleSave() {
    if (_saveScheduled) return;
    _saveScheduled = true;
    Future<void>.delayed(const Duration(seconds: 1), () async {
      _saveScheduled = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(_cache));
    });
  }

  /// Switches language: downloads the offline models once, then translates
  /// [texts] up front so the app is instantly in the new language.
  /// Returns false if the models couldn't be downloaded.
  Future<bool> setLanguage(
    PatientLanguage next, {
    required List<String> texts,
    void Function(double progress)? onProgress,
  }) async {
    if (!next.isEnglish) {
      final ok = await translator.ensureModel(next.code) && await translator.ensureModel(lithuanianCode);
      if (!ok) return false;
    }
    final prefs = await SharedPreferences.getInstance();
    language = next;
    _cache.clear();
    _pending.clear();
    final raw = prefs.getString(_cacheKey);
    if (raw != null) {
      try {
        _cache.addAll((jsonDecode(raw) as Map).cast<String, String>());
      } catch (_) {}
    }
    if (!next.isEnglish) {
      final todo = texts.toSet().where((t) => !_cache.containsKey(t)).toList();
      for (final (i, text) in todo.indexed) {
        try {
          _cache[text] = await translator.translate(text, from: 'en', to: next.code);
        } catch (_) {}
        onProgress?.call((i + 1) / todo.length);
      }
      await prefs.setString(_cacheKey, jsonEncode(_cache));
    }
    await prefs.setString(_languageKey, next.code);
    notifyListeners();
    return true;
  }

  /// Machine-translates text the patient wrote or said into Lithuanian.
  Future<String> toLithuanian(String text) => translator.translate(text, from: language.code, to: lithuanianCode);

  /// Machine-translates what the nurse wrote or said into the patient's language.
  Future<String> fromLithuanian(String text) => translator.translate(text, from: lithuanianCode, to: language.code);

  /// Whether free-text translation works offline right now.
  Future<bool> talkModelsReady() async =>
      await translator.hasModel(lithuanianCode) && await translator.hasModel(language.code);

  /// Downloads Lithuanian (and the patient's language) once, for offline use.
  Future<bool> ensureTalkModels() async =>
      await translator.ensureModel(lithuanianCode) && await translator.ensureModel(language.code);
}
