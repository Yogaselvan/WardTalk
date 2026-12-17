import 'package:flutter/material.dart';

/// A sentence in both languages.
class Phrase {
  const Phrase(this.en, this.lt);

  final String en;
  final String lt;
}

/// How the patient can answer a nurse's question.
enum AnswerKind {
  /// Yes or no.
  yesNo,

  /// A pain level from 1 to 10.
  painScale,

  /// Where it hurts.
  bodyArea,

  /// "OK, I understand" — for information and instructions.
  acknowledge,
}

/// Something the patient wants to tell the nurse.
class Need {
  const Need({
    required this.id,
    required this.label,
    required this.ltLabel,
    required this.icon,
    required this.tone,
    required this.options,
    this.replies = const [],
  });

  final String id;

  /// Short English label on the tile.
  final String label;

  /// The same label in Lithuanian, shown smaller.
  final String ltLabel;
  final IconData icon;
  final NeedTone tone;

  /// The sentences the patient can pick from (one = no picker).
  final List<Phrase> options;

  /// Nurse replies that fit this need, shown first.
  final List<NurseReply> replies;
}

/// Colour family of a need tile.
enum NeedTone { pain, body, comfort, care, urgent }

/// A ready-made reply the nurse taps.
class NurseReply {
  const NurseReply(this.phrase, {this.asks});

  final Phrase phrase;

  /// If the reply is a question, how the patient answers it.
  final AnswerKind? asks;
}

/// A question or instruction the nurse starts.
class NurseQuestion {
  const NurseQuestion(this.phrase, this.answer);

  final Phrase phrase;
  final AnswerKind answer;
}

class NurseTopic {
  const NurseTopic(this.ltTitle, this.enTitle, this.icon, this.questions);

  final String ltTitle;
  final String enTitle;
  final IconData icon;
  final List<NurseQuestion> questions;
}

/// Where it hurts. The Lithuanian form fits "Man skauda …" (accusative).
class BodyArea {
  const BodyArea(this.en, this.lt, this.icon);

  final String en;
  final String lt;
  final IconData icon;
}

/// All phrases in one place, so a native speaker can review them easily.
/// Lithuanian uses the polite form and gender-neutral wording where possible.
abstract final class Phrases {
  // --- Nurse replies -----------------------------------------------------

  static const comeNow = NurseReply(Phrase('I\'ll come right away.', 'Tuoj ateisiu.'));
  static const inFive = NurseReply(Phrase('In 5 minutes.', 'Po 5 minučių.'));
  static const pleaseWait = NurseReply(Phrase('Please wait a little.', 'Prašau truputį palaukti.'));
  static const okay = NurseReply(Phrase('Okay.', 'Gerai.'));
  static const illHelp = NurseReply(Phrase('I\'ll help you.', 'Padėsiu jums.'));
  static const callDoctor = NurseReply(Phrase('I\'ll call the doctor.', 'Pakviesiu gydytoją.'));
  static const notYet = NurseReply(Phrase('Not allowed yet.', 'Kol kas negalima.'));
  static const bringMedicine = NurseReply(Phrase('I\'ll bring medicine.', 'Atnešiu vaistų.'));
  static const bringWater = NurseReply(Phrase('I\'ll bring water.', 'Atnešiu vandens.'));
  static const bringBlanket = NurseReply(Phrase('I\'ll bring a blanket.', 'Atnešiu antklodę.'));
  static const bringBowl = NurseReply(Phrase('I\'ll bring a bowl.', 'Atnešiu indą.'));
  static const checkWound = NurseReply(Phrase('I\'ll check it now.', 'Tuoj patikrinsiu.'));
  static const foodSoon = NurseReply(Phrase('Food will come soon.', 'Maistas bus netrukus.'));
  static const doctorLater = NurseReply(Phrase('The doctor will come later.', 'Gydytojas ateis vėliau.'));
  static const whereHurts = NurseReply(Phrase('Where does it hurt?', 'Kur skauda?'), asks: AnswerKind.bodyArea);
  static const howBad = NurseReply(
    Phrase('How bad is the pain, from 1 to 10?', 'Kaip stipriai skauda, nuo 1 iki 10?'),
    asks: AnswerKind.painScale,
  );
  static const anythingElse = NurseReply(
    Phrase('Do you need anything else?', 'Ar dar ko nors reikia?'),
    asks: AnswerKind.yesNo,
  );
  static const notUnderstood = NurseReply(Phrase('I don\'t understand.', 'Nesuprantu.'));

  /// Replies offered for every message, after the ones that fit it.
  static const commonReplies = [comeNow, inFive, pleaseWait, okay, callDoctor, anythingElse, notUnderstood];

  // --- Patient needs -----------------------------------------------------

