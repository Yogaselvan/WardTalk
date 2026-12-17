import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wardtalk/data/phrases.dart';
import 'package:wardtalk/main.dart';
import 'package:wardtalk/services/app_scope.dart';
import 'package:wardtalk/services/conversation.dart';
import 'package:wardtalk/services/demo_data.dart';
import 'package:wardtalk/services/fakes.dart';
import 'package:wardtalk/services/languages.dart';
import 'package:wardtalk/services/localizer.dart';
import 'package:wardtalk/services/records.dart';
import 'package:wardtalk/services/speech.dart';
import 'package:wardtalk/services/speech_input.dart';
import 'package:wardtalk/services/checked_phrases.dart';

void main() {
  late Conversation conversation;
  late FakeTranslator translator;
  late FakeSpeechInput speechInput;
  late FakeScanner scanner;
  late FakeReminderScheduler scheduler;
  late AppServices services;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    conversation = Conversation(persist: false);
    translator = FakeTranslator(
      dictionary: {
        'Can I call my family?': 'Ar galiu paskambinti šeimai?',
        'Taip, žinoma.': 'Yes, of course.',
        'Gerti po vieną tabletę.': 'Take one tablet.',
      },
    );
    speechInput = FakeSpeechInput();
    scanner = FakeScanner();
    scheduler = FakeReminderScheduler();
    services = AppServices(
      speech: Speech(),
      conversation: conversation,
      localizer: Localizer(translator),
      speechInput: speechInput,
      scanner: scanner,
      card: CardStore(),
      diary: Diary(scheduler),
      documents: DocumentStore(),
    );
  });

  Future<void> launch(WidgetTester tester, {bool intro = false}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(WardTalkApp(services: services, showIntro: intro));
    await tester.pumpAndSettle();
  }

  testWidgets('the intro leads to the home screen', (tester) async {
    await launch(tester, intro: true);
    expect(find.text('Tap what you need'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('What do you need?'), findsOneWidget);
  });

  testWidgets('tapping a need shows it in Lithuanian, and the nurse reply in English', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Water'));
    await tester.pumpAndSettle();

    // The nurse-facing screen.
    expect(find.text('Norėčiau atsigerti vandens.'), findsOneWidget);
    expect(find.text('Atsakykite paliesdami'), findsOneWidget);

    await tester.tap(find.text('Atnešiu vandens.'));
    await tester.pumpAndSettle();

    // The patient-facing screen.
    expect(find.text('I\'ll bring water.'), findsOneWidget);
    expect(conversation.messages.map((m) => m.speaker), [Speaker.patient, Speaker.nurse]);
  });

  testWidgets('a need with several options asks which one', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Toilet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I need a bedpan.'));
    await tester.pumpAndSettle();
    expect(find.text('Man reikia basono.'), findsOneWidget);
  });

  testWidgets('the pain screen builds a sentence from the area and level', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Pain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stomach'));
    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show to nurse'));
    await tester.pumpAndSettle();
    expect(find.text('Man skauda pilvą. Skausmas: 7 iš 10'), findsOneWidget);

    // It also goes into the recovery diary.
    expect(services.diary.pain.single.level, 7);
    expect(services.diary.pain.single.area, 'Stomach');
  });

  testWidgets('a nurse question is answered by the patient with a tap', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Nurse'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ar valgėte?'), 300);
    await tester.tap(find.text('Ar valgėte?'));
    await tester.pumpAndSettle();

    expect(find.text('Have you eaten?'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(find.text('Taip'), findsWidgets);
    expect(conversation.messages.last.phrase.lt, 'Taip');
  });

  testWidgets('the urgent button is always on the home screen', (tester) async {
    await launch(tester);
    expect(find.text('Call a doctor now'), findsOneWidget);
    await tester.tap(find.text('Call a doctor now'));
    await tester.pumpAndSettle();
    expect(find.text('Prašau skubiai pakviesti gydytoją!'), findsOneWidget);
  });

  testWidgets('history shows the conversation in both languages', (tester) async {
    conversation.add(Speaker.patient, const Phrase('I am cold.', 'Man šalta.'));
    conversation.add(Speaker.nurse, const Phrase('I\'ll bring a blanket.', 'Atnešiu antklodę.'));
    await launch(tester);
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Man šalta.'), findsOneWidget);
    expect(find.text('I\'ll bring a blanket.'), findsOneWidget);
  });

  test('every phrase has both languages and no duplicate need ids', () {
    final all = [
      for (final n in [...Phrases.needs, Phrases.urgent]) ...n.options,
      ...Phrases.basics,
      for (final t in Phrases.nurseTopics)
        for (final q in t.questions) q.phrase,
      for (final r in Phrases.commonReplies) r.phrase,
    ];
    for (final p in all) {
      expect(p.en.trim(), isNotEmpty);
      expect(p.lt.trim(), isNotEmpty);
    }
    final ids = Phrases.needs.map((n) => n.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('messages survive a save and load', () async {
    final saved = Conversation()..add(Speaker.patient, const Phrase('Yes', 'Taip'));
    await Future<void>.delayed(Duration.zero);
    final loaded = Conversation();
    await loaded.load();
    expect(loaded.messages.single.phrase.lt, 'Taip');
    expect(saved.messages, hasLength(1));
  });

  testWidgets('free speech is translated both ways', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Talk'));
    await tester.pumpAndSettle();

    // The patient speaks; the first time, the offline models are downloaded.
    speechInput.words = 'Can I call my family?';
    await tester.tap(find.text('I speak'));
    await tester.pumpAndSettle();
    expect(find.text('Download offline translation?'), findsOneWidget);
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(speechInput.lastLocale, 'en_US');
    // Nothing is sent before the speaker has checked the words.
    expect(find.text('Is this right?'), findsOneWidget);
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    expect(find.text('Ar galiu paskambinti šeimai?'), findsOneWidget);
    expect(find.text('Automatinis vertimas'), findsOneWidget);

    // The nurse answers by voice, in Lithuanian.
    speechInput.words = 'Taip, žinoma.';
    await tester.tap(find.text('Atsakyti balsu'));
    await tester.pumpAndSettle();
    expect(speechInput.lastLocale, 'lt_LT');
    await tester.tap(find.text('Versti'));
    await tester.pumpAndSettle();
    expect(find.text('Yes, of course.'), findsOneWidget);
    expect(conversation.messages.every((m) => m.machine), isTrue);
    expect(conversation.messages.map((m) => m.speaker), [Speaker.patient, Speaker.nurse]);
  });

  testWidgets('typing works when voice input is unavailable', (tester) async {
    translator.downloaded.add('lt');
    speechInput.available = false;
    await launch(tester);
    await tester.tap(find.text('Talk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I speak'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Can I call my family?');
    await tester.pump();
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    expect(find.text('Ar galiu paskambinti šeimai?'), findsOneWidget);
  });

  testWidgets('the medical card is shown to staff in Lithuanian', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create my card'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Alex Kumar');
    await tester.tap(find.text('A+'));
    await tester.tap(find.text('Penicillin'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(services.card.card.allergies, {'penicillin'});
    await tester.tap(find.text('Show to staff'));
    await tester.pumpAndSettle();
    expect(find.text('Alex Kumar'), findsOneWidget);
    expect(find.text('Penicilinas'), findsOneWidget);
    expect(find.text('A (II) Rh+'), findsOneWidget);
    expect(find.text('Nekalbu lietuviškai. Kalbu anglų kalba.'), findsOneWidget);
  });

  testWidgets('a scanned Lithuanian document is translated and saved', (tester) async {
    scanner.text = 'Gerti po vieną tabletę.';
    await launch(tester);
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan a document'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();
    expect(find.text('Take one tablet.'), findsOneWidget);
    expect(services.documents.documents.single.original, 'Gerti po vieną tabletę.');
  });

  testWidgets('the diary charts pain and schedules reminders', (tester) async {
    services.diary.logPain(4, at: DateTime.now().subtract(const Duration(hours: 3)));
    services.diary.logPain(6);
    await services.diary.addReminder('Paracetamol', 8, 0, title: 'Time for your medicine');
    await launch(tester);
    await tester.tap(find.text('Diary'));
    await tester.pumpAndSettle();
    expect(find.text('Latest'), findsOneWidget);
    expect(find.text('Paracetamol'), findsWidgets);
    expect(scheduler.scheduled.values.single, '8:0 Paracetamol');

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(scheduler.scheduled, isEmpty);
  });

  testWidgets('night mode has a flashing "please come" screen', (tester) async {
    await launch(tester);
    await tester.tap(find.byTooltip('Night mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Please come'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Prašau, ateikite'), findsOneWidget);
    expect(conversation.messages.last.phrase.lt, 'Prašau, ateikite.');
    await tester.tap(find.textContaining('Slaugytoja atėjo'));
    await tester.pumpAndSettle();
    expect(find.text('Night mode'), findsOneWidget);
  });

  test('a new language is translated up front and remembered', () async {
    final localizer = Localizer(translator);
    final ok = await localizer.setLanguage(PatientLanguage.ukrainian, texts: ['Water']);
    expect(ok, isTrue);
    expect(localizer.tr('Water'), '[uk] Water');
    final reloaded = Localizer(translator);
    await reloaded.load();
    expect(reloaded.language, PatientLanguage.ukrainian);
    expect(reloaded.tr('Water'), '[uk] Water');
  });

  test('switching language fails cleanly without the download', () async {
    translator.modelsAvailable = false;
    final localizer = Localizer(translator);
    expect(await localizer.setLanguage(PatientLanguage.tamil, texts: const []), isFalse);
    expect(localizer.language, PatientLanguage.english);
  });

  Future<void> openTalk(WidgetTester tester) async {
    translator.downloaded.add('lt');
    await launch(tester);
    await tester.tap(find.text('Talk'));
    await tester.pumpAndSettle();
  }

  testWidgets('misheard words can be fixed before translating, and the patient sees a back-translation',
      (tester) async {
    await openTalk(tester);
    speechInput.words = 'Can I call my fumily?';
    await tester.tap(find.text('I speak'));
    await tester.pumpAndSettle();
    expect(find.text('Can I call my fumily?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Can I call my family?');
    await tester.pump();
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    expect(find.text('Ar galiu paskambinti šeimai?'), findsOneWidget);
    expect(find.text('Check: the nurse will understand'), findsOneWidget);
  });

  testWidgets('a spoken sentence that is a checked phrase skips machine translation', (tester) async {
    await openTalk(tester);
    speechInput.words = 'i am in pain';
    await tester.tap(find.text('I speak'));
    await tester.pumpAndSettle();
    expect(find.text('Checked phrase'), findsOneWidget);
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    expect(find.text('Man skauda.'), findsOneWidget);
    expect(find.text('Patikrinta frazė'), findsOneWidget);
    expect(find.text('Automatinis vertimas'), findsNothing);
    expect(conversation.messages.single.checked, isTrue);
  });

  testWidgets('a nurse asking a checked question by voice gets tap answers', (tester) async {
    await openTalk(tester);
    speechInput.words = 'Ar valgėte?';
    await tester.tap(find.text('Slaugytoja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Versti'));
    await tester.pumpAndSettle();
    expect(find.text('Have you eaten?'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(conversation.messages.last.phrase.lt, 'Taip');
  });

  testWidgets('voice problems are explained instead of failing silently', (tester) async {
    speechInput
      ..available = false
      ..problem = SpeechProblem.noPermission;
    await openTalk(tester);
    await tester.tap(find.text('I speak'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The microphone is off'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  test('checked phrases match strictly, ignoring case, punctuation and "please"', () {
    expect(CheckedPhrases.forPatient('I am in pain')?.phrase.lt, 'Man skauda.');
    expect(CheckedPhrases.forPatient('Please, I am in pain!')?.phrase.lt, 'Man skauda.');
    expect(CheckedPhrases.forPatient('I am in a lot of pain'), isNull);
    expect(CheckedPhrases.forNurse('kur skauda')?.asks, AnswerKind.bodyArea);
    expect(CheckedPhrases.forNurse('Ar jums labai skauda?'), isNull);
  });

  group('landscape', () {
    // A phone turned sideways: short and wide. Any overflow fails the test.
    Future<void> launchWide(WidgetTester tester, {bool intro = false}) async {
      tester.view.physicalSize = const Size(2400, 1080);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(WardTalkApp(services: services, showIntro: intro));
      await tester.pumpAndSettle();
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      if (find.text(text).evaluate().isEmpty) {
        // Lists build lazily: scroll the screen's main list until it appears.
        // (Text fields have their own scrollables; skip those.)
        final main = find.byType(Scrollable).evaluate().where((e) => e.findAncestorWidgetOfExactType<EditableText>() == null).last;
        await tester.scrollUntilVisible(find.text(text), 120, scrollable: find.byElementPredicate((e) => e == main));
      }
      await tester.ensureVisible(find.text(text).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).first);
      await tester.pumpAndSettle();
    }

    Future<void> back(WidgetTester tester) async {
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.pop();
      await tester.pumpAndSettle();
    }

    testWidgets('the intro fits', (tester) async {
      await launchWide(tester, intro: true);
      for (var i = 0; i < 3; i++) {
        final next = find.text('Next');
        if (next.evaluate().isEmpty) break;
        await tapText(tester, 'Next');
      }
    });

    testWidgets('home, needs, pain and urgent fit', (tester) async {
      await launchWide(tester);
      expect(find.text('What do you need?'), findsOneWidget);
      await tapText(tester, 'Water');
      expect(find.text('Norėčiau atsigerti vandens.'), findsOneWidget);
      await tapText(tester, 'Atnešiu vandens.');
      expect(find.text('I\'ll bring water.'), findsOneWidget);
      await back(tester);
      await tapText(tester, 'Toilet');
      await tapText(tester, 'I need a bedpan.');
      await back(tester);
      await tapText(tester, 'Pain');
      await tapText(tester, 'Stomach');
      await tapText(tester, '7');
      await tapText(tester, 'Show to nurse');
      await back(tester);
      await tapText(tester, 'Call a doctor now');
      await back(tester);
    });

    testWidgets('every tab fits', (tester) async {
      services.diary.logPain(4, at: DateTime.now().subtract(const Duration(hours: 3)));
      services.diary.logPain(6);
      await launchWide(tester);
      for (final tab in ['Talk', 'Nurse', 'Diary', 'Me', 'I need']) {
        await tapText(tester, tab);
      }
    });

    testWidgets('nurse questions and talk fit', (tester) async {
      translator.downloaded.add('lt');
      await launchWide(tester);
      await tapText(tester, 'Nurse');
      await tapText(tester, 'Ar valgėte?');
      await tapText(tester, 'Yes');
      await back(tester);
      await tapText(tester, 'Talk');
      speechInput.words = 'Can I call my family?';
      await tapText(tester, 'I speak');
      expect(find.text('Is this right?'), findsOneWidget);
      await tapText(tester, 'Translate');
      expect(find.text('Ar galiu paskambinti šeimai?'), findsOneWidget);
    });

    testWidgets('the medical card, scanner, history and night mode fit', (tester) async {
      scanner.text = 'Gerti po vieną tabletę.';
      await launchWide(tester);
      await tapText(tester, 'Me');
      await tapText(tester, 'Create my card');
      await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Alex Kumar');
      await tapText(tester, 'Penicillin');
      await tapText(tester, 'Save');
      await tapText(tester, 'Show to staff');
      final list = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(find.text('Penicilinas'), 120, scrollable: list);
      expect(find.text('Penicilinas'), findsOneWidget);
      await back(tester);
      await tapText(tester, 'Scan a document');
      await tapText(tester, 'Take a photo');
      await back(tester);
      await tapText(tester, 'History');
      await back(tester);
      await tapText(tester, 'Night mode');
      // The flashing never settles, so pump by hand.
      await tester.tap(find.text('Please come'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.tap(find.textContaining('Slaugytoja atėjo'));
      await tester.pumpAndSettle();
    });
  });

  test('demo data fills an empty card and diary once, and never overwrites', () async {
    await seedDemoData(services);
    expect(services.card.card.name, 'Alex Kumar');
    expect(services.card.card.allergies, {'penicillin'});
    expect(services.diary.pain.map((p) => p.level), [7, 6, 5, 4, 3]);
    services.card.save(const MedicalCard(name: 'Someone else'));
    await seedDemoData(services);
    expect(services.card.card.name, 'Someone else');
  });
}
