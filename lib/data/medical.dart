import 'phrases.dart';

/// A medical term the patient can tick, with its Lithuanian name.
class Term {
  const Term(this.id, this.en, this.lt);

  final String id;
  final String en;
  final String lt;
}

/// Hand-written Lithuanian for the medical card and diary. Like
/// phrases.dart, this should be checked by a native speaker.
abstract final class MedicalTerms {
  static const allergies = [
    Term('penicillin', 'Penicillin', 'Penicilinas'),
    Term('aspirin', 'Aspirin', 'Aspirinas'),
    Term('nsaid', 'Ibuprofen (NSAIDs)', 'Ibuprofenas (NVNU)'),
    Term('opioids', 'Morphine / opioids', 'Morfinas / opioidai'),
    Term('contrast', 'Iodine / contrast dye', 'Jodas / kontrastinė medžiaga'),
    Term('latex', 'Latex', 'Lateksas'),
    Term('plaster', 'Plasters / tape', 'Pleistrai'),
    Term('nuts', 'Nuts', 'Riešutai'),
  ];

  static const conditions = [
    Term('diabetes', 'Diabetes', 'Cukrinis diabetas'),
    Term('asthma', 'Asthma', 'Astma'),
    Term('hypertension', 'High blood pressure', 'Padidėjęs kraujospūdis'),
    Term('heart', 'Heart disease', 'Širdies liga'),
    Term('bloodThinners', 'Take blood thinners', 'Vartoju kraują skystinančius vaistus'),
    Term('epilepsy', 'Epilepsy', 'Epilepsija'),
    Term('kidney', 'Kidney disease', 'Inkstų liga'),
    Term('pregnant', 'Pregnant', 'Nėštumas'),
  ];

  /// Blood groups: id (as written in English), Lithuanian notation.
  static const bloodTypes = [
    Term('O+', 'O+', 'O (I) Rh+'),
    Term('O−', 'O−', 'O (I) Rh−'),
    Term('A+', 'A+', 'A (II) Rh+'),
    Term('A−', 'A−', 'A (II) Rh−'),
    Term('B+', 'B+', 'B (III) Rh+'),
    Term('B−', 'B−', 'B (III) Rh−'),
    Term('AB+', 'AB+', 'AB (IV) Rh+'),
    Term('AB−', 'AB−', 'AB (IV) Rh−'),
  ];

  static Term? find(List<Term> terms, String? id) => terms.where((t) => t.id == id).firstOrNull;
}

/// Labels on the card shown to staff.
abstract final class CardLabels {
  static const title = Phrase('Medical card', 'Paciento kortelė');
  static const noLithuanian = Phrase('I don\'t speak Lithuanian.', 'Nekalbu lietuviškai.');
  static Phrase speaks(String englishName, String lithuanianName) =>
      Phrase('I speak $englishName.', 'Kalbu $lithuanianName kalba.');
  static const name = Phrase('Name', 'Vardas, pavardė');
  static const blood = Phrase('Blood type', 'Kraujo grupė');
  static const allergies = Phrase('Allergies', 'Alergijos');
  static const noAllergies = Phrase('No known allergies', 'Žinomų alergijų nėra');
  static const notGiven = Phrase('Not given', 'Nenurodyta');
  static const conditions = Phrase('Health conditions', 'Ligos ir būklės');
  static const medicines = Phrase('Medicines I take', 'Vartojami vaistai');
  static const surgery = Phrase('Surgery', 'Operacija');
  static const contact = Phrase('Emergency contact', 'Kontaktinis asmuo');
  static const machine = Phrase('machine translation', 'automatinis vertimas');
}

/// The diary summary a patient can show on the doctor's round.
abstract final class DiaryLabels {
  static const title = Phrase('Pain in the last 24 hours', 'Skausmas per paskutines 24 val.');
  static Phrase average(int level) => Phrase('Average: $level out of 10', 'Vidutinis: $level iš 10');
  static Phrase worst(int level) => Phrase('Worst: $level out of 10', 'Stipriausias: $level iš 10');
  static Phrase latest(int level, String time) =>
      Phrase('Latest: $level out of 10 at $time', 'Paskutinis: $level iš 10, $time');
  static const medicines = Phrase('Medicine taken', 'Išgerti vaistai');
  static const noEntries = Phrase('No pain recorded', 'Skausmas neužrašytas');
}

/// Night mode: the flashing call screen.
abstract final class NightPhrases {
  static const pleaseCome = Phrase('Please come.', 'Prašau, ateikite.');
  static const nurseHere = Phrase('The nurse is here', 'Slaugytoja atėjo');
}
