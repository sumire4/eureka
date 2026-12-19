import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uygulama görünümü: cihaz ayarını izle, hep açık ya da hep koyu.
enum AppThemeMode { system, light, dark }

/// Profil ve ayar verilerini tutan, diske kaydeden basit store.
/// Ekranlar ListenableBuilder ile dinler; değişiklikler anında yansır.
class ProfileStore extends ChangeNotifier {
  ProfileStore._();
  static final ProfileStore instance = ProfileStore._();

  static const _kName = 'profile.name';
  static const _kTeam = 'profile.team';
  static const _kDriver = 'profile.driver';
  static const _kRaceNotif = 'settings.raceNotifications';
  static const _kLiveEvents = 'settings.liveTrackEvents';
  static const _kThemeMode = 'settings.themeMode';
  static const _kAutoUpdate = 'settings.autoUpdateCheck';

  String name = 'Mete';
  String email = 'mete@example.com';
  String favoriteTeam = 'Ferrari';
  String favoriteDriver = 'Charles Leclerc';
  bool raceNotifications = true;
  bool liveTrackEvents = true;
  AppThemeMode themeMode = AppThemeMode.system;

  /// Profil açıldığında güncellemeleri arka planda denetle.
  bool autoUpdateCheck = true;

  SharedPreferences? _prefs;
  bool _loaded = false;

  /// Birden fazla çağrılması sorun değil, yalnızca ilk seferde yükler.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final p = _prefs = await SharedPreferences.getInstance();
    name = p.getString(_kName) ?? name;
    favoriteTeam = p.getString(_kTeam) ?? favoriteTeam;
    favoriteDriver = p.getString(_kDriver) ?? favoriteDriver;
    raceNotifications = p.getBool(_kRaceNotif) ?? raceNotifications;
    liveTrackEvents = p.getBool(_kLiveEvents) ?? liveTrackEvents;
    autoUpdateCheck = p.getBool(_kAutoUpdate) ?? autoUpdateCheck;

    final savedTheme = p.getString(_kThemeMode);
    themeMode = AppThemeMode.values.firstWhere(
          (m) => m.name == savedTheme,
      orElse: () => AppThemeMode.system,
    );
    notifyListeners();
  }

  /// Avatar için baş harf (Türkçe "i" → "İ" düzeltmesiyle).
  String get initial {
    final t = name.trim();
    if (t.isEmpty) return '?';
    final first = t.substring(0, 1);
    if (first == 'i') return 'İ';
    if (first == 'ı') return 'I';
    return first.toUpperCase();
  }

  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> updateProfile({
    required String name,
    required String team,
    required String driver,
  }) async {
    this.name = name.trim();
    favoriteTeam = team;
    favoriteDriver = driver;
    notifyListeners();
    final p = await _p;
    await p.setString(_kName, this.name);
    await p.setString(_kTeam, team);
    await p.setString(_kDriver, driver);
  }

  Future<void> setRaceNotifications(bool v) async {
    raceNotifications = v;
    notifyListeners();
    await (await _p).setBool(_kRaceNotif, v);
  }

  Future<void> setLiveTrackEvents(bool v) async {
    liveTrackEvents = v;
    notifyListeners();
    await (await _p).setBool(_kLiveEvents, v);
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    notifyListeners();
    await (await _p).setString(_kThemeMode, mode.name);
  }

  Future<void> setAutoUpdateCheck(bool v) async {
    autoUpdateCheck = v;
    notifyListeners();
    await (await _p).setBool(_kAutoUpdate, v);
  }
}
