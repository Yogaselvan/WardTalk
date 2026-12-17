import 'package:google_mlkit_translation/google_mlkit_translation.dart';

/// Machine translation between languages identified by BCP-47 codes.
abstract class Translator {
  /// Makes sure the offline model for [code] is on the phone.
  /// Downloads it once if needed. Returns false if that isn't possible.
  Future<bool> ensureModel(String code);

  /// Whether the offline model for [code] is already on the phone.
  Future<bool> hasModel(String code);

  Future<String> translate(String text, {required String from, required String to});

  void dispose() {}
}

/// Google ML Kit's free on-device translation (works offline once the
/// language models are downloaded).
class MlKitTranslator implements Translator {
  final _models = OnDeviceTranslatorModelManager();
  final _translators = <String, OnDeviceTranslator>{};

  static TranslateLanguage? _language(String code) =>
      TranslateLanguage.values.where((l) => l.bcpCode == code).firstOrNull;

  @override
  Future<bool> hasModel(String code) async {
    if (code == 'en') return true;
    try {
      return await _models.isModelDownloaded(code);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> ensureModel(String code) async {
    if (code == 'en') return true;
    try {
      if (await _models.isModelDownloaded(code)) return true;
      return await _models.downloadModel(code, isWifiRequired: false);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> translate(String text, {required String from, required String to}) async {
    if (from == to || text.trim().isEmpty) return text;
    final source = _language(from);
    final target = _language(to);
    if (source == null || target == null) return text;
    final translator = _translators.putIfAbsent(
      '$from>$to',
      () => OnDeviceTranslator(sourceLanguage: source, targetLanguage: target),
    );
    return translator.translateText(text);
  }

  @override
  void dispose() {
    for (final t in _translators.values) {
      t.close();
    }
    _translators.clear();
  }
}
