import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'screens/intro_screen.dart';
import 'services/app_scope.dart';
import 'services/conversation.dart';
import 'services/demo_data.dart';
import 'services/fakes.dart';
import 'services/localizer.dart';
import 'services/records.dart';
import 'services/reminders.dart';
import 'services/scanner.dart';
import 'services/speech.dart';
import 'services/speech_input.dart';
import 'services/translator.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Turns with the phone; every screen also has a landscape layout.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final prefs = await SharedPreferences.getInstance();
  // ML Kit, the camera and notifications exist only on the phone; the web
  // build (used for quick design previews) gets stand-ins.
  final services = AppServices(
    speech: Speech(),
    conversation: Conversation(),
    localizer: Localizer(kIsWeb ? FakeTranslator() : MlKitTranslator()),
    speechInput: kIsWeb ? FakeSpeechInput(words: 'Can my wife visit me this evening?') : PhoneSpeechInput(),
    scanner: kIsWeb ? FakeScanner() : MlKitScanner(),
    card: CardStore(),
    diary: Diary(kIsWeb ? FakeReminderScheduler() : LocalReminderScheduler()),
    documents: DocumentStore(),
  );
  await services.load();
  if (demoDataBuild) await seedDemoData(services);
  services.speech.init();
  runApp(WardTalkApp(services: services, showIntro: !(prefs.getBool(WardTalkApp.introSeenKey) ?? false)));
}

class WardTalkApp extends StatefulWidget {
  const WardTalkApp({super.key, required this.services, this.showIntro = false});

  static const introSeenKey = 'intro_seen';

  final AppServices services;
  final bool showIntro;

  @override
  State<WardTalkApp> createState() => _WardTalkAppState();
}

class _WardTalkAppState extends State<WardTalkApp> {
  late bool _intro = widget.showIntro;

  Future<void> _finishIntro() async {
    setState(() => _intro = false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(WardTalkApp.introSeenKey, true);
  }

  @override
  Widget build(BuildContext context) => AppScope(
    services: widget.services,
    child: MaterialApp(
      title: 'WardTalk',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Arabic reads right to left.
      builder: (context, child) => Directionality(
        textDirection: AppScope.of(context).localizer.language.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: _intro ? IntroScreen(onDone: _finishIntro) : const HomeScreen(),
    ),
  );
}
