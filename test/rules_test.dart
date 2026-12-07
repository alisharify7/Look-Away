import 'package:eye_helper/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('takeDue fires only enabled, due rules and reschedules them', () {
    final t0 = DateTime(2026, 1, 1, 9);
    final rules = defaultRules();
    for (final r in rules) {
      r.restart(t0);
    }
    rules[2].enabled = false;

    expect(takeDue(rules, t0.add(const Duration(minutes: 19))), isEmpty);

    final at20 = t0.add(const Duration(minutes: 20));
    expect(takeDue(rules, at20).map((r) => r.id), [1]);
    expect(rules[0].nextDue, at20.add(const Duration(minutes: 20)));

    // disabled 45-min rule never fires
    expect(takeDue(rules, t0.add(const Duration(hours: 2))).map((r) => r.id), [1, 2]);
  });

  test('json round trip keeps fields and clamps bad minutes', () {
    final r = Rule.fromJson(Rule(id: 7, title: 't', message: 'm', minutes: 5, emoji: '💧', enabled: false).toJson());
    expect([r.id, r.title, r.message, r.minutes, r.emoji, r.enabled], [7, 't', 'm', 5, '💧', false]);
    expect(Rule.fromJson({'id': 1, 'title': 'x', 'message': 'y', 'minutes': 0}).minutes, 1);
  });
}
