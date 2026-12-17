# WardTalk

**Bedside communication between hospitalised patients and Lithuanian-speaking nurses.**

WardTalk is a cross-platform mobile app (Android and iOS, built with Flutter) that lets a patient who does not speak Lithuanian communicate with ward nurses. The patient starts the conversation with large picture cards; the phone shows and speaks the request in Lithuanian; the nurse answers with one tap; the patient reads the answer in their own language. Free speech and typing are translated on the device, checked against hand-written phrases first, and shown with an automatic back-translation so the patient can verify the meaning.

Course project for *Technologies for Mobile Devices*, Kaunas University of Technology.

---

## Downloads

Ready-built apps are attached to the latest [GitHub release](../../releases/latest):

| File | Platform | Notes |
|---|---|---|
| `WardTalk.apk` | Android 7.0+ (arm64) | Install directly (allow "install unknown apps"). |
| `WardTalk.ipa` | iOS 15.5+ | Unsigned. Install with a sideloading tool such as Sideloadly using your Apple ID. |

---

## Features

- **"I need" cards:** pain, toilet, water, feeling unwell, medicine, bandage, temperature, food, moving, sleep, plus an always-visible urgent button. Each request is shown in large Lithuanian text and read aloud.
- **One-tap nurse replies:** ready-made Lithuanian replies; the patient sees them in their own language.
- **Pain screen:** body area plus a 1–10 scale, in two taps.
- **Nurse tab:** nurse-initiated questions (yes/no, pain scale, body area) that the patient answers with a tap.
- **Talk (free speech or typing):**
  - tap-to-talk with a "Done" button (no hold-to-talk, no cut-off at pauses);
  - the recognised words are shown for correction before translating;
  - the language is fixed by the button (no auto-detection);
  - **checked phrases:** input matching a hand-written phrase uses the verified Lithuanian instead of machine translation;
  - **back-translation:** machine translations are translated back so the patient can check them;
  - clear messages when voice input is unavailable (permission, network, language).
- **Medical card** (allergies, conditions, medicines, surgery, emergency contact) shown to staff in Lithuanian.
- **Document scanning:** reads Lithuanian letters and prescriptions on the device and translates them.
- **Recovery diary:** pain chart, medicine log and daily reminders.
- **Night mode** with a flashing "Please come" signal.
- **Six patient languages:** English, Ukrainian, Russian, Hindi, Tamil, Arabic (right-to-left).
- Portrait and landscape layouts; offline after a one-time model download; no account, no server.

## Technology

| Concern | Implementation |
|---|---|
| Framework | Flutter (Dart), single codebase for Android and iOS |
| Translation | Google ML Kit on-device translation (`google_mlkit_translation`), ~30 MB per language, offline after download |
| Speech to text | The platform recogniser via `speech_to_text` (Google on Android, Apple Speech on iOS) |
| Text to speech | The platform voice via `flutter_tts` |
| Document text | Google ML Kit text recognition (`google_mlkit_text_recognition`) |
| Storage | `shared_preferences` (on the device only) |
| Reminders | `flutter_local_notifications` |

---

## Build from source

### Requirements

- Flutter SDK, stable channel, with Dart **3.13.5 or newer** (`flutter --version`).
- **Android:** Android SDK (platform 36, build-tools 36) and JDK 17 or newer.
- **iOS:** macOS with Xcode (developed with Xcode 27.1) and CocoaPods.

### Get the code

```bash
git clone https://github.com/Yogaselvan/WardTalk.git
cd WardTalk
flutter pub get
```

### Run the tests

```bash
flutter analyze
flutter test
```

The test suite (28 tests) covers the main flows, the Talk safeguards, every screen in landscape, and the demo data.

### Run on a connected device

```bash
flutter devices
flutter run --release
```

### Build the Android APK

```bash
flutter build apk --release --target-platform android-arm64 --split-per-abi
# Output: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Install with `adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`, or copy the file to the phone.

### Build the iOS IPA (unsigned)

```bash
flutter build ios --release --no-codesign
mkdir -p Payload && cp -R build/ios/iphoneos/Runner.app Payload/
zip -qry WardTalk.ipa Payload && rm -rf Payload
```

Sign and install `WardTalk.ipa` with a sideloading tool (for example Sideloadly with a free Apple ID; the app must be re-signed every 7 days), or open `ios/Runner.xcworkspace` in Xcode, select your team under *Signing & Capabilities*, and run on a connected iPhone.

### Demo data (optional)

Builds made with `--dart-define=DEMO_DATA=true` fill in an example patient (medical card and a day of pain diary) on first launch. Normal builds start empty.

```bash
flutter build apk --release --dart-define=DEMO_DATA=true
```

### First run

The first time Talk is used, the app asks to download the offline translation models (Lithuanian and the patient's language). After that, translation works without internet.

---

## Project structure

```
lib/
  main.dart                 app start-up, services, orientation
  theme.dart                colours, typography, shapes
  data/                     hand-written phrases (English–Lithuanian), medical terms, UI text
  screens/                  I need, Talk, Nurse, Diary, Me, show/reply, pain, night mode, medical card, scanner
  services/                 translation, speech input/output, checked-phrase matching, storage, reminders, demo data
  widgets/                  shared UI components
test/widget_test.dart       widget and unit tests
assets/fonts/               Nunito (SIL Open Font License)
```

## Limitations

- The Lithuanian phrases are hand-written and still need review by a native speaker.
- Speech recognition uses the phone's own engine; offline recognition depends on the language packs installed on the device.
- On-device translation models are smaller than online services; WardTalk therefore prefers checked phrases and shows a back-translation for machine-translated text.
- The app has not yet been evaluated with patients and nurses in a hospital.