  static const needs = [
    Need(
      id: 'pain',
      label: 'Pain',
      ltLabel: 'Skausmas',
      icon: Icons.healing_rounded,
      tone: NeedTone.pain,
      options: [Phrase('I am in pain.', 'Man skauda.')],
      replies: [bringMedicine, whereHurts, howBad, callDoctor],
    ),
    Need(
      id: 'toilet',
      label: 'Toilet',
      ltLabel: 'Tualetas',
      icon: Icons.wc_rounded,
      tone: NeedTone.body,
      options: [
        Phrase('I need to go to the toilet.', 'Man reikia į tualetą.'),
        Phrase('Please help me get to the toilet.', 'Prašau padėti man nueiti į tualetą.'),
        Phrase('I need a bedpan.', 'Man reikia basono.'),
      ],
      replies: [illHelp, notYet],
    ),
    Need(
      id: 'water',
      label: 'Water',
      ltLabel: 'Vanduo',
      icon: Icons.water_drop_rounded,
      tone: NeedTone.comfort,
      options: [Phrase('I would like some water.', 'Norėčiau atsigerti vandens.')],
      replies: [bringWater, notYet],
    ),
    Need(
      id: 'sick',
      label: 'Feel unwell',
      ltLabel: 'Bloga savijauta',
      icon: Icons.sick_rounded,
      tone: NeedTone.body,
      options: [
        Phrase('I feel sick.', 'Mane pykina.'),
        Phrase('I am going to vomit.', 'Aš tuoj vemsiu.'),
        Phrase('I feel dizzy.', 'Man svaigsta galva.'),
        Phrase('It is hard to breathe.', 'Man sunku kvėpuoti.'),
      ],
      replies: [bringBowl, bringMedicine, callDoctor],
    ),
    Need(
      id: 'medicine',
      label: 'Medicine',
      ltLabel: 'Vaistai',
      icon: Icons.medication_rounded,
      tone: NeedTone.care,
      options: [
        Phrase('I need my medicine.', 'Man reikia mano vaistų.'),
        Phrase('Could I have a painkiller?', 'Ar galėčiau gauti vaistų nuo skausmo?'),
      ],
      replies: [bringMedicine, doctorLater, notYet],
    ),
    Need(
      id: 'wound',
      label: 'Bandage',
      ltLabel: 'Tvarstis',
      icon: Icons.personal_injury_rounded,
      tone: NeedTone.care,
      options: [
        Phrase('Please check my bandage.', 'Prašau patikrinti mano tvarstį.'),
        Phrase('My wound is bleeding.', 'Mano žaizda kraujuoja.'),
      ],
      replies: [checkWound, callDoctor],
    ),
    Need(
      id: 'temperature',
      label: 'Cold / hot',
      ltLabel: 'Šalta / karšta',
      icon: Icons.thermostat_rounded,
      tone: NeedTone.comfort,
      options: [
        Phrase('I am cold.', 'Man šalta.'),
        Phrase('Could I have another blanket?', 'Ar galėčiau gauti dar vieną antklodę?'),
        Phrase('I am hot.', 'Man karšta.'),
      ],
      replies: [bringBlanket, checkWound],
    ),
    Need(
      id: 'food',
      label: 'Food',
      ltLabel: 'Maistas',
      icon: Icons.restaurant_rounded,
      tone: NeedTone.comfort,
      options: [
        Phrase('I would like to eat.', 'Norėčiau valgyti.'),
        Phrase('Am I allowed to eat?', 'Ar man jau galima valgyti?'),
      ],
      replies: [foodSoon, notYet],
    ),
    Need(
      id: 'move',
      label: 'Help me move',
      ltLabel: 'Pagalba judėti',
      icon: Icons.accessible_rounded,
      tone: NeedTone.body,
      options: [
        Phrase('Please help me turn over in bed.', 'Prašau padėti man apsiversti lovoje.'),
        Phrase('Please help me sit up.', 'Prašau padėti man atsisėsti.'),
        Phrase('Please help me get up.', 'Prašau padėti man atsikelti.'),
      ],
      replies: [illHelp, notYet],
    ),
    Need(
      id: 'sleep',
      label: 'Can\'t sleep',
      ltLabel: 'Nemiga',
      icon: Icons.bedtime_rounded,
      tone: NeedTone.comfort,
      options: [Phrase('I can\'t sleep.', 'Negaliu užmigti.')],
      replies: [bringMedicine, doctorLater],
    ),
  ];

  static const urgent = Need(
    id: 'urgent',
    label: 'Call a doctor now',
    ltLabel: 'Skubiai gydytoją',
    icon: Icons.emergency_rounded,
    tone: NeedTone.urgent,
    options: [Phrase('Please call a doctor urgently!', 'Prašau skubiai pakviesti gydytoją!')],
    replies: [callDoctor, comeNow],
  );

  /// Quick words for any moment.
  static const basics = [
    Phrase('Yes', 'Taip'),
    Phrase('No', 'Ne'),
    Phrase('Thank you', 'Ačiū'),
    Phrase('I don\'t understand', 'Nesuprantu'),
    Phrase('Please wait', 'Prašau palaukti'),
    Phrase('I don\'t speak Lithuanian', 'Aš nekalbu lietuviškai'),
  ];

  // --- Answers -----------------------------------------------------------

