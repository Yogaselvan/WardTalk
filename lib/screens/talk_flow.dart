import 'dart:async';

import 'package:flutter/material.dart';

import '../data/phrases.dart';
import '../services/app_scope.dart';
import '../services/checked_phrases.dart';
import '../services/conversation.dart';
import '../services/languages.dart';
import '../services/speech_input.dart';
import '../theme.dart';
import '../widgets/talk_widgets.dart';
import 'nurse_reply_screen.dart';
import 'question_screen.dart';
import 'show_screen.dart';

/// Free speech in both directions, translated on the phone.
///
/// Built around what goes wrong with translator apps at a bedside:
/// - **No hold-to-talk.** One tap starts listening; the speaker taps "Done".
///   A nurse who has never seen the app can't get the gesture wrong.
/// - **No cut-offs.** Long pauses are allowed, and words heard before an
///   error are kept.
/// - **No wrong-language guessing.** The button decides the language.
/// - **Check before sending.** The recognised words can be fixed first.
/// - **Checked phrases first.** If the sentence is one of our hand-written
///   phrases, that is used instead of machine translation.
/// - **Back-translation.** For machine translations, the patient sees what
///   the nurse will understand.
abstract final class TalkFlow {
  static Future<void> patient(BuildContext context, {bool typing = false, bool replace = false}) async {
    final scope = AppScope.of(context);
    if (!await _modelsReady(context)) return;
    if (!context.mounted) return;
    final said = await _capture(context, nurse: false, typing: typing);
    if (said == null || !context.mounted) return;

    final Widget page;
    final checked = CheckedPhrases.forPatient(said, inPatientLanguage: scope.localizer.known);
    if (checked != null) {
      page = ShowScreen(phrase: checked.phrase, replies: ShowScreen.repliesFor(checked.replies), checked: true);
    } else {
      final result = await _busy(context, () async {
        final lt = await scope.localizer.toLithuanian(said);
        String? back;
        try {
          back = await scope.localizer.fromLithuanian(lt);
        } catch (_) {}
        return (lt, back);
      }());
      if (result == null || !context.mounted) return;
      final (lt, back) = result;
      page = ShowScreen(
        phrase: Phrase(said, lt),
        replies: ShowScreen.repliesFor(const []),
        machine: true,
        backTranslation: back,
      );
    }
    final nav = Navigator.of(context);
    replace ? nav.pushReplacement(conversationRoute(page)) : nav.push(conversationRoute(page));
  }

  static Future<void> nurse(BuildContext context, {bool typing = false, bool replace = false}) async {
    final scope = AppScope.of(context);
    if (!await _modelsReady(context)) return;
    if (!context.mounted) return;
    final said = await _capture(context, nurse: true, typing: typing);
    if (said == null || !context.mounted) return;

    final Widget page;
    final checked = CheckedPhrases.forNurse(said);
    if (checked != null) {
      // A checked nurse question gets the right tap answers (yes/no, pain
      // scale, body area) instead of a translated sentence.
      scope.conversation.add(Speaker.nurse, checked.phrase, talk: true);
      page = checked.asks == null
          ? NurseReplyScreen(phrase: checked.phrase)
          : QuestionScreen(phrase: checked.phrase, kind: checked.asks!);
    } else {
      final translated = await _busy(context, scope.localizer.fromLithuanian(said));
      if (translated == null || !context.mounted) return;
      final phrase = Phrase(translated, said);
      scope.conversation.add(Speaker.nurse, phrase, machine: true);
      page = NurseReplyScreen(phrase: phrase, machine: true);
    }
    final nav = Navigator.of(context);
    replace ? nav.pushReplacement(conversationRoute(page)) : nav.push(conversationRoute(page));
  }

  /// Offline translation needs a one-time model download (about 30 MB per
  /// language). Asks first, then shows progress.
  static Future<bool> _modelsReady(BuildContext context) async {
    final localizer = AppScope.of(context).localizer;
    if (await localizer.talkModelsReady()) return true;
    if (!context.mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.download_rounded, color: Palette.primary),
        title: Text(context.tr('Download offline translation?')),
        content: Text(
          context.tr('One time only, about 30 MB per language. After that, speaking and typing work without internet.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('Not now'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.tr('Download'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return false;
    final done = await _busy(context, localizer.ensureTalkModels(), label: 'Downloading…');
    if (done != true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('Download failed. Connect to the internet and try again.'))));
    }
    return done == true;
  }

  static Future<T?> _busy<T>(BuildContext context, Future<T> work, {String label = 'Translating…'}) async {
    final nav = Navigator.of(context, rootNavigator: true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
                const SizedBox(width: Space.lg),
                Expanded(child: Text(context.tr(label))),
              ],
            ),
          ),
        ),
      ),
    );
    try {
      return await work;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr('Translation failed. Please try again.'))));
      }
      return null;
    } finally {
      nav.pop();
    }
  }

  static Future<String?> _capture(BuildContext context, {required bool nurse, required bool typing}) =>
      showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (_) => CaptureSheet(nurse: nurse, typing: typing),
      );
}

