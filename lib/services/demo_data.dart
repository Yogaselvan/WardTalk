import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'records.dart';

/// True only in builds made with `--dart-define=DEMO_DATA=true`, used for
/// presentations. Normal builds always start empty.
const demoDataBuild = bool.fromEnvironment('DEMO_DATA');

/// Fills in an example patient (medical card and a day of pain diary) the
/// first time a demo build starts. Never overwrites anything already there.
Future<void> seedDemoData(AppServices services) async {
  final prefs = await SharedPreferences.getInstance();
  const key = 'demo_data_seeded';
  if (prefs.getBool(key) ?? false) return;

  if (services.card.card.isEmpty) {
    services.card.save(
      const MedicalCard(
        name: 'Alex Kumar',
        bloodType: 'A+',
        allergies: {'penicillin'},
        conditions: {'asthma'},
        medicines: FreeText(
          'Paracetamol 500 mg, Salbutamol inhaler',
          'Paracetamolis 500 mg, salbutamolio inhaliatorius',
        ),
        surgery: FreeText('Appendix removed on 24 November', 'Pašalintas apendiksas lapkričio 24 d.'),
        contactName: 'Priya Kumar - wife',
        contactPhone: '+37060000000',
      ),
    );
  }

  final diary = services.diary;
  if (diary.pain.isEmpty && diary.doses.isEmpty) {
    final now = DateTime.now();
    DateTime ago(int hours) => now.subtract(Duration(hours: hours));
    // Recovering after surgery: pain goes down, with medicine in between.
    diary.logPain(7, area: 'Stomach', at: ago(22));
    diary.logPain(6, at: ago(18));
    diary.logDose('Paracetamol 500 mg', at: ago(17));
    diary.logPain(5, at: ago(12));
    diary.logPain(4, at: ago(6));
    diary.logDose('Paracetamol 500 mg', at: ago(5));
    diary.logPain(3, at: ago(1));
  }

  await prefs.setBool(key, true);
}