  static const yes = Phrase('Yes', 'Taip');
  static const no = Phrase('No', 'Ne');
  static const understood = Phrase('OK, I understand.', 'Gerai, supratau.');

  static Phrase painLevel(int level) => Phrase('Pain: $level out of 10', 'Skausmas: $level iš 10');

  static Phrase hurtsIn(BodyArea area) => Phrase('My ${area.en.toLowerCase()} hurts.', 'Man skauda ${area.lt}.');

  static const bodyAreas = [
    BodyArea('Head', 'galvą', Icons.face_rounded),
    BodyArea('Throat', 'gerklę', Icons.record_voice_over_rounded),
    BodyArea('Chest', 'krūtinę', Icons.favorite_rounded),
    BodyArea('Stomach', 'pilvą', Icons.lunch_dining_rounded),
    BodyArea('Back', 'nugarą', Icons.airline_seat_flat_rounded),
    BodyArea('Arm', 'ranką', Icons.back_hand_rounded),
    BodyArea('Leg', 'koją', Icons.directions_walk_rounded),
    BodyArea('Surgery wound', 'operacijos vietą', Icons.personal_injury_rounded),
  ];

  // --- Nurse questions ---------------------------------------------------

  static const nurseTopics = [
    NurseTopic('Savijauta', 'How you feel', Icons.monitor_heart_rounded, [
      NurseQuestion(Phrase('Are you in pain?', 'Ar jums skauda?'), AnswerKind.yesNo),
      NurseQuestion(
        Phrase('How bad is the pain, from 1 to 10?', 'Kaip stipriai skauda, nuo 1 iki 10?'),
        AnswerKind.painScale,
      ),
      NurseQuestion(Phrase('Where does it hurt?', 'Kur skauda?'), AnswerKind.bodyArea),
      NurseQuestion(Phrase('Do you feel sick?', 'Ar jus pykina?'), AnswerKind.yesNo),
      NurseQuestion(Phrase('Did you sleep?', 'Ar miegojote?'), AnswerKind.yesNo),
    ]),
    NurseTopic('Valgis ir tualetas', 'Food and toilet', Icons.restaurant_rounded, [
      NurseQuestion(Phrase('Have you eaten?', 'Ar valgėte?'), AnswerKind.yesNo),
      NurseQuestion(Phrase('Have you had something to drink?', 'Ar gėrėte?'), AnswerKind.yesNo),
      NurseQuestion(Phrase('Have you been to the toilet?', 'Ar buvote tualete?'), AnswerKind.yesNo),
      NurseQuestion(
        Phrase('Do not eat or drink before the surgery.', 'Iki operacijos nevalgykite ir negerkite.'),
        AnswerKind.acknowledge,
      ),
    ]),
    NurseTopic('Procedūros', 'Procedures', Icons.vaccines_rounded, [
      NurseQuestion(Phrase('It is time for your medicine.', 'Laikas gerti vaistus.'), AnswerKind.acknowledge),
      NurseQuestion(
        Phrase('I will take your temperature now.', 'Dabar pamatuosiu temperatūrą.'),
        AnswerKind.acknowledge,
      ),
      NurseQuestion(
        Phrase('I will check your blood pressure now.', 'Dabar pamatuosiu kraujospūdį.'),
        AnswerKind.acknowledge,
      ),
      NurseQuestion(Phrase('I need to take a blood sample.', 'Reikia paimti kraujo tyrimui.'), AnswerKind.acknowledge),
      NurseQuestion(Phrase('I will change your bandage.', 'Pakeisiu tvarstį.'), AnswerKind.acknowledge),
      NurseQuestion(Phrase('Are you allergic to any medicine?', 'Ar turite alergijų vaistams?'), AnswerKind.yesNo),
    ]),
    NurseTopic('Nurodymai', 'Instructions', Icons.info_rounded, [
      NurseQuestion(Phrase('Can you stand up?', 'Ar galite atsistoti?'), AnswerKind.yesNo),
      NurseQuestion(
        Phrase('Do not get out of bed without help.', 'Nelipkite iš lovos be pagalbos.'),
        AnswerKind.acknowledge,
      ),
      NurseQuestion(
        Phrase('Press the call button if you need help.', 'Jei reikės pagalbos, spauskite iškvietimo mygtuką.'),
        AnswerKind.acknowledge,
      ),
      NurseQuestion(
        Phrase('The doctor will come to see you.', 'Gydytojas ateis jūsų apžiūrėti.'),
        AnswerKind.acknowledge,
      ),
    ]),
  ];

  /// Every English text above, so a new patient language can be
  /// translated up front instead of while the patient is waiting.
  static List<String> get allEnglish => [
    for (final need in [...needs, urgent]) ...[
      need.label,
      for (final o in need.options) o.en,
      for (final r in need.replies) r.phrase.en,
    ],
    for (final r in commonReplies) r.phrase.en,
    for (final b in basics) b.en,
    understood.en,
    for (final a in bodyAreas) a.en,
    for (final t in nurseTopics) ...[t.enTitle, for (final q in t.questions) q.phrase.en],
  ];
}
