import 'package:flutter/cupertino.dart';

import '../../core/haptics.dart';
import '../../data/history.dart';
import '../../data/team_profiles.dart';
import '../../services/standings_service.dart';
import '../standings/constructor_detail_view.dart';
import '../standings/driver_detail_view.dart';
import 'profile_pages.dart';
import 'search_index.dart';

/// Arama ve Favoriler'in ortak kısmı: fotoğrafları yükler, kaydın profil
/// sayfasını açar.
mixin ItemOpener<T extends StatefulWidget> on State<T> {
  final _service = StandingsService();
  late Future<List<DriverStanding>> _drivers = _service.fetchDriverStandings();
  late Future<List<ConstructorStanding>> _teams =
      _service.fetchConstructorStandings();

  F1History? _history;
  Map<String, String> _headshots = const {};
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
    F1History.load().then((h) {
      if (mounted) setState(() => _history = h);
    });
  }

  Future<void> _loadPhotos() async {
    final list = await _drivers;
    if (!mounted) return;
    setState(() => _headshots = {
          for (final d in list)
            if ((d.headshotUrl ?? '').isNotEmpty) d.driverId: d.headshotUrl!,
        });
  }

  String? photoOf(SearchItem item) {
    if (item.kind != SearchKind.driver) return null;
    final h = _history?.drivers[item.name];
    return item.current ? _headshots[h?.id] : h?.photo;
  }

  /// Sıralama bekleniyorsa kısa süre beklenir; gelmezse yerleşik profil açılır.
  Future<S?> _find<S>(Future<List<S>> list, bool Function(S) test) async {
    try {
      return (await list.timeout(const Duration(seconds: 4)))
          .where(test)
          .firstOrNull;
    } catch (_) {
      return null;
    }
  }

  /// Sayfa açıldıysa true döner.
  Future<bool> openItem(SearchItem item, String backTitle) async {
    if (_opening) return false;
    _opening = true;
    Haptics.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    final Widget page;
    switch (item.kind) {
      case SearchKind.circuit:
        page = CircuitView(item.circuit!, backTitle: backTitle);
      case SearchKind.driver:
        final id = (await F1History.load()).drivers[item.name]?.id;
        final d = item.current
            ? await _find(_drivers, (d) => d.driverId == id)
            : null;
        page = d == null
            ? LegacyDriverView(item.name, backTitle: backTitle)
            : DriverDetailView(driver: d, backTitle: backTitle);
      case SearchKind.team:
        final profile = teamProfileOf(item.name);
        final c = item.current
            ? await _find(_teams, (c) => teamProfileOf(c.name) == profile)
            : null;
        page = c == null
            ? LegacyTeamView(item.name, backTitle: backTitle)
            : ConstructorDetailView(constructor: c, backTitle: backTitle);
    }
    _opening = false;
    if (!mounted) return false;
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => page));
    return true;
  }

  /// Açılışta internet yoktuysa bir sonraki dokunuş için yeniden dener.
  Future<void> retryStandings() async {
    if ((await _drivers).isNotEmpty || !mounted) return;
    _drivers = _service.fetchDriverStandings();
    _teams = _service.fetchConstructorStandings();
    _loadPhotos();
  }
}
