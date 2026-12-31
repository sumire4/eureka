import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../views/ai/race_analysis_data.dart' show OpenF1, sessionNameTr;
import 'profile_store.dart';
import '../core/lang.dart';

/// Takvimdeki bir seans (yalnızca bildirimin ihtiyaç duyduğu alanlar).
class RaceSession {
  final int key;
  final String name, gp;
  final DateTime start, end;
  const RaceSession(this.key, this.name, this.gp, this.start, this.end);

  static RaceSession? tryParse(Object? j) {
    if (j is! Map) return null;
    final start = DateTime.tryParse('${j['start']}');
    final end = DateTime.tryParse('${j['end']}');
    final key = j['key'];
    if (start == null || end == null || key is! int) return null;
    return RaceSession(
        key, '${j['name']}', '${j['gp']}', start.toUtc(), end.toUtc());
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'gp': gp,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
      };
}

class PlannedNotification {
  final int id;

  /// Cihaz saatiyle.
  final DateTime when;
  final String title, body;

  /// Dokununca açılacak sekme (alt bar sırası).
  final int tab;
  const PlannedNotification(this.id, this.when, this.title, this.body, this.tab);
}

const _reminderSessions = {'Qualifying', 'Sprint', 'Race'};

/// iOS en çok 64 bekleyen bildirim tutar; pay bırakılır.
const _maxPlanned = 40;

String _hm(DateTime d) =>
    '${'${d.hour}'.padLeft(2, '0')}:${'${d.minute}'.padLeft(2, '0')}';

/// Hafta sonu başına en çok 2–3 hatırlatma ve 1 sonuç bildirimi.
/// 23.00–08.00 arasında telefon çalmaz: hatırlatma önceki akşama, sonuç
/// ertesi sabaha alınır.
List<PlannedNotification> planNotifications(
  List<RaceSession> sessions, {
  required DateTime now,
  required bool reminders,
  required bool results,
}) {
  final plan = <PlannedNotification>[];
  for (final s in sessions) {
    final start = s.start.toLocal();
    if (reminders && _reminderSessions.contains(s.name)) {
      final what = sessionNameTr(s.name);
      final early = start.subtract(const Duration(minutes: 30));
      final quiet = early.hour >= 23 || early.hour < 8;
      // Gün sınırı saat farkıyla değil takvimle hesaplanır (yaz saati).
      final evening = early.hour < 8
          ? DateTime(early.year, early.month, early.day - 1, 21)
          : DateTime(early.year, early.month, early.day, 21);
      final day = early.hour >= 23 || start.hour < 5 ? tx('Bu gece', 'Tonight') : tx('Yarın', 'Tomorrow');
      plan.add(PlannedNotification(
        s.key * 2,
        quiet ? evening : early,
        s.gp,
        quiet ? '$day ${_hm(start)}: $what' : tx('$what birazdan başlıyor: ${_hm(start)}',
            '$what starts soon: ${_hm(start)}'),
        2,
      ));
    }
    if (results && s.name == 'Race') {
      // Kırmızı bayrakla uzayan yarışlar için bir saat pay.
      final done = s.end.toLocal().add(const Duration(hours: 1));
      final when = done.hour >= 23
          ? DateTime(done.year, done.month, done.day + 1, 9)
          : done.hour < 8
              ? DateTime(done.year, done.month, done.day, 9)
              : done;
      plan.add(PlannedNotification(s.key * 2 + 1, when, tx('${s.gp} tamamlandı', '${s.gp} has finished'),
          tx('Sonuçlar ve puan durumu seni bekliyor.',
              'Results and standings are ready for you.'), 1));
    }
  }
  return (plan.where((p) => p.when.isAfter(now)).toList()
        ..sort((a, b) => a.when.compareTo(b.when)))
      .take(_maxPlanned)
      .toList();
}

/// Yarış bildirimleri. Sunucu yoktur: takvim indirildikçe bildirimler
/// telefonda önceden kurulur, uygulama kapalıyken de gelir.
class RaceNotifications extends ChangeNotifier {
  RaceNotifications._();
  static final instance = RaceNotifications._();

  static const _kCalendar = 'notifications.calendar';
  static const _kFetched = 'notifications.fetchedAt';

  final _plugin = FlutterLocalNotificationsPlugin();
  final _store = ProfileStore.instance;

  /// Bildirime dokunulunca açılacak sekme; kullanan kişi null'a çeker.
  final openTab = ValueNotifier<int?>(null);

  /// Sistem izni. İzin yokken anahtarlar kapalı görünür.
  bool allowed = false;
  bool _ready = false;
  (bool, bool, AppLanguage)? _applied;

