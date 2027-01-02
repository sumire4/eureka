import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

// Formula 1'in herkese açık canlı zamanlama akışı (SignalR Core, hesapsız).
// Protokol bilgisi: undercut-f1, GPL-3.0, github.com/JustAman62/undercut-f1
// Resmî bir API değildir; kapanırsa kart sessizce geri sayıma döner.

typedef _Json = Map<String, dynamic>;

/// Pistin bayrak durumu.
enum TrackFlag { clear, yellow, safetyCar, virtualSafetyCar, red }

/// Akıştan gelen parçaları birleştirir ve kartta gösterilecek bilgiyi çıkarır.
class LiveSession {
  final _state = <String, dynamic>{};

  void apply(String topic, Object? data) {
    if (data is! Map) return;
    final old = _state[topic];
    _state[topic] = _merge(old is Map ? old : const {}, data);
  }

  static _Json _merge(Map old, Map patch) {
    final out = <String, dynamic>{for (final e in old.entries) '${e.key}': e.value};
    patch.forEach((k, v) {
      final current = out['$k'];
      out['$k'] = v is Map && current is Map ? _merge(current, v) : v;
    });
    return out;
  }

  Map _topic(String name) => _state[name] is Map ? _state[name] as Map : const {};

  static int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v');

  /// Seansın İngilizce adı: "Race", "Qualifying", "Practice 1"...
  String get name => '${_topic('SessionInfo')['Name'] ?? ''}';

  /// Akış, seans bitince de son durumu verir. Kırmızı bayrakta ("Aborted")
  /// seans sürüyor sayılır.
  bool isLive(DateTime now) {
    final status = _topic('SessionStatus')['Status'];
    if (status != 'Started' && status != 'Aborted') return false;
    final start = _start;
    return start != null &&
        now.isAfter(start.subtract(const Duration(hours: 1))) &&
        now.isBefore(start.add(const Duration(hours: 8)));
  }

  DateTime? get _start {
    final info = _topic('SessionInfo');
    final local = DateTime.tryParse('${info['StartDate']}Z');
    final offset =
        RegExp(r'^(-?)(\d+):(\d+)').firstMatch('${info['GmtOffset']}');
    if (local == null || offset == null) return null;
    final d = Duration(
        hours: int.parse(offset[2]!), minutes: int.parse(offset[3]!));
    return offset[1] == '-' ? local.add(d) : local.subtract(d);
  }

  /// Yalnızca yarış ve sprintte vardır; diğer seanslarda eskisi kalmış olabilir.
  (int, int)? get laps {
    if (_topic('SessionInfo')['Type'] != 'Race') return null;
    final l = _topic('LapCount');
    final current = _int(l['CurrentLap']), total = _int(l['TotalLaps']);
    return current == null || total == null ? null : (current, total);
  }

  /// İlk [count] pilotun üç harfli kısaltması.
  List<String> top([int count = 3]) {
    final drivers = [
      for (final d in _topic('DriverList').values)
        if (d is Map && d['Tla'] != null && _int(d['Line']) != null)
          (_int(d['Line'])!, '${d['Tla']}'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final d in drivers.take(count)) d.$2];
  }

  TrackFlag get flag => switch ('${_topic('TrackStatus')['Status']}') {
        '2' => TrackFlag.yellow,
        '4' => TrackFlag.safetyCar,
        '5' => TrackFlag.red,
        '6' || '7' => TrackFlag.virtualSafetyCar,
        _ => TrackFlag.clear,
      };
}

/// Yarış hafta sonunda ve uygulama ekrandayken seansları izler. Diğer
/// zamanlarda F1 sunucusuna hiç bağlanmaz.
class LiveTiming extends ChangeNotifier {
  LiveTiming._();
  static final LiveTiming instance = LiveTiming._();

  @visibleForTesting
  static String url = 'wss://livetiming.formula1.com/signalrcore';
  static const _topics = [
    'SessionInfo', 'SessionStatus', 'LapCount', 'TrackStatus', 'DriverList', //
  ];
  static const _recheck = Duration(minutes: 2);

