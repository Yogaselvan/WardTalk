import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminders.dart';

/// A ChangeNotifier saved on the phone as JSON (nothing leaves the phone).
abstract class JsonStore extends ChangeNotifier {
  JsonStore(this.key);

  final String key;

  Map<String, dynamic> toJson();
  void fromJson(Map<String, dynamic> json);

  Future<void> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null) return;
    try {
      fromJson(jsonDecode(raw) as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {}
  }

  @protected
  void changed() {
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString(key, jsonEncode(toJson())));
  }
}

/// Text the patient typed, with its machine translation into Lithuanian.
class FreeText {
  const FreeText(this.original, this.lt);

  static const empty = FreeText('', '');

  final String original;
  final String lt;

  bool get isEmpty => original.trim().isEmpty;

  Map<String, String> toJson() => {'o': original, 'lt': lt};

  static FreeText fromJson(Object? json) {
    if (json is! Map) return empty;
    return FreeText(json['o'] as String? ?? '', json['lt'] as String? ?? '');
  }
}

/// What staff should know about the patient, shown to them in Lithuanian.
@immutable
class MedicalCard {
  const MedicalCard({
    this.name = '',
    this.bloodType,
    this.allergies = const {},
    this.noKnownAllergies = false,
    this.otherAllergies = FreeText.empty,
    this.conditions = const {},
    this.otherConditions = FreeText.empty,
    this.medicines = FreeText.empty,
    this.surgery = FreeText.empty,
    this.contactName = '',
    this.contactPhone = '',
  });

  final String name;
  final String? bloodType;

  /// Ids from `MedicalTerms.allergies`.
  final Set<String> allergies;
  final bool noKnownAllergies;
  final FreeText otherAllergies;

  /// Ids from `MedicalTerms.conditions`.
  final Set<String> conditions;
  final FreeText otherConditions;
  final FreeText medicines;
  final FreeText surgery;
  final String contactName;
  final String contactPhone;

  bool get isEmpty =>
      name.isEmpty &&
      bloodType == null &&
      allergies.isEmpty &&
      !noKnownAllergies &&
      otherAllergies.isEmpty &&
      conditions.isEmpty &&
      otherConditions.isEmpty &&
      medicines.isEmpty &&
      surgery.isEmpty &&
      contactName.isEmpty &&
      contactPhone.isEmpty;

  bool get hasAllergies => allergies.isNotEmpty || !otherAllergies.isEmpty;

  Map<String, Object?> toJson() => {
    'name': name,
    'blood': bloodType,
    'allergies': allergies.toList(),
    'nka': noKnownAllergies,
    'otherAllergies': otherAllergies.toJson(),
    'conditions': conditions.toList(),
    'otherConditions': otherConditions.toJson(),
    'medicines': medicines.toJson(),
    'surgery': surgery.toJson(),
    'contactName': contactName,
    'contactPhone': contactPhone,
  };

  factory MedicalCard.fromJson(Map<String, dynamic> j) => MedicalCard(
    name: j['name'] as String? ?? '',
    bloodType: j['blood'] as String?,
    allergies: {...?(j['allergies'] as List?)?.cast<String>()},
    noKnownAllergies: j['nka'] as bool? ?? false,
    otherAllergies: FreeText.fromJson(j['otherAllergies']),
    conditions: {...?(j['conditions'] as List?)?.cast<String>()},
    otherConditions: FreeText.fromJson(j['otherConditions']),
    medicines: FreeText.fromJson(j['medicines']),
    surgery: FreeText.fromJson(j['surgery']),
    contactName: j['contactName'] as String? ?? '',
    contactPhone: j['contactPhone'] as String? ?? '',
  );
}

class CardStore extends JsonStore {
  CardStore() : super('medical_card_v1');

  MedicalCard card = const MedicalCard();

  void save(MedicalCard next) {
    card = next;
    changed();
  }

  @override
  Map<String, dynamic> toJson() => card.toJson();

  @override
  void fromJson(Map<String, dynamic> json) => card = MedicalCard.fromJson(json);
}

class PainEntry {
  const PainEntry(this.time, this.level, {this.area});

  final DateTime time;
  final int level;

  /// English name of a `Phrases.bodyAreas` entry.
  final String? area;

  Map<String, Object?> toJson() => {'t': time.millisecondsSinceEpoch, 'l': level, 'a': area};

  factory PainEntry.fromJson(Map<String, dynamic> j) =>
      PainEntry(DateTime.fromMillisecondsSinceEpoch(j['t'] as int), j['l'] as int, area: j['a'] as String?);
}

class DoseEntry {
  const DoseEntry(this.time, this.medicine);

  final DateTime time;
  final String medicine;

  Map<String, Object> toJson() => {'t': time.millisecondsSinceEpoch, 'm': medicine};

  factory DoseEntry.fromJson(Map<String, dynamic> j) =>
      DoseEntry(DateTime.fromMillisecondsSinceEpoch(j['t'] as int), j['m'] as String);
}

class Reminder {
  const Reminder(this.id, this.medicine, this.hour, this.minute, {this.on = true});

  final int id;
  final String medicine;
  final int hour;
  final int minute;
  final bool on;

  Reminder copyWith({bool? on}) => Reminder(id, medicine, hour, minute, on: on ?? this.on);

  Map<String, Object> toJson() => {'id': id, 'm': medicine, 'h': hour, 'min': minute, 'on': on};