  bool get remindersOn => allowed && _store.raceNotifications;
  bool get resultsOn => allowed && _store.resultNotifications;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  /// Açılışta çağrılır; izin sormaz.
  Future<void> start() async {
    if (_ready || !(Platform.isAndroid || Platform.isIOS)) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_eureka'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (r) => _opened(r.payload),
      );
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _opened(launch!.notificationResponse?.payload);
      }
      await checkPermission();
      _store.addListener(_onSettings);
      await refresh();
    } catch (e) {
      debugPrint('Bildirimler başlatılamadı: $e');
    }
  }

  void _opened(String? payload) => openTab.value = int.tryParse(payload ?? '');

  Future<void> checkPermission() async {
    if (!_ready) return;
    final now = Platform.isAndroid
        ? await _android?.areNotificationsEnabled()
        : (await _ios?.checkPermissions())?.isEnabled;
    if (now == allowed) return;
    allowed = now ?? false;
    notifyListeners();
  }

  /// Kullanıcı bir anahtarı açınca çağrılır. İzin verilmezse false döner.
  Future<bool> requestPermission() async {
    if (!_ready) await start();
    if (!_ready) return false;
    if (Platform.isAndroid) {
      await _android?.requestNotificationsPermission();
    } else {
      await _ios?.requestPermissions(alert: true, sound: true);
    }
    await checkPermission();
    await refresh();
    return allowed;
  }

  Future<void> openSystemSettings() => Geolocator.openAppSettings();

  void _onSettings() {
    if (_applied != (remindersOn, resultsOn, appLanguage)) refresh();
    notifyListeners();
  }

  /// Takvimi günde en çok bir kez indirir ve bildirimleri yeniden kurar.
  Future<void> refresh() async {
    if (!_ready || !(remindersOn || resultsOn)) return _apply();
    final p = await SharedPreferences.getInstance();
    final at = DateTime.tryParse(p.getString(_kFetched) ?? '');
    final age = at == null ? null : DateTime.now().difference(at);
    if (age == null || age.isNegative || age > const Duration(hours: 20)) {
      try {
        final list = await _download();
        if (list.isNotEmpty) {
          await p.setString(_kCalendar, json.encode(list));
          await p.setString(_kFetched, DateTime.now().toIso8601String());
        }
      } catch (e) {
        debugPrint('Bildirim takvimi alınamadı: $e'); // Eskisiyle devam.
      }
    }
    await _apply();
  }

  static Future<List<RaceSession>> _download() async {
    final now = DateTime.now().toUtc();
    final since = now.subtract(const Duration(days: 1)).toIso8601String();
    final api = OpenF1.instance;
    final sessions = await api.get('sessions', {'date_start>': since});
    if (sessions.isEmpty) return const [];
    final names = {
      for (final year in {for (final s in sessions) s['year']})
        for (final m in await api.get('meetings', {'year': '$year'}))
          m['meeting_key']: '${m['meeting_name']}',
    };
    return [
      for (final s in sessions)
        if (_reminderSessions.contains(s['session_name']) &&
            s['is_cancelled'] != true)
          ?RaceSession.tryParse({
            'key': s['session_key'],
            'name': s['session_name'],
            'gp': (names[s['meeting_key']] ?? '${s['country_name']} GP')
                .replaceAll('Grand Prix', 'GP'),
            'start': s['date_start'],
            'end': s['date_end'],
          }),
    ];
  }

  Future<void> _queue = Future.value();

  /// Art arda gelen değişiklikler sırayla uygulanır.
  Future<void> _apply() => _queue = _queue.then((_) => _schedule()).catchError(
      (Object e) => debugPrint('Bildirimler kurulamadı: $e'));

  Future<void> _schedule() async {
    if (!_ready) return;
    final state = (remindersOn, resultsOn, appLanguage);
    _applied = state;
    await _plugin.cancelAllPendingNotifications();
    if (!state.$1 && !state.$2) return;
    final raw =
        (await SharedPreferences.getInstance()).getString(_kCalendar);
    if (raw == null) return; // Takvim henüz hiç inmemiş.
    final plan = planNotifications(
      [for (final j in json.decode(raw) as List) ?RaceSession.tryParse(j)],
      now: DateTime.now(),
      reminders: state.$1,
      results: state.$2,
    );
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    for (final n in plan) {
      final result = n.id.isOdd;
      await _plugin.zonedSchedule(
        id: n.id,
        title: n.title,
        body: n.body,
        payload: '${n.tab}',
        scheduledDate: tz.TZDateTime.from(n.when, tz.UTC),
        // Yaklaşık kurulanı Android bir saate kadar geciktirebilir; sonuç
        // bildirimi için sorun değil, hatırlatma için tam saat gerekir.
        androidScheduleMode: exact && !result
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: result
              ? AndroidNotificationDetails('results', tx('Yarış sonuçları', 'Race results'),
                  channelDescription: tx('Yarış bitince tek, sessiz bildirim',
                      'One silent notification after the race'),
                  importance: Importance.low,
                  priority: Priority.low)
              : AndroidNotificationDetails(
                  'reminders', tx('Yarış hatırlatmaları', 'Race reminders'),
                  channelDescription:
                      tx('Sıralama, sprint ve yarıştan yarım saat önce',
                          'Half an hour before qualifying, sprint and race')),
          iOS: DarwinNotificationDetails(presentSound: !result),
        ),
      );
    }
  }
}
