import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/edition.dart';
import '../core/lang.dart';

import '../core/theme/accent.dart';
import 'profile_photo.dart';

/// Uygulama görünümü: cihaz ayarını izle, hep açık ya da hep koyu.
enum AppThemeMode { system, light, dark }

/// Sistem yazı boyutunun üzerine uygulanan çarpan.
enum AppTextSize {
  small('Küçük', 0.92),
  normal('Normal', 1),
  large('Büyük', 1.1),
  xlarge('En Büyük', 1.2);

  final String _label;
  final double factor;
  const AppTextSize(this._label, this.factor);
  String get label => tl(_label);
}

/// Uygulamanın açıldığı sekme; sıra alt barla aynıdır.
enum AppStartTab {
  news('Haberler'),
  standings('Sıralama'),
  ai('Eureka YZ');

  final String _label;
  const AppStartTab(this._label);
  String get label => tl(_label);
}

/// Profil ve ayar verilerini tutan, diske kaydeden basit store.
/// Ekranlar ListenableBuilder ile dinler; değişiklikler anında yansır.
class ProfileStore extends ChangeNotifier {
  ProfileStore._();
  static final ProfileStore instance = ProfileStore._();

  static const _kName = 'profile.name';
  static const _kTeam = 'profile.team';
  static const _kDriver = 'profile.driver';
  static const _kCircuit = 'profile.circuit';
  static const _kRaceNotif = 'settings.raceNotifications';
  static const _kResultNotif = 'settings.resultNotifications';
  static const _kThemeMode = 'settings.themeMode';
  static const _kAutoUpdate = 'settings.autoUpdateCheck';
  static const _kAccent = 'settings.accent';
  static const _kTextSize = 'settings.textSize';
  static const _kStartTab = 'settings.startTab';
  static const _kHaptics = 'settings.haptics';
  static const _kReduceTransparency = 'settings.reduceTransparency';
  static const _kLanguage = 'settings.language';
  static const _kFahrenheit = 'settings.fahrenheit';
  static const _kSetupDone = 'setup.done';
  static const _kMemberSince = 'profile.memberSince';
  static const _kPhoto = 'profile.photo';

  static const _defaultTeam = 'Ferrari';
  static const _defaultDriver = 'Charles Leclerc';
  static const _defaultCircuit = 'İstanbul Park';

  String name = '';
  String favoriteTeam = _defaultTeam;
  String favoriteDriver = _defaultDriver;
  String favoriteCircuit = _defaultCircuit;

  /// Kapalıyken uygulama kurulum ekranıyla açılır.
  bool setupDone = false;

  /// Uygulamaya ilk giriş; çıkış yapınca da korunur, yedekle taşınır.
  DateTime? memberSince;

  /// Küçük kare profil fotoğrafı; yoksa baş harf gösterilir.
  Uint8List? photo;
  bool raceNotifications = true;
  bool resultNotifications = true;
  AppThemeMode themeMode = AppThemeMode.system;
  AppAccent accent = AppAccent.red;
  AppTextSize textSize = AppTextSize.normal;
  AppStartTab startTab = AppStartTab.news;
  AppLanguage get language => appLanguage;
  bool haptics = true;
  bool reduceTransparency = false;
  bool fahrenheit = false;

  /// Profil açıldığında güncellemeleri arka planda denetle.
  bool autoUpdateCheck = !isFdroidEdition;

  bool _loaded = false;

