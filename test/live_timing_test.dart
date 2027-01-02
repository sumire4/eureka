import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:eureka/services/dashboard_service.dart';
import 'package:eureka/services/live_timing.dart';
import 'package:eureka/services/update_service.dart';
import 'package:eureka/widgets/live_badge.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

/// Akışın gerçek yanıtının biçimi (Abu Dabi 2026), süren seansa uyarlanmış.
Map<String, dynamic> snapshot(DateTime startUtc,
        {String status = 'Started', String type = 'Race'}) =>
    {
      'SessionInfo': {
        'Meeting': {'Name': 'Abu Dhabi Grand Prix'},
        'Type': type,
        'Name': type,
        'StartDate': startUtc
            .add(const Duration(hours: 4))
            .toIso8601String()
            .substring(0, 19),
        'GmtOffset': '04:00:00',
      },
      'SessionStatus': {'Status': status, '_kf': true},
      'TrackStatus': {'Status': '1', 'Message': 'AllClear', '_kf': true},
      'LapCount': {'CurrentLap': 23, 'TotalLaps': 58},
      'DriverList': {
        '1': {'Tla': 'NOR', 'Line': 3},
        '12': {'Tla': 'ANT', 'Line': 2},
        '3': {'Tla': 'VER', 'Line': 1},
        '16': {'Tla': 'LEC', 'Line': 4},
        '_kf': true,
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime.now().toUtc();
  LiveSession load(Map<String, dynamic> m) {
    final s = LiveSession();
    m.forEach(s.apply);
    return s;
  }

  test('ilk durum okunur, sonraki parçalar üstüne işlenir', () {
    final s = load(snapshot(now.subtract(const Duration(minutes: 40))));
    expect(s.isLive(now), isTrue);
    expect(s.laps, (23, 58));
    expect(s.top(), ['VER', 'ANT', 'NOR']);
    expect(s.flag, TrackFlag.clear);
    s
      ..apply('LapCount', {'CurrentLap': 24})
      ..apply('DriverList', {'3': {'Line': 2}, '12': {'Line': 1}})
      ..apply('TrackStatus', {'Status': '4'})
      ..apply('SessionStatus', null);
    expect(s.laps, (24, 58));
    expect(s.top(2), ['ANT', 'VER']);
    expect(s.flag, TrackFlag.safetyCar);
  });

  test('biten, başlamamış veya eski seans canlı sayılmaz', () {
    final start = now.subtract(const Duration(minutes: 40));
    for (final st in ['Inactive', 'Finished', 'Finalised', 'Ends']) {
      expect(load(snapshot(start, status: st)).isLive(now), isFalse, reason: st);
    }
    expect(load(snapshot(start, status: 'Aborted')).isLive(now), isTrue);
    expect(load(snapshot(now.subtract(const Duration(days: 2)))).isLive(now),
        isFalse);
    expect(LiveSession().isLive(now), isFalse);
    // Antrenmanda önceki yarıştan kalan tur sayısı gösterilmez.
    expect(load(snapshot(start, type: 'Practice')).laps, isNull);
  });

  test('yalnızca yarış hafta sonunda izlenir', () {
    final w = DashboardService.weekendsOf([
      {'date_start': '2027-03-12T11:30:00+00:00', 'date_end': '2027-03-14T17:00:00+00:00'},
      {'date_start': '2027-03-19T11:30:00+00:00', 'date_end': '2027-03-21T17:00:00+00:00', 'is_cancelled': true},
      {'date_start': null},
    ]);
    expect(w, hasLength(1));
    bool at(int d, int h) => LiveTiming.inWeekend(w, DateTime.utc(2027, 3, d, h));
    expect([at(12, 10), at(13, 3), at(14, 19), at(14, 21), at(20, 12)],
        [false, true, true, false, false]);
  });

  test('sunucuya bağlanır, günceller, seans bitince kapanır', () async {
    HttpOverrides.global = null;
    final asked = Completer<List>();
    WebSocket? client;
    final server = await HttpServer.bind('127.0.0.1', 0);
    server.listen((req) async {
      final ws = client = await WebSocketTransformer.upgrade(req);
      ws.listen((data) {
        for (final part in '$data'.split('\u001e').where((p) => p.isNotEmpty)) {
          final m = jsonDecode(part) as Map;
          if (m['protocol'] == 'json') ws.add('{}\u001e');
          if (m['target'] == 'Subscribe') {
            asked.complete((m['arguments'] as List).first as List);
            ws.add('${jsonEncode({
                  'type': 3,
                  'invocationId': '1',
                  'result': snapshot(now.subtract(const Duration(minutes: 40))),
                })}\u001e{"type":6}\u001e');
          }
        }
      });
    });
    LiveTiming.url = 'ws://127.0.0.1:${server.port}';
    final live = LiveTiming.instance;
    Future<void> until(bool Function() ok) async {
      for (var i = 0; i < 100 && !ok(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(ok(), isTrue);
    }

    void feed(String topic, Object data) => client!.add('${jsonEncode({
          'type': 1,
          'target': 'feed',
          'arguments': [topic, data, '2026-12-06T14:00:00Z'],
        })}\u001e');

    live.watch([(now.subtract(const Duration(days: 1)), now.add(const Duration(days: 1)))]);
    expect(await asked.future, contains('LapCount'));
    await until(() => live.session?.laps == (23, 58));
    feed('LapCount', {'CurrentLap': 24});
    await until(() => live.session?.laps == (24, 58));
    feed('SessionStatus', {'Status': 'Finished'});
    await until(() => live.session == null && client!.closeCode != null);
    live.watch(const []);
    await server.close(force: true);
  });

  testWidgets('canlı simgesi bayrak durumuyla çizilir', (t) async {
    for (final f in TrackFlag.values) {
      await t.pumpWidget(CupertinoApp(home: Center(child: LiveBadge(flag: f))));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('CANLI'), findsOneWidget);
    }
    expect(find.text('DURDU'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('sürüm bilgisi indirme değil, sayfa bağlantısı taşır', () {
    final r = ReleaseInfo.fromJson({
      'tag_name': 'v2.3.0',
      'html_url': 'https://github.com/sumire4/eureka/releases/tag/v2.3.0',
    });
    expect((r.version, r.htmlUrl), ('2.3.0', 'https://github.com/sumire4/eureka/releases/tag/v2.3.0'));
    expect(ReleaseInfo.fromJson({}).htmlUrl, UpdateConfig.releasesPage);
  });
}
