/// A language the patient can use. The nurse side is always Lithuanian.
enum PatientLanguage {
  english('en', 'English', 'English', 'anglų', 'en-US', 'en_US'),
  ukrainian('uk', 'Українська', 'Ukrainian', 'ukrainiečių', 'uk-UA', 'uk_UA'),
  russian('ru', 'Русский', 'Russian', 'rusų', 'ru-RU', 'ru_RU'),
  hindi('hi', 'हिन्दी', 'Hindi', 'hindi', 'hi-IN', 'hi_IN'),
  tamil('ta', 'தமிழ்', 'Tamil', 'tamilų', 'ta-IN', 'ta_IN'),
  arabic('ar', 'العربية', 'Arabic', 'arabų', 'ar-SA', 'ar_SA', rtl: true);

  const PatientLanguage(
    this.code,
    this.nativeName,
    this.englishName,
    this.lithuanianName,
    this.ttsLocale,
    this.speechLocale, {
    this.rtl = false,
  });

  /// BCP-47 code, as used by the on-device translator.
  final String code;
  final String nativeName;
  final String englishName;

  /// Fits "Kalbu … kalba." ("I speak … language.") in Lithuanian.
  final String lithuanianName;
  final String ttsLocale;
  final String speechLocale;
  final bool rtl;

  bool get isEnglish => this == PatientLanguage.english;

  static PatientLanguage fromCode(String? code) =>
      PatientLanguage.values.firstWhere((l) => l.code == code, orElse: () => PatientLanguage.english);
}

const lithuanianCode = 'lt';
const lithuanianTts = 'lt-LT';
const lithuanianSpeech = 'lt_LT';