/// Listens (or lets you type), lets you check the words, and returns them.
class CaptureSheet extends StatefulWidget {
  const CaptureSheet({super.key, required this.nurse, this.typing = false});

  final bool nurse;
  final bool typing;

  @override
  State<CaptureSheet> createState() => _CaptureSheetState();
}

enum _Mode { listening, review, failed, typing }

class _CaptureSheetState extends State<CaptureSheet> with SingleTickerProviderStateMixin {
  late _Mode _mode = widget.typing ? _Mode.typing : _Mode.listening;
  String _words = '';

  /// Why voice didn't work, shown above the text box.
  SpeechProblem? _problem;
  final _text = TextEditingController();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late SpeechInput _input;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    if (_mode == _Mode.listening) WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _input = AppScope.of(context).speechInput;
  }

  @override
  void dispose() {
    _input.cancel();
    _pulse.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Listens; with [append], adds to the words already there.
  Future<void> _listen({bool append = false}) async {
    final scope = AppScope.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final before = append ? _text.text.trim() : '';
    setState(() {
      _mode = _Mode.listening;
      _words = '';
      _problem = null;
    });
    if (!reduceMotion) _pulse.repeat(reverse: true);
    final problem = await _input.listen(
      localeId: widget.nurse ? lithuanianSpeech : scope.localizer.language.speechLocale,
      onWords: (words, done) {
        if (!mounted) return;
        setState(() => _words = words);
        if (!done) return;
        _pulse.stop();
        final all = [before, words.trim()].where((w) => w.isNotEmpty).join(' ');
        if (all.isEmpty) {
          final why = _input.lastProblem;
          setState(() {
            if (why == null || why == SpeechProblem.notHeard) {
              _mode = _Mode.failed;
            } else {
              // Voice can't work right now — say why, and offer typing.
              _problem = why;
              _mode = _Mode.typing;
            }
          });
        } else {
          // Never send straight away: misheard or phantom words are the
          // most common voice-translation failure. Let the speaker check.
          _text.text = all;
          setState(() => _mode = _Mode.review);
        }
      },
    );
    if (problem != null && mounted) {
      _pulse.stop();
      setState(() {
        _problem = problem;
        _mode = _Mode.typing;
      });
    }
  }

  void _done() => _input.stop();

  void _send() {
    final text = _text.text.trim();
    if (text.isNotEmpty) Navigator.of(context).pop(text);
  }

  /// Nurse-facing text is Lithuanian first, with the patient's language below.
  (String, String?) _t(String lt, String en) => widget.nurse ? (lt, context.tr(en)) : (context.tr(en), null);

  bool get _isChecked {
    final text = _text.text;
    if (text.trim().isEmpty) return false;
    return widget.nurse
        ? CheckedPhrases.forNurse(text) != null
        : CheckedPhrases.forPatient(text, inPatientLanguage: AppScope.of(context).localizer.known) != null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final accent = widget.nurse ? Palette.nurse : Palette.primary;
    final soft = widget.nurse ? Palette.nurseSoft : Palette.primarySoft;
    final language = AppScope.of(context).localizer.language;

    final (title, subtitle) = switch (_mode) {
      _Mode.listening =>
        widget.nurse ? _t('Kalbėkite lietuviškai', 'Nurse: speak Lithuanian') : _t('', 'Speak now'),
      _Mode.review =>
        widget.nurse ? _t('Ar teisingai išgirdau?', 'Nurse: is this right?') : _t('', 'Is this right?'),
      _Mode.failed => _t('Neišgirdau. Bandykite dar kartą.', 'Didn\'t catch that. Try again.'),
      _Mode.typing =>
        widget.nurse ? _t('Parašykite lietuviškai', 'Nurse: type in Lithuanian') : _t('', 'Type your message'),
    };

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: text.titleLarge?.copyWith(color: accent)),
              if (subtitle != null) Text(subtitle, style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
              if (!widget.nurse && _mode != _Mode.failed)
                Text(language.nativeName, style: text.bodyMedium?.copyWith(color: Palette.inkMuted)),
              const SizedBox(height: Space.lg),
              if (_mode == _Mode.typing || _mode == _Mode.review)
                ..._editor(context, accent: accent, soft: soft)
              else
                ..._listener(context, accent: accent, soft: soft),
            ],
          ),
        ),
      ),
    );
  }

  /// The microphone while listening (or after hearing nothing).
  List<Widget> _listener(BuildContext context, {required Color accent, required Color soft}) {
    final text = Theme.of(context).textTheme;
    final failed = _mode == _Mode.failed;
    return [
      Center(
        child: Semantics(
          button: true,
          label: failed ? 'Listen again' : 'Done',
          child: GestureDetector(
            // Tap the mic to finish, or to try again — never hold.
            onTap: failed ? _listen : _done,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) => Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: soft,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.25 * _pulse.value),
                      blurRadius: 10 + 30 * _pulse.value,
                      spreadRadius: 6 * _pulse.value,
                    ),
                  ],
                ),
                child: child,
              ),
              child: Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                  child: Icon(failed ? Icons.refresh_rounded : Icons.mic_rounded, color: Colors.white, size: 44),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: Space.lg),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Text(
          failed
              ? (widget.nurse ? 'Paspauskite mikrofoną' : context.tr('Tap the microphone'))
              : _words.isEmpty
              ? (widget.nurse ? 'Klausausi… Kalbėkite.' : context.tr('Listening… Take your time.'))
              : _words,
          textAlign: TextAlign.center,
          style: text.titleLarge?.copyWith(color: _words.isEmpty ? Palette.inkMuted : Palette.ink),
        ),
      ),
      const SizedBox(height: Space.md),
      if (!failed) ...[
        FilledButton.icon(
          onPressed: _done,
          style: FilledButton.styleFrom(backgroundColor: accent, minimumSize: const Size.fromHeight(56)),
          icon: const Icon(Icons.check_rounded),
          label: Text(widget.nurse ? 'Baigiau · ${context.tr('Done')}' : context.tr('Done')),
        ),
        const SizedBox(height: Space.sm),
      ],
      OutlinedButton.icon(
        onPressed: () {
          _input.cancel();
          _pulse.stop();
          setState(() {
            _text.text = _words;
            _mode = _Mode.typing;
          });
        },
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        icon: const Icon(Icons.keyboard_rounded),
        label: Text(widget.nurse ? 'Rašyti · ${context.tr('Type')}' : context.tr('Type instead')),
      ),
    ];
  }

  /// The text box: for typing, or for checking what was heard.
  List<Widget> _editor(BuildContext context, {required Color accent, required Color soft}) {
    final review = _mode == _Mode.review;
    final problem = _problem;
    return [
      if (problem != null) ...[_ProblemBanner(problem: problem, nurse: widget.nurse), const SizedBox(height: Space.md)],
      TextField(
        controller: _text,
        autofocus: !review,
        minLines: 2,
        maxLines: 5,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _send(),
        style: const TextStyle(fontSize: 20),
        decoration: InputDecoration(
          filled: true,
          fillColor: soft.withValues(alpha: 0.5),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          hintText: widget.nurse ? 'Pvz.: Ar jums skauda?' : null,
          suffixIcon: review ? const Icon(Icons.edit_rounded, color: Palette.inkMuted) : null,
        ),
      ),
      const SizedBox(height: Space.sm),
      if (_isChecked)
        const Align(alignment: AlignmentDirectional.centerStart, child: CheckedNote(compact: true))
      else if (review)
        Text(
          widget.nurse
              ? 'Pataisykite, jei neteisingai. · ${context.tr('Fix any wrong words.')}'
              : context.tr('Fix any wrong words before translating.'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Palette.inkMuted),
        ),
      const SizedBox(height: Space.md),
      FilledButton.icon(
        onPressed: _text.text.trim().isEmpty ? null : _send,
        style: FilledButton.styleFrom(backgroundColor: accent, minimumSize: const Size.fromHeight(56)),
        icon: const Icon(Icons.translate_rounded),
        label: Text(widget.nurse ? 'Versti' : context.tr('Translate')),
      ),
      if (review) ...[
        const SizedBox(height: Space.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _listen(append: true),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                icon: const Icon(Icons.add_rounded),
                label: Text(widget.nurse ? 'Dar · ${context.tr('Add more')}' : context.tr('Add more')),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _listen(),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                icon: const Icon(Icons.mic_rounded),
                label: Text(widget.nurse ? 'Iš naujo · ${context.tr('Again')}' : context.tr('Speak again')),
              ),
            ),
          ],
        ),
      ],
    ];
  }
}