  /// Birden fazla çağrılması sorun değil, yalnızca ilk seferde yükler.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final p = await SharedPreferences.getInstance();
    _apply({for (final k in p.getKeys()) k: p.get(k)});
    // Kurulum ekranından önceki sürümlerde adını girmiş olanlara sorulmaz.
    setupDone = p.getBool(_kSetupDone) ??
        (p.getString(_kName)?.isNotEmpty ?? false);
    if (setupDone && memberSince == null) {
      // Bu bilgi yokken kurulum yapmış olanlarda uygulamanın yüklendiği gün.
      DateTime? installed;
      try {
        installed = (await PackageInfo.fromPlatform()).installTime;
      } catch (_) {}
      await _join(installed);
    }
    notifyListeners();
  }

  /// İlk giriş tarihini yalnızca bir kez yazar.
  Future<void> _join([DateTime? date]) async {
    if (memberSince != null) return;
    memberSince = date ?? DateTime.now();
    await (await SharedPreferences.getInstance())
        .setString(_kMemberSince, memberSince!.toIso8601String());
  }

  /// Tipi uymayan veya eksik değerlerde mevcut değer korunur.
  void _apply(Map<String, dynamic> m) {
    T read<T>(String key, T current) => m[key] is T ? m[key] as T : current;

    name = read(_kName, name);
    // Yedekteki ile eldeki tarihten eski olanı geçerlidir.
    final joined = DateTime.tryParse(read(_kMemberSince, ''))?.toLocal();
    if (joined != null &&
        joined.isBefore(memberSince ?? DateTime.now())) {
      memberSince = joined;
    }
    final image = read(_kPhoto, '');
    if (image.isNotEmpty && image.length <= ProfilePhoto.maxBytes * 4 / 3) {
      try {
        photo = base64.decode(image);
      } on FormatException {
        // Bozuk kayıtta eldeki fotoğraf kalır.
      }
    }
    favoriteTeam = read(_kTeam, favoriteTeam);
    favoriteDriver = read(_kDriver, favoriteDriver);
    favoriteCircuit = read(_kCircuit, favoriteCircuit);
    raceNotifications = read(_kRaceNotif, raceNotifications);
    resultNotifications = read(_kResultNotif, resultNotifications);
    autoUpdateCheck = read(_kAutoUpdate, autoUpdateCheck);
    haptics = read(_kHaptics, haptics);
    reduceTransparency = read(_kReduceTransparency, reduceTransparency);
    fahrenheit = read(_kFahrenheit, fahrenheit);
    themeMode = AppThemeMode.values.asNameMap()[m[_kThemeMode]] ?? themeMode;
    accent = AppAccent.values.asNameMap()[m[_kAccent]] ?? accent;
    textSize = AppTextSize.values.asNameMap()[m[_kTextSize]] ?? textSize;
    startTab = AppStartTab.values.asNameMap()[m[_kStartTab]] ?? startTab;
    appLanguage = AppLanguage.values.asNameMap()[m[_kLanguage]] ?? appLanguage;
  }

  Map<String, dynamic> toBackup() => {
        _kName: name,
        _kTeam: favoriteTeam,
        _kDriver: favoriteDriver,
        _kCircuit: favoriteCircuit,
        _kRaceNotif: raceNotifications,
        _kResultNotif: resultNotifications,
        _kThemeMode: themeMode.name,
        _kAutoUpdate: autoUpdateCheck,
        _kAccent: accent.name,
        _kTextSize: textSize.name,
        _kStartTab: startTab.name,
        _kLanguage: language.name,
        _kHaptics: haptics,
        _kReduceTransparency: reduceTransparency,
        _kFahrenheit: fahrenheit,
        _kMemberSince: ?memberSince?.toUtc().toIso8601String(),
        if (photo case final image?) _kPhoto: base64.encode(image),
      };

  /// Yalnızca ayarlar varsayılana döner; ad, favoriler ve dil korunur.
  Future<void> resetSettings() => restoreBackup({
        _kRaceNotif: true,
        _kResultNotif: true,
        _kThemeMode: AppThemeMode.system.name,
        _kAutoUpdate: true,
        _kAccent: AppAccent.red.name,
        _kTextSize: AppTextSize.normal.name,
        _kStartTab: AppStartTab.news.name,
        _kHaptics: true,
        _kReduceTransparency: false,
        _kFahrenheit: false,
      });

  Future<void> restoreBackup(Map<String, dynamic> data) async {
    _apply(data);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    for (final MapEntry(:key, :value) in toBackup().entries) {
      value is bool ? await p.setBool(key, value) : await p.setString(key, value);
    }
  }

  Future<void> completeSetup(
      {required String name,
      required String team,
      required String driver,
      required String circuit}) async {
    await restoreBackup({
      _kName: name.trim(),
      _kTeam: team,
      _kDriver: driver,
      _kCircuit: circuit,
    });
    await _join();
    await _setBool(_kSetupDone, setupDone = true);
  }

  /// Ad ve favoriler silinir, kurulum ekranı açılır; ayarlar korunur.
  Future<void> signOut() async {
    name = '';
    photo = null;
    favoriteTeam = _defaultTeam;
    favoriteDriver = _defaultDriver;
    favoriteCircuit = _defaultCircuit;
    final p = await SharedPreferences.getInstance();
    for (final k in [_kName, _kPhoto, _kTeam, _kDriver, _kCircuit]) {
      await p.remove(k);
    }
    await _setBool(_kSetupDone, setupDone = false);
  }

  /// Avatar için baş harf (Türkçe "i" → "İ" düzeltmesiyle).
  static String initialOf(String name) {
    final t = name.trim();
    if (t.isEmpty) return '?';
    final first = t.substring(0, 1);
    if (first == 'i') return 'İ';
    if (first == 'ı') return 'I';
    return first.toUpperCase();
  }

  String get initial => initialOf(name);

  Future<void> _setString(String key, String v) async {
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(key, v);
  }

  Future<void> _setBool(String key, bool v) async {
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(key, v);
  }

  Future<void> setName(String v) => _setString(_kName, name = v.trim());
  Future<void> setPhoto(Uint8List? v) async {
    photo = v;
    if (v != null) return _setString(_kPhoto, base64.encode(v));
    notifyListeners();
    await (await SharedPreferences.getInstance()).remove(_kPhoto);
  }

  Future<void> setTeam(String v) => _setString(_kTeam, favoriteTeam = v);
  Future<void> setDriver(String v) => _setString(_kDriver, favoriteDriver = v);
  Future<void> setCircuit(String v) => _setString(_kCircuit, favoriteCircuit = v);

  Future<void> setRaceNotifications(bool v) =>
      _setBool(_kRaceNotif, raceNotifications = v);
  Future<void> setResultNotifications(bool v) =>
      _setBool(_kResultNotif, resultNotifications = v);
  Future<void> setAutoUpdateCheck(bool v) =>
      _setBool(_kAutoUpdate, autoUpdateCheck = v);

  Future<void> setAccent(AppAccent v) => _setString(_kAccent, (accent = v).name);
  Future<void> setTextSize(AppTextSize v) =>
      _setString(_kTextSize, (textSize = v).name);
  Future<void> setStartTab(AppStartTab v) =>
      _setString(_kStartTab, (startTab = v).name);
  Future<void> setLanguage(AppLanguage v) =>
      _setString(_kLanguage, (appLanguage = v).name);
  Future<void> setHaptics(bool v) => _setBool(_kHaptics, haptics = v);
  Future<void> setReduceTransparency(bool v) =>
      _setBool(_kReduceTransparency, reduceTransparency = v);
  Future<void> setFahrenheit(bool v) => _setBool(_kFahrenheit, fahrenheit = v);

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    await _setString(_kThemeMode, mode.name);
  }
}