  factory Reminder.fromJson(Map<String, dynamic> j) =>
      Reminder(j['id'] as int, j['m'] as String, j['h'] as int, j['min'] as int, on: j['on'] as bool? ?? true);
}

/// Recovery diary: pain over time, medicine taken, and daily reminders.
class Diary extends JsonStore {
  Diary(this.scheduler) : super('diary_v1');

  final ReminderScheduler scheduler;

  final pain = <PainEntry>[];
  final doses = <DoseEntry>[];
  final reminders = <Reminder>[];

  static const _keepDays = 60;

  void logPain(int level, {String? area, DateTime? at}) {
    pain.add(PainEntry(at ?? DateTime.now(), level, area: area));
    _trim();
    changed();
  }

  void logDose(String medicine, {DateTime? at}) {
    doses.add(DoseEntry(at ?? DateTime.now(), medicine));
    _trim();
    changed();
  }

  void removePain(PainEntry entry) {
    pain.remove(entry);
    changed();
  }

  void removeDose(DoseEntry entry) {
    doses.remove(entry);
    changed();
  }

  void _trim() {
    final cutoff = DateTime.now().subtract(const Duration(days: _keepDays));
    pain.removeWhere((e) => e.time.isBefore(cutoff));
    doses.removeWhere((e) => e.time.isBefore(cutoff));
  }

  /// Pain entries from the last [hours] hours, oldest first.
  List<PainEntry> painSince(Duration window) {
    final from = DateTime.now().subtract(window);
    return pain.where((e) => e.time.isAfter(from)).toList()..sort((a, b) => a.time.compareTo(b.time));
  }

  /// Medicines the patient takes, most recent first — for quick logging.
  List<String> get knownMedicines {
    final names = <String>[];
    for (final name in [...reminders.map((r) => r.medicine), ...doses.reversed.map((d) => d.medicine)]) {
      if (!names.contains(name)) names.add(name);
    }
    return names;
  }

  Future<void> addReminder(String medicine, int hour, int minute, {required String title}) async {
    final id = reminders.fold(100, (max, r) => r.id >= max ? r.id + 1 : max);
    final reminder = Reminder(id, medicine, hour, minute);
    reminders
      ..add(reminder)
      ..sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
    changed();
    await scheduler.scheduleDaily(id: id, hour: hour, minute: minute, title: title, body: medicine);
  }

  Future<void> setReminderOn(Reminder reminder, bool on, {required String title}) async {
    final i = reminders.indexWhere((r) => r.id == reminder.id);
    if (i < 0) return;
    reminders[i] = reminder.copyWith(on: on);
    changed();
    if (on) {
      await scheduler.scheduleDaily(
        id: reminder.id,
        hour: reminder.hour,
        minute: reminder.minute,
        title: title,
        body: reminder.medicine,
      );
    } else {
      await scheduler.cancel(reminder.id);
    }
  }

  Future<void> removeReminder(Reminder reminder) async {
    reminders.removeWhere((r) => r.id == reminder.id);
    changed();
    await scheduler.cancel(reminder.id);
  }

  @override
  Map<String, dynamic> toJson() => {
    'pain': [for (final e in pain) e.toJson()],
    'doses': [for (final e in doses) e.toJson()],
    'reminders': [for (final r in reminders) r.toJson()],
  };

  @override
  void fromJson(Map<String, dynamic> json) {
    pain
      ..clear()
      ..addAll([for (final e in json['pain'] as List? ?? const []) PainEntry.fromJson(e as Map<String, dynamic>)]);
    doses
      ..clear()
      ..addAll([for (final e in json['doses'] as List? ?? const []) DoseEntry.fromJson(e as Map<String, dynamic>)]);
    reminders
      ..clear()
      ..addAll([for (final r in json['reminders'] as List? ?? const []) Reminder.fromJson(r as Map<String, dynamic>)]);
  }
}

/// A scanned paper document: the Lithuanian text and its translation.
class ScannedDocument {
  const ScannedDocument(this.time, this.original, this.translated, this.languageCode);

  final DateTime time;
  final String original;
  final String translated;
  final String languageCode;

  /// The first line, as a title.
  String get title {
    final line = original.split('\n').map((l) => l.trim()).firstWhere((l) => l.isNotEmpty, orElse: () => '');
    return line.length > 60 ? '${line.substring(0, 60)}…' : line;
  }

  Map<String, Object> toJson() => {
    't': time.millisecondsSinceEpoch,
    'o': original,
    'tr': translated,
    'lang': languageCode,
  };

  factory ScannedDocument.fromJson(Map<String, dynamic> j) => ScannedDocument(
    DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
    j['o'] as String,
    j['tr'] as String,
    j['lang'] as String? ?? 'en',
  );
}

class DocumentStore extends JsonStore {
  DocumentStore() : super('documents_v1');

  final documents = <ScannedDocument>[];

  void add(ScannedDocument document) {
    documents.insert(0, document);
    changed();
  }

  void remove(ScannedDocument document) {
    documents.remove(document);
    changed();
  }

  @override
  Map<String, dynamic> toJson() => {
    'docs': [for (final d in documents) d.toJson()],
  };

  @override
  void fromJson(Map<String, dynamic> json) => documents
    ..clear()
    ..addAll([for (final d in json['docs'] as List? ?? const []) ScannedDocument.fromJson(d as Map<String, dynamic>)]);
}
