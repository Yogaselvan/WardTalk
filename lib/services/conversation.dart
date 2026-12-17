import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/phrases.dart';

enum Speaker { patient, nurse }

/// One line of the bedside conversation, in both languages.
class Message {
  const Message(this.speaker, this.phrase, this.time, {this.machine = false, bool talk = false}) : talk = talk || machine;

  final Speaker speaker;

  /// For ready-made phrases, `en` is the English source text. For machine
  /// translations ([machine]), `en` is in the patient's own language.
  final Phrase phrase;
  final DateTime time;
  final bool machine;

  /// Said freely in the Talk tab (spoken or typed). When not [machine], it
  /// matched a checked phrase, so no machine translation was used.
  final bool talk;

  bool get checked => talk && !machine;

  Map<String, Object> toJson() => {
    's': speaker.name,
    'en': phrase.en,
    'lt': phrase.lt,
    't': time.millisecondsSinceEpoch,
    if (machine) 'm': true,
    if (talk) 'k': true,
  };

  factory Message.fromJson(Map<String, dynamic> json) => Message(
    Speaker.values.byName(json['s'] as String),
    Phrase(json['en'] as String, json['lt'] as String),
    DateTime.fromMillisecondsSinceEpoch(json['t'] as int),
    machine: json['m'] as bool? ?? false,
    talk: json['k'] as bool? ?? false,
  );
}

/// The conversation history, kept on the phone only.
class Conversation extends ChangeNotifier {
  Conversation({this.persist = true});

  static const _key = 'conversation_v1';
  static const _limit = 200;

  final bool persist;
  final messages = <Message>[];

  Future<void> load() async {
    if (!persist) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      messages
        ..clear()
        ..addAll([for (final m in jsonDecode(raw) as List) Message.fromJson(m as Map<String, dynamic>)]);
      notifyListeners();
    } catch (_) {}
  }

  void add(Speaker speaker, Phrase phrase, {bool machine = false, bool talk = false}) {
    messages.add(Message(speaker, phrase, DateTime.now(), machine: machine, talk: talk));
    if (messages.length > _limit) messages.removeAt(0);
    notifyListeners();
    _save();
  }

  void clear() {
    messages.clear();
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    if (!persist) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode([for (final m in messages) m.toJson()]));
  }
}
