import '../data/phrases.dart';

/// A free-speech sentence that turned out to be one of WardTalk's own
/// hand-written phrases, so no machine translation is needed.
class CheckedMatch {
  const CheckedMatch(this.phrase, {this.replies = const [], this.asks});

  final Phrase phrase;

  /// Nurse replies that fit (for a patient phrase).
  final List<NurseReply> replies;

  /// How the patient should answer (for a nurse question).
  final AnswerKind? asks;
}

/// Finds hand-written phrases inside free speech or typing.
///
/// Machine translation can get medical sentences wrong, and nobody at the
/// bedside can check it. When what was said is one of our checked phrases,
/// the checked Lithuanian (or English) is used instead.
///
/// Matching is deliberately strict: the same words, ignoring case,
/// punctuation and "please". A near-miss falls back to machine translation,
/// clearly labelled, rather than guessing a different medical sentence.
abstract final class CheckedPhrases {
  static final _punctuation = RegExp(r"[^\p{L}\p{N}\s]", unicode: true);
  static final _spaces = RegExp(r'\s+');
  static const _filler = {'please', 'prašau', 'nurse', 'sesute'};

  static String normalize(String text) => text
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll("'", '')
      .replaceAll(_punctuation, ' ')
      .split(_spaces)
      .where((w) => w.isNotEmpty && !_filler.contains(w))
      .join(' ');

  static Iterable<CheckedMatch> get _patient sync* {
    for (final need in [...Phrases.needs, Phrases.urgent]) {
      for (final o in need.options) {
        yield CheckedMatch(o, replies: need.replies);
      }
    }
    for (final b in Phrases.basics) {
      yield CheckedMatch(b);
    }
    yield const CheckedMatch(Phrases.understood);
  }

  static Iterable<CheckedMatch> get _nurse sync* {
    for (final t in Phrases.nurseTopics) {
      for (final q in t.questions) {
        yield CheckedMatch(q.phrase, asks: q.answer);
      }
    }
    for (final need in [...Phrases.needs, Phrases.urgent]) {
      for (final r in need.replies) {
        yield CheckedMatch(r.phrase, asks: r.asks);
      }
    }
    for (final r in Phrases.commonReplies) {
      yield CheckedMatch(r.phrase, asks: r.asks);
    }
  }

  /// [said] by the patient, in English or their own language. [inPatientLanguage]
  /// gives a phrase's English text in the patient's language (or null if
  /// that translation isn't known yet).
  static CheckedMatch? forPatient(String said, {String? Function(String english)? inPatientLanguage}) {
    final key = normalize(said);
    if (key.isEmpty) return null;
    for (final m in _patient) {
      if (normalize(m.phrase.en) == key) return m;
      final own = inPatientLanguage?.call(m.phrase.en);
      if (own != null && normalize(own) == key) return m;
    }
    return null;
  }

  /// [said] by the nurse, in Lithuanian.
  static CheckedMatch? forNurse(String said) {
    final key = normalize(said);
    if (key.isEmpty) return null;
    for (final m in _nurse) {
      if (normalize(m.phrase.lt) == key) return m;
    }
    return null;
  }
}
