import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// A repeating reminder, e.g. "Drink water every 30 minutes".
class Rule {
  Rule({
    required this.id,
    required this.title,
    required this.message,
    required this.minutes,
    this.emoji = '⏰',
    this.enabled = true,
  });

  final int id; // also the notification id, so it must fit in 32 bits
  String title;
  String message;
  String emoji;
  int minutes;
  bool enabled;

  /// When this rule fires next. Not persisted: timers restart on launch.
  DateTime nextDue = DateTime.now();

  Duration get interval => Duration(minutes: minutes);

  void restart(DateTime now) => nextDue = now.add(interval);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'emoji': emoji,
        'minutes': minutes,
        'enabled': enabled,
      };

  factory Rule.fromJson(Map<String, dynamic> j) => Rule(
        id: j['id'] as int,
        title: j['title'] as String,
        message: j['message'] as String,
        emoji: j['emoji'] as String? ?? '⏰',
        minutes: (j['minutes'] as int).clamp(1, 1440),
        enabled: j['enabled'] as bool? ?? true,
      );
}

List<Rule> defaultRules() => [
      Rule(
        id: 1,
        emoji: '👀',
        title: '20-20-20 eye break',
        message: 'Look at something 20 feet (6 m) away for 20 seconds.',
        minutes: 20,
      ),
      Rule(
        id: 2,
        emoji: '💧',
        title: 'Drink water',
        message: 'Have a glass of water.',
        minutes: 30,
      ),
      Rule(
        id: 3,
        emoji: '🧘',
        title: 'Stretch',
        message: 'Stand up, roll your shoulders, stretch your neck and back.',
        minutes: 45,
      ),
    ];

int newRuleId() => DateTime.now().millisecondsSinceEpoch & 0x7fffffff;

/// Returns the enabled rules that are due at [now] and schedules their next run.
List<Rule> takeDue(List<Rule> rules, DateTime now) {
  final due = rules.where((r) => r.enabled && !now.isBefore(r.nextDue)).toList();
  for (final r in due) {
    r.restart(now);
  }
  return due;
}

Future<File> _file() async =>
    File('${(await getApplicationSupportDirectory()).path}/rules.json');

Future<List<Rule>> loadRules() async {
  try {
    final f = await _file();
    if (!await f.exists()) return defaultRules();
    final list = jsonDecode(await f.readAsString()) as List;
    return list.map((e) => Rule.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return defaultRules(); // corrupt or unreadable file: start fresh rather than crash
  }
}

Future<void> saveRules(List<Rule> rules) async {
  final f = await _file();
  await f.parent.create(recursive: true);
  await f.writeAsString(jsonEncode(rules.map((r) => r.toJson()).toList()));
}
