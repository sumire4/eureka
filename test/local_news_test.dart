import 'package:eureka/core/lang.dart';
import 'package:eureka/data/local_feeds.dart';
import 'package:eureka/data/tr_cities.dart';
import 'package:eureka/models/news_model.dart';
import 'package:eureka/services/backup_service.dart';
import 'package:eureka/services/dashboard_service.dart';
import 'package:eureka/services/feed_store.dart';
import 'package:eureka/services/local_news.dart';
import 'package:eureka/services/rss_service.dart';
import 'package:eureka/views/news/custom_feed_view.dart';
import 'package:eureka/views/news/local_feeds_view.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

NewsItem _item(String title, [DateTime? time]) => NewsItem(
    title: title, description: '', link: 'https://x.com/$title', pubDate: '',
    published: time);

void main() {
  final store = FeedStore.instance;
  const city = 'Elâzığ';
  final own = kCityFeeds[city]!;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
    LocalNews.clearCache();
  });
  tearDown(() {
    LocalNews.fetch = RssService.fetchFeed;
    appLanguage = AppLanguage.tr;
  });

  test('katalogdaki iller ve adresler geçerli, tekrar yok', () {
    expect(trCities.keys, containsAll(kCityFeeds.keys));
    final all = [
      ...kFeedCatalog, ...kGeneralFeeds,
      for (final c in kCityFeeds.values) ...c,
    ];
    expect({for (final f in all) f.url}.length, all.length);
    for (final f in all) {
      expect(isWebUrl(f.url), isTrue, reason: f.url);
      expect(f.icon == null || isWebUrl(f.icon!), isTrue, reason: f.title);
    }
  });

  test('kaynağı olmayan ilde ve yurt dışında genel haber gösterilir', () {
    expect(defaultLocalFeeds('Hakkâri').map((f) => f.title),
        ['TRT Haber', 'Anadolu Ajansı']);
    appLanguage = AppLanguage.en;
    expect(defaultLocalFeeds(null).single.title, 'Daily Sabah');
  });

  test('tarihler UTC olarak okunur', () {
    for (final raw in [
      'Thu, 31 Dec 2026 21:10:00 +0300',
      'Thu, 31 Dec 2026 18:10:00 GMT',
      'Thu, 31 Dec 2026 18:10:00 Z',
      '31 Dec 2026 18:10',
      '2026-12-31T21:10:00+03:00',
      '2026-12-31T18:10:00Z',
      'Thu, 31 Dec 2026 13:40:00 -0430',
    ]) {
      expect(RssService.parseDate(raw)!.difference(DateTime.utc(2026, 12, 31, 18, 10)),
          Duration.zero, reason: raw);
    }
    expect(RssService.parseDate(''), isNull);
    expect(RssService.parseDate('dün'), isNull);
  });

  test('akışlar yeniden eskiye karışır, aynı haber bir kez görünür', () {
    final now = DateTime.utc(2026, 12, 31, 18);
    DateTime ago(int min) => now.subtract(Duration(minutes: min));
    final mixed = LocalNews.mix([
      [
        (item: _item('A1', ago(5)), feed: own[0]),
        (item: _item('Ortak haber!', ago(40)), feed: own[0]),
        // Türkiye saatini UTC diye yazan site: aslında 20 dk önce.
        (item: _item('A3', now.add(const Duration(minutes: 160))), feed: own[0]),
      ],
      [
        (item: _item('B1', ago(10)), feed: own[1]),
        (item: _item('"Ortak Haber"', ago(30)), feed: own[1]),
        (item: _item('Tarihsiz'), feed: own[1]),
      ],
    ], now);
    expect([for (final n in mixed) n.item.title],
        ['A1', 'B1', 'A3', '"Ortak Haber"', 'Tarihsiz']);
  });

  test('açılmayan akış diğerlerini engellemez', () async {
    LocalNews.fetch = (url) async =>
        url == own[0].url ? throw Exception('403') : [_item(url)];
    final news = await LocalNews.load(own);
    expect(news.failed, [own[0]]);
    expect(news.items.length, own.length - 1);
  });

  test('hazır akış çıkarılır, kalıcı olur, yedekle taşınır, geri eklenir', () async {
    expect(store.localFeeds(city), own);
    await store.removeLocal(own[0].url, city);
    await store.addLocal(kGeneralFeeds[0].url, city);
    await store.load();
    expect([for (final f in store.localFeeds(city)) f.url],
        [own[1].url, own[2].url, kGeneralFeeds[0].url]);

    final backup = BackupService.parse(await BackupService.export());
    SharedPreferences.setMockInitialValues({});
    await store.load();
    expect(store.localFeeds(city), own);
    await BackupService.restore(backup);
    expect(store.localFeeds(city).contains(own[0]), isFalse);

    await store.addLocal(own[0].url, city);
    expect(store.localFeeds(city).first.url, own[0].url);
    expect(store.contains(own[0].url), isFalse);
  });

  test('ana ekrandaki akış şehir sayfasında tekrarlanmaz', () async {
    await store.setHome(kEnglishFeed.url);
    expect(store.localFeeds(city), own);
  });

  testWidgets('sayfa karışık listeler; düzenleme anında yansır', (t) async {
    LocalNews.fetch = (url) async =>
        [_item('Haber ${FeedStore.describe(url).title}', DateTime.utc(2026))];
    await t.pumpWidget(CupertinoApp(
      home: CustomFeedView(
          initialWeather: WeatherData(
              temperature: 1, code: 0, isDay: true, cityName: city)),
    ));
    await t.pumpAndSettle();
    expect(find.text('Haber ${own[0].title}'), findsOneWidget);
    expect(find.text('Haber ${own[1].title}'), findsOneWidget);

    await t.tap(find.byIcon(CupertinoIcons.pencil));
    await t.pumpAndSettle();
    await t.tap(find.descendant(
        of: find.byType(LocalFeedRow).first, matching: find.text(own[0].title)));
    await t.pumpAndSettle();
    await t.tap(find.text('Bu Sayfadan Kaldır'));
    await t.pumpAndSettle();
    expect(store.localFeeds(city).length, own.length - 1);
    // Şehrin kaynaklarında yeniden "Ekle" çıkar.
    expect(find.text('Ekle'), findsWidgets);

    await t.tap(find.text('Diğer Şehirler'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(CupertinoSearchTextField), 'sanliurfa');
    await t.pumpAndSettle();
    await t.tap(find.text('Ekle'));
    await t.pumpAndSettle();
    expect(store.localFeeds(city).last.title, 'Urfanatik');

    for (var i = 0; i < 2; i++) {
      await t.tap(find.byType(CupertinoNavigationBarBackButton).last);
      await t.pumpAndSettle();
    }
    expect(find.text('Haber ${own[0].title}'), findsNothing);
    await t.scrollUntilVisible(find.text('Haber Urfanatik'), 200);
  });
}
