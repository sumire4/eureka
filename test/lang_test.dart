import 'package:eureka/core/lang.dart';
import 'package:eureka/core/theme/ios_theme.dart';
import 'package:eureka/data/english.dart';
import 'package:eureka/data/f1_circuits.dart';
import 'package:eureka/data/history.dart';
import 'package:eureka/data/legends.dart';
import 'package:eureka/main.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/services/race_notifications.dart';
import 'package:eureka/views/profile/about_views.dart';
import 'package:eureka/services/feed_store.dart';
import 'package:eureka/views/profile/advanced_settings_view.dart';
import 'package:eureka/views/profile/feeds_view.dart';
import 'package:eureka/views/setup/setup_view.dart';
import 'package:eureka/views/profile/ai_key_view.dart';
import 'package:eureka/views/profile/edit_profile_view.dart';
import 'package:eureka/views/profile/profile_view.dart';
import 'package:eureka/views/profile/settings_view.dart';
import 'package:eureka/views/profile/transfer_view.dart';
import 'package:eureka/views/search/profile_pages.dart';
import 'package:eureka/views/search/search_index.dart';
import 'package:eureka/views/search/search_view.dart';
import 'package:eureka/views/standings/driver_detail_view.dart' show nations;
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Türkçeye özgü harfler veya sık geçen Türkçe kelimeler.
final _turkish = RegExp(r'[ğışĞİŞ]|\b(ve|ile|bir|puan|galibiyet|pilot|takım|'
    r'tur|gün|saat|Pilotlar|Haberler|Ayarlar|Hesap|Geri|Bitti|Profil)\b');
const _allowed = {'Türkçe'};

Iterable<String> _texts(WidgetTester t) sync* {
  for (final w in t.widgetList<Text>(find.byType(Text, skipOffstage: false))) {
    final s = w.data ?? w.textSpan?.toPlainText() ?? '';
    if (!_allowed.contains(s)) yield s;
  }
}

void main() {
  late F1History history;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    history = await F1History.load();
    PackageInfo.setMockInitialValues(
        appName: 'Eureka', packageName: 'x', version: '2.0.0',
        buildNumber: '4', buildSignature: '');
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => appLanguage = AppLanguage.tr);

  test('varsayılan dil Türkçe; seçim kaydedilir, sıfırlamada korunur', () async {
    final store = ProfileStore.instance;
    expect(store.language, AppLanguage.tr);
    await store.setLanguage(AppLanguage.en);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('settings.language'), 'en');
    expect(store.toBackup()['settings.language'], 'en');
    await store.resetSettings();
    expect(store.language, AppLanguage.en);
    await store.setLanguage(AppLanguage.tr);
  });

  test('veri metinlerinin hepsinin İngilizcesi var', () {
    for (final l in kLegends.values) {
      expect(kEnglish, contains(l.about));
      for (final m in l.moments) {
        expect(kEnglish, contains(m.$2));
      }
    }
    for (final c in kCircuits) {
      expect(kEnglish, contains(c.country));
    }
    for (final n in nations.values) {
      expect(kEnglish, contains(n.$2));
    }
    appLanguage = AppLanguage.en;
    for (final i in kSearchItems) {
      expect('${i.label} ${i.subtitle}', isNot(matches(_turkish)));
    }
  });

  test('biçimler ve arama iki dilde de çalışır', () {
    final d = DateTime(1987, 7, 3);
    expect(fullDate(d), '03.07.1987');
    expect(percentText(decimalText('11.2')), '%11,2');
    appLanguage = AppLanguage.en;
    expect(fullDate(d), '3 Jul 1987');
    expect(newsDate('31 Ara 2026'), '31 Dec 2026');
    expect(newsDate('dün'), 'dün');
    expect(placeText(6), 'P6');
    expect(percentText(decimalText('11.2')), '11.2%');
    expect(searchF1('shanghai').first.$2.first.name, 'Şanghay');
    expect(searchF1('japan').first.$2.first.name, 'Suzuka');
    expect(searchF1('japonya').first.$2.first.name, 'Suzuka');
  });

  test('bildirimler seçili dilde kurulur', () {
    appLanguage = AppLanguage.en;
    final now = DateTime(2027, 5, 1);
    final plan = planNotifications([
      RaceSession.tryParse({
        'key': 1, 'name': 'Race', 'gp': 'Test GP',
        'start': DateTime(2027, 5, 2, 15).toUtc().toIso8601String(),
        'end': DateTime(2027, 5, 2, 17).toUtc().toIso8601String(),
      })!,
    ], now: now, reminders: true, results: true);
    expect(plan.map((n) => n.body),
        ['Race starts soon: 15:00', 'Results and standings are ready for you.']);
  });

  final pages = <String, Widget Function()>{
    'hesap': () => const ProfileView(),
    'ayarlar': () => const SettingsView(),
    'ileri seviye': () => const AdvancedSettingsView(),
    'akışlar': () => const FeedsView(highlight: kEnglishFeed),
    'akış adresi': () => const FeedAddressView(home: true),
    'kurulum': () => const SetupView(),
    'aktarma': () => const TransferView(),
    'gizlilik': () => const DataSourcesView(),
    'anahtar': () => const AiKeyView(),
    'düzenle': () => const EditProfileView(),
    'arama': () => SearchView(focusNode: FocusNode()),
    for (final n in kLegends.keys) n: () => LegacyDriverView(n),
    'Brabham': () => const LegacyTeamView('Brabham'),
    for (final c in kCircuits.take(8)) c.name: () => CircuitView(c),
  };
  for (final MapEntry(:key, :value) in pages.entries) {
    testWidgets('İngilizcede Türkçe metin kalmaz: $key', (t) async {
      appLanguage = AppLanguage.en;
      expect(history.drivers, isNotEmpty);
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(CupertinoApp(theme: AppIosTheme.themeFor(
          ProfileStore.instance.themeMode, ProfileStore.instance.accent),
          home: value()));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 300));
      expect(_texts(t).length, greaterThan(3));
      expect(_texts(t).where(_turkish.hasMatch), isEmpty);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('dil değişince açık ekranlar hemen çevrilir', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    ProfileStore.instance
      ..autoUpdateCheck = false
      ..setupDone = true;
    Finder tab(String label) => find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == label);
    await t.pumpWidget(const EurekaApp());
    await t.pump();
    expect(tab('Sıralama'), findsWidgets);
    await ProfileStore.instance.setLanguage(AppLanguage.en);
    await t.pump();
    await t.pump();
    expect(tab('Sıralama'), findsNothing);
    expect(tab('Standings'), findsWidgets);
    await ProfileStore.instance.setLanguage(AppLanguage.tr);
    await t.pump();
    expect(tab('Sıralama'), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });
}
