import 'package:eureka/core/lang.dart';
import 'package:eureka/core/theme/ios_theme.dart';
import 'package:eureka/data/f1_circuits.dart';
import 'package:eureka/data/f1_grid.dart';
import 'package:eureka/data/history.dart';
import 'package:eureka/services/backup_service.dart';
import 'package:eureka/services/favorites_store.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/services/standings_service.dart';
import 'package:eureka/views/profile/favorite_items_view.dart';
import 'package:eureka/views/profile/profile_view.dart';
import 'package:eureka/views/search/profile_pages.dart';
import 'package:eureka/views/search/search_view.dart';
import 'package:eureka/views/standings/constructor_detail_view.dart';
import 'package:eureka/views/standings/driver_detail_view.dart';
import 'package:eureka/widgets/favorite_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final store = FavoritesStore.instance;
  late F1History history;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    history = await F1History.load();
    PackageInfo.setMockInitialValues(
        appName: 'Eureka', packageName: 'x', version: '2.1.0',
        buildNumber: '5', buildSignature: '');
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'favorites.items': <String>[]});
    await store.load();
  });
  tearDown(() => appLanguage = AppLanguage.tr);

  Future<void> show(WidgetTester t, Widget page, {double text = 1}) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(CupertinoApp(
      theme: AppIosTheme.themeFor(AppThemeMode.light),
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: TextScaler.linear(text)),
          child: child!),
      home: page,
    ));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 100));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  }

  test('ilk açılışta profildeki favorilerle başlar, boşaltılınca boş kalır',
      () async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
    expect(favoriteItems().map((i) => i.name),
        ['Charles Leclerc', 'Ferrari', 'İstanbul Park']);
    for (final k in store.keys) {
      await store.toggle(k);
    }
    await store.load();
    expect(store.keys, isEmpty);
  });

  test('yedekle taşınır; bozuk veya eski yedek sorun çıkarmaz', () async {
    await store.toggle('driver:Nico Rosberg');
    final bytes = await BackupService.export();
    await store.toggle('driver:Nico Rosberg');
    await store.toggle('team:Audi');
    await BackupService.restore(BackupService.parse(bytes));
    expect(store.keys, ['team:Audi', 'driver:Nico Rosberg']);
    final old = BackupData(null, const {}, const [], const []);
    await BackupService.restore(old);
    expect(store.keys, hasLength(2));
    await store.addAll(['driver:Yok Böyle']);
    expect(favoriteItems(), hasLength(2));
  });

  for (final (name, page, key) in <(String, Widget Function(), String)>[
    ('efsane', () => const LegacyDriverView('Sebastian Vettel'), 'driver:Sebastian Vettel'),
    ('eski takım', () => const LegacyTeamView('Brabham'), 'team:Brabham'),
    ('pist', () => CircuitView(kCircuits[2]), 'circuit:Suzuka'),
    ('güncel pilot', () => DriverDetailView(driver: DriverStanding(
        position: '1', driverId: 'antonelli', driverNumber: '12', code: 'ANT',
        fullName: 'Kimi Antonelli', constructorName: 'Mercedes', points: '1',
        wins: '0')), 'driver:Andrea Kimi Antonelli'),
    ('güncel takım', () => ConstructorDetailView(constructor: ConstructorStanding(
        position: '1', constructorId: 'red_bull', name: 'Red Bull',
        points: '1', wins: '0')), 'team:Red Bull Racing'),
  ]) {
    testWidgets('$name sayfasındaki yıldız ekler ve çıkarır', (t) async {
      await show(t, page());
      await t.tap(find.byIcon(CupertinoIcons.star));
      await t.pump();
      expect(store.keys, [key]);
      expect(find.byIcon(CupertinoIcons.star_fill), findsOneWidget);
      await t.tap(find.byIcon(CupertinoIcons.star_fill));
      await t.pump();
      expect(store.keys, isEmpty);
      await close(t);
    });
  }

  testWidgets('bütün güncel pilot ve takımlarda yıldız eşleşir', (t) async {
    for (final team in kF1Teams) {
      await show(t, CupertinoPageScaffold(child: Row(children: [
        FavoriteButton.constructor(team.name),
        for (final d in team.drivers)
          FavoriteButton.driverId(history.drivers[d]!.id),
      ])));
      expect(find.byIcon(CupertinoIcons.star),
          findsNWidgets(1 + team.drivers.length), reason: team.name);
    }
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('hesap sayfasında görünür, dokununca profili açar (x$scale)', (t) async {
      await store.addAll([
        'driver:Nico Rosberg', 'team:Brabham', 'circuit:Suzuka',
        'circuit:Bahreyn (Sakhir)', 'driver:Kimi Räikkönen', 'team:Lotus F1',
      ]);
      await show(t, const CupertinoPageScaffold(child: Center(child: ProfileButton())), text: scale);
      await t.tap(find.byType(ProfileButton));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final sheet = t.getRect(find.byType(ProfileView));
      expect((sheet.left, sheet.right, sheet.bottom), (0, 360, 780));
      expect(find.text('Favoriler'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      await t.tap(find.text('Rosberg'));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(LegacyDriverView), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Favoriler'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(SearchRow), findsNWidgets(6));
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  testWidgets('favori yokken açıklama gösterir', (t) async {
    await show(t, const FavoriteItemsView());
    expect(find.textContaining('yıldıza dokunduğunuzda'), findsOneWidget);
    await close(t);
  });
}