/// Says plainly why voice input isn't working.
class _ProblemBanner extends StatelessWidget {
  const _ProblemBanner({required this.problem, required this.nurse});

  final SpeechProblem problem;
  final bool nurse;

  @override
  Widget build(BuildContext context) {
    final (lt, en) = switch (problem) {
      SpeechProblem.noPermission => (
        'Mikrofonas išjungtas. Rašykite.',
        'The microphone is off for WardTalk. Turn it on in phone Settings, or type.',
      ),
      SpeechProblem.unavailable => (
        'Balso įvestis neveikia. Rašykite.',
        'This phone has no voice input. Please type.',
      ),
      SpeechProblem.languageMissing => (
        'Šis telefonas neatpažįsta šios kalbos. Rašykite.',
        'This phone can\'t recognise speech in this language. Please type.',
      ),
      SpeechProblem.network => (
        'Balsui reikia interneto. Rašykite.',
        'Voice needs internet on this phone. Typing works offline.',
      ),
      SpeechProblem.notHeard => ('Neišgirdau. Rašykite.', 'Didn\'t catch that. Please type.'),
    };
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(color: const Color(0xFFFFF4E5), borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.mic_off_rounded, size: 20, color: Color(0xFF9A4A06)),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              nurse ? '$lt\n${context.tr(en)}' : context.tr(en),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF5C2C03)),
            ),
          ),
        ],
      ),
    );
  }
}
