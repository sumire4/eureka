import 'package:eureka/services/race_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// Yerel saatle seans (planlama yerel saate göre yapılır).
RaceSession session(int key, String name, DateTime start, {int hours = 1}) =>
    RaceSession(key, name, 'Test GP', start.toUtc(),
        start.add(Duration(hours: hours)).toUtc());

void main() {
  final now = DateTime(2027, 3, 1, 12);
  List<PlannedNotification> plan(List<RaceSession> s,
          {bool reminders = true, bool results = true}) =>
      planNotifications(s, now: now, reminders: reminders, results: results);

  test('normal hafta sonu: iki hatırlatma, bir sonuç', () {
    final p = plan([
      session(1, 'Practice 1', DateTime(2027, 3, 12, 14)),
      session(2, 'Qualifying', DateTime(2027, 3, 13, 18)),
      session(3, 'Race', DateTime(2027, 3, 14, 18), hours: 2),
    ]);
    expect(p.map((n) => n.when), [
      DateTime(2027, 3, 13, 17, 30),
      DateTime(2027, 3, 14, 17, 30),
      DateTime(2027, 3, 14, 21),
    ]);
    expect(p[1].body, 'Yarış birazdan başlıyor: 18:00');
    expect(p.map((n) => n.tab), [2, 2, 1]);
    expect(p.map((n) => n.id).toSet().length, 3);
  });

  test('gece ve sabaha karşı telefon çalmaz', () {
    final p = plan([
      session(1, 'Race', DateTime(2027, 3, 14, 7), hours: 2), // sabah erken
      session(2, 'Race', DateTime(2027, 11, 21, 23, 30), hours: 2),
      session(3, 'Qualifying', DateTime(2027, 11, 20, 2)),
    ]);
    for (final n in p) {
      expect(n.when.hour, inInclusiveRange(8, 22), reason: '${n.when}');
    }
    expect(p.first.when, DateTime(2027, 3, 13, 21));
    expect(p.first.body, startsWith('Yarın 07:00'));
    expect(p.firstWhere((n) => n.id == 6).body, startsWith('Bu gece 02:00'));
    expect(p.firstWhere((n) => n.id == 4).when, DateTime(2027, 11, 21, 21));
    expect(p.firstWhere((n) => n.id == 5).when, DateTime(2027, 11, 22, 9));
  });

  test('anahtarlar ayrı çalışır, geçmiş ve fazlası kurulmaz', () {
    final race = [session(1, 'Race', DateTime(2027, 3, 14, 18), hours: 2)];
    expect(plan(race, results: false).single.id, 2);
    expect(plan(race, reminders: false).single.id, 3);
    expect(plan(race, reminders: false, results: false), isEmpty);
    expect(plan([session(1, 'Race', DateTime(2027, 2, 1, 18))]), isEmpty);
    final season = [
      for (var i = 0; i < 40; i++)
        session(i + 1, 'Race', DateTime(2027, 3, 14 + i * 7, 18), hours: 2),
    ];
    expect(plan(season).length, lessThanOrEqualTo(40));
  });

  test('takvim kaydı geri okunur; bozuk kayıt atlanır', () {
    final s = session(5, 'Sprint', DateTime(2027, 3, 13, 12));
    expect(RaceSession.tryParse(s.toJson())!.start, s.start);
    expect(RaceSession.tryParse({'key': 'x'}), isNull);
    expect(RaceSession.tryParse(null), isNull);
  });
}