  /// Mesajlar bu karakterle biter.
  static const _end = '\u001e';

  List<(DateTime, DateTime)> _weekends = const [];
  AppLifecycleListener? _lifecycle;
  bool _visible = true;
  bool _connecting = false;
  WebSocket? _socket;
  Timer? _ping, _retry;
  LiveSession? _session;

  /// Şu an süren seans; yoksa null.
  LiveSession? get session => _session;

  /// Takvimdeki hafta sonları (ilk seansın başı, son seansın sonu).
  void watch(List<(DateTime, DateTime)> weekends) {
    _weekends = weekends;
    _lifecycle ??= AppLifecycleListener(
      onHide: () {
        _visible = false;
        _close();
      },
      onShow: () {
        _visible = true;
        _check();
      },
    );
    _check();
  }

  /// Uzayan yarışlar için sonuna üç saat pay bırakılır.
  @visibleForTesting
  static bool inWeekend(List<(DateTime, DateTime)> weekends, DateTime now) =>
      weekends.any((w) =>
          now.isAfter(w.$1.subtract(const Duration(minutes: 15))) &&
          now.isBefore(w.$2.add(const Duration(hours: 3))));

  Future<void> _check() async {
    _retry?.cancel();
    if (!_visible || _connecting || _socket != null) return;
    if (!inWeekend(_weekends, DateTime.now())) {
      _show(null);
      return;
    }
    _connecting = true;
    try {
      final socket =
          await WebSocket.connect(url).timeout(const Duration(seconds: 12));
      if (!_visible) {
        unawaited(socket.close());
        return;
      }
      _socket = socket;
      _listen(socket);
    } catch (_) {
      _show(null);
      _later();
    } finally {
      _connecting = false;
    }
  }

  void _listen(WebSocket socket) {
    final live = LiveSession();
    var ready = false;
    void send(Object message) => socket.add('${jsonEncode(message)}$_end');

    socket.listen((data) {
      if (!identical(socket, _socket)) return;
      try {
        for (final part in '$data'.split(_end)) {
          if (part.isEmpty) continue;
          final m = jsonDecode(part) as Map;
          if (!ready) {
            ready = true;
            send({
              'type': 1,
              'invocationId': '1',
              'target': 'Subscribe',
              'arguments': [_topics],
            });
          } else if (m['type'] == 3 && m['result'] is Map) {
            (m['result'] as Map).forEach((k, v) => live.apply('$k', v));
            _update(live);
          } else if (m['type'] == 1 && m['target'] == 'feed') {
            final args = m['arguments'] as List;
            live.apply('${args[0]}', args[1]);
            _update(live);
          } else if (m['type'] == 7 || m['error'] != null) {
            _close();
            _later();
            return;
          }
        }
      } catch (_) {
        // Beklenmeyen bir ileti akışı durdurmaz.
      }
    }, onError: (_) {}, onDone: () {
      if (!identical(socket, _socket)) return;
      final wasLive = _session != null;
      _close(keep: true);
      // Seans sürerken kopan bağlantı hemen yenilenir; olmazsa kart kapanır.
      _later(wasLive ? const Duration(seconds: 5) : _recheck);
    });

    send({'protocol': 'json', 'version': 1});
    _ping = Timer.periodic(
        const Duration(seconds: 15), (_) => send({'type': 6}));
  }

  void _update(LiveSession live) {
    if (live.isLive(DateTime.now())) {
      _show(live);
    } else {
      // Seans yokken bağlantı açık tutulmaz; arada bir yeniden bakılır.
      _close();
      _later();
    }
  }

  void _later([Duration wait = _recheck]) {
    _retry?.cancel();
    if (_visible) _retry = Timer(wait, _check);
  }

  void _close({bool keep = false}) {
    _ping?.cancel();
    _retry?.cancel();
    final socket = _socket;
    _socket = null;
    socket?.close();
    if (!keep) _show(null);
  }

  void _show(LiveSession? live) {
    if (live == null && _session == null) return;
    _session = live;
    notifyListeners();
  }
}
