import 'dart:io';

import 'package:eureka/core/lang.dart';
import 'package:eureka/core/theme/ios_theme.dart';
import 'package:eureka/data/history.dart';
import 'package:eureka/main.dart';
import 'package:eureka/services/favorites_store.dart';
import 'package:eureka/services/feed_store.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/services/rss_service.dart';
import 'package:eureka/services/saved_news_store.dart';
import 'package:eureka/views/profile/advanced_settings_view.dart';
import 'package:eureka/views/profile/feeds_view.dart';
import 'package:eureka/views/profile/profile_view.dart';
import 'package:eureka/views/profile/settings_view.dart';
import 'package:eureka/views/setup/setup_view.dart';
import 'package:eureka/widgets/hold_button.dart';
import 'package:eureka/widgets/language_flag.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final store = ProfileStore.instance;
  final feeds = FeedStore.instance;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await F1History.load();
    // Testte eklenti yok: geçici klasör ve konum taklit edilir.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final temp = Directory.systemTemp.createTempSync('eureka_test');
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => temp.path);
    for (final c in ['flutter.baseflow.com/geolocator', 'flutter.baseflow.com/geolocator_android']) {
      messenger.setMockMethodCallHandler(MethodChannel(c), (_) async => false);
    }
    PackageInfo.setMockInitialValues(
        appName: 'Eureka', packageName: 'x', version: '2.1.0',
        buildNumber: '5', buildSignature: '');
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store.autoUpdateCheck = false;
    await store.signOut();
    await FavoritesStore.instance.clear();
    await feeds.load();
  });
  tearDown(() => appLanguage = AppLanguage.tr);

  void phone(WidgetTester t, [Size size = const Size(360, 780)]) {
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<void> settle(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  }

  Future<void> show(WidgetTester t, Widget page, {double text = 1}) async {
    await t.pumpWidget(CupertinoApp(
      theme: AppIosTheme.themeFor(AppThemeMode.light),
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)),
          child: child!),
      home: page,
    ));
    await settle(t);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f.hitTestable().first);
    await settle(t);
  }

  group('kurulum', () {
    testWidgets('baştan sona tamamlanır ve uygulamayı açar', (t) async {
      phone(t);
      await t.pumpWidget(const EurekaApp());
      await settle(t);
      expect(find.byType(SetupView), findsOneWidget);
      await tap(t, find.text('Başla'));
      // Ad boşken ilerlemez.
      await tap(t, find.text('Devam'));
      expect(find.text('Adınız Nedir?').hitTestable(), findsOneWidget);
      await t.enterText(find.byType(CupertinoTextField), 'Ada');
      await t.pump();
      await tap(t, find.text('Devam'));
      await tap(t, find.text('McLaren'));
      await tap(t, find.text('Devam'));
      // Seçilen takımın pilotları başta.
      final norris = t.getTopLeft(find.text('Lando Norris').hitTestable());
      expect(norris.dy, lessThan(500));
      await t.enterText(find.byType(CupertinoSearchTextField).hitTestable(), 'senna');
      await settle(t);
      await tap(t, find.text('Ayrton Senna'));
      await tap(t, find.text('Devam'));
      await tap(t, find.text('Suzuka'));
      await tap(t, find.text('Devam'));
      expect(find.text('Hoş Geldiniz').hitTestable(), findsOneWidget);
      expect(find.text('Ada').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
      await tap(t, find.textContaining('Kullanmaya Başla'));
      expect(find.byType(SetupView), findsNothing);
      expect(find.byType(MainTabScaffold), findsOneWidget);
      expect((store.name, store.favoriteTeam, store.favoriteDriver, store.favoriteCircuit),
          ('Ada', 'McLaren', 'Ayrton Senna', 'Suzuka'));
      expect(FavoritesStore.instance.keys,
          ['driver:Ayrton Senna', 'team:McLaren', 'circuit:Suzuka']);
      expect(feeds.homeUrl, kDefaultFeed.url);
      final p = await SharedPreferences.getInstance();
      expect(p.getBool('setup.done'), isTrue);
      await close(t);
    });

    for (final (size, text) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 1.6),
      (const Size(800, 1200), 1.0),
    ]) {
      testWidgets('taşmaz: $size x$text', (t) async {
        phone(t, size);
        store.name = 'Ada';
        await show(t, const SetupView(), text: text);
        await tap(t, find.text('Başla'));
        for (final pick in [null, 'Ferrari', 'Charles Leclerc', 'Suzuka']) {
          if (pick != null) {
            await t.enterText(
                find.byType(CupertinoSearchTextField).hitTestable(), pick);
            await settle(t);
            await t.ensureVisible(find.text(pick).last);
            await settle(t);
            await tap(t, find.text(pick).last);
          }
          expect(t.takeException(), isNull);
          await tap(t, find.text('Devam'));
        }
        expect(find.text('Hoş Geldiniz'), findsOneWidget);
        expect(t.takeException(), isNull);
        await close(t);
      });
    }

    testWidgets('sistem geri tuşu önceki adıma döner', (t) async {
      phone(t);
      await show(t, const SetupView());
      await tap(t, find.text('Başla'));
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.text('Merhaba').hitTestable(), findsOneWidget);
      await close(t);
    });
  });

  testWidgets('çıkış basılı tutunca olur, erken bırakınca olmaz', (t) async {
    phone(t);
    await store.completeSetup(
        name: 'Ada', team: 'Ferrari', driver: 'Charles Leclerc', circuit: 'Suzuka');
    await FavoritesStore.instance.startWith(['team:Ferrari']);
    await feeds.add('https://a.com/rss');
    final p = await SharedPreferences.getInstance();
    await p.setString(FeedStore.newsCacheKey, '[]');
    await p.setStringList('search.recent', ['team:Ferrari']);
    await t.pumpWidget(const EurekaApp());
    await settle(t);
    await t.tap(find.byType(ProfileButton).hitTestable());
    await settle(t);
    final hold = find.byType(HoldToConfirmTile);
    var press = await t.startGesture(t.getCenter(hold));
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 900));
    await press.up();
    await settle(t);
    expect(store.setupDone, isTrue);
    expect(find.byType(ProfileView), findsOneWidget);

    press = await t.startGesture(t.getCenter(hold));
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(HoldToConfirmTile.holdTime);
    await t.pump(const Duration(milliseconds: 100));
    await press.up();
    for (var i = 0; i < 5; i++) {
      await settle(t);
    }
    expect(find.byType(ProfileView), findsNothing);
    expect(find.byType(SetupView), findsOneWidget);
    expect(store.name, isEmpty);
    expect(FavoritesStore.instance.keys, isEmpty);
    expect(p.containsKey(FeedStore.newsCacheKey), isFalse);
    expect(p.containsKey('search.recent'), isFalse);
    expect(feeds.contains('https://a.com/rss'), isTrue);
    await close(t);
  });

  group('dil ve akış önerisi', () {
    Future<void> toEnglish(WidgetTester t) async {
      phone(t, const Size(400, 1800));
      await show(t, const SettingsView());
      await tap(t, find.byWidgetPredicate(
          (w) => w is LanguageFlag && w.language == AppLanguage.en));
    }

    testWidgets('İngilizceye geçince uyarır ve akışı vurgular', (t) async {
      await toEnglish(t);
      expect(find.text('Your News Is in Turkish'), findsOneWidget);
      await tap(t, find.text('Choose Feed'));
      expect(find.text('Recommended for You'), findsOneWidget);
      await tap(t, find.text('Use on Home Screen'));
      expect(feeds.homeUrl, kEnglishFeed.url);
      expect(find.text('In Use on Home Screen'), findsOneWidget);
      await close(t);
    });

    testWidgets('akış zaten İngilizceyse uyarmaz', (t) async {
      await feeds.setHome(kEnglishFeed.url);
      await toEnglish(t);
      expect(find.text('Your News Is in Turkish'), findsNothing);
      await close(t);
    });
  });

  testWidgets('akış eklenir, ana ekrana alınır ve kaldırılır', (t) async {
    phone(t, const Size(360, 2600));
    await show(t, const FeedsView());
    final row = find.ancestor(
        of: find.text('NTV Spor'), matching: find.byType(FeedRow));
    await tap(t, find.descendant(of: row, matching: find.text('Ekle')));
    expect(feeds.feeds.single.title, 'NTV Spor');
    await tap(t, find.text('NTV Spor'));
    await tap(t, find.text('Ana Ekranda Kullan'));
    expect(feeds.home.title, 'NTV Spor');
    await tap(t, find.text('NTV Spor'));
    await settle(t);
    await t.binding.handlePopRoute(); // ana ekran satırı ayrı sayfa açar
    await settle(t);
    await feeds.remove(feeds.homeUrl);
    expect(feeds.homeUrl, kDefaultFeed.url);
    expect(feeds.feeds, isEmpty);
    await close(t);
  });

  testWidgets('geçersiz adres eklenmez', (t) async {
    phone(t);
    await show(t, const FeedAddressView());
    await t.enterText(find.byType(CupertinoTextField), 'deneme');
    await t.pump();
    await tap(t, find.text('Ekle'));
    expect(find.text('Geçerli bir adres girin.'), findsOneWidget);
    expect(feeds.feeds, isEmpty);
    await close(t);
  });

  testWidgets('ileri seviye ayarlar taşmadan çizilir', (t) async {
    phone(t, const Size(360, 1600));
    await show(t, const AdvancedSettingsView(), text: 1.3);
    expect(find.text('Önbelleği Temizle'), findsOneWidget);
    expect(find.text('Açılış Sekmesi'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t);
  });

  test('ana akış değişince eski haberler silinir, adı bilinmeyen eskiler', () async {
    final p = await SharedPreferences.getInstance();
    await p.setString(FeedStore.newsCacheKey, '[]');
    await feeds.setHome('https://www.ornek.com/rss');
    expect(p.containsKey(FeedStore.newsCacheKey), isFalse);
    expect(feeds.home.title, 'ornek.com');
    await feeds.load();
    expect(feeds.homeUrl, 'https://www.ornek.com/rss');
    await feeds.setHome('javascript:alert(1)');
    expect(feeds.homeUrl, 'https://www.ornek.com/rss');
    expect(kFeedCatalog.map((f) => f.url).toSet().length, kFeedCatalog.length);
    expect(SavedNewsStore.parseList(null), isEmpty);
  });

  test('RSS ve Atom ayrıştırma', () {
    final atom = RssService.parseFeed('''
<feed xmlns="http://www.w3.org/2005/Atom"><entry>
<title type="html"><![CDATA[Red Bull&#8217;s plan]]></title>
<link rel="self" href="https://a.com/self"/>
<link rel="alternate" href="https://a.com/1"/>
<published>2026-12-31T12:00:00Z</published>
<content type="html"><![CDATA[<p>Bir</p><img src="https://a.com/i.jpg"/>]]></content>
</entry><entry><title>adressiz</title></entry></feed>''').single;
    expect((atom.title, atom.link, atom.pubDate, atom.description, atom.imageUrl),
        ('Red Bull’s plan', 'https://a.com/1', '31 Ara 2026', 'Bir', 'https://a.com/i.jpg'));
    final media = RssService.parseFeed('''
<rss xmlns:media="http://search.yahoo.com/mrss/"><channel><item><title>x</title>
<link>https://a.com/2</link>
<media:content width="140" url="https://a.com/s.jpg"/>
<media:content width="700" url="https://a.com/l.jpg"/>
</item></channel></rss>''').single;
    expect(media.imageUrl, 'https://a.com/l.jpg');
    expect(RssService.feedLinkIn(
        '<link rel="alternate" type="application/rss+xml" href="/feed/?a=1&amp;b=2">',
        'https://site.com/x'), 'https://site.com/feed/?a=1&b=2');
    expect(RssService.feedLinkIn('<html></html>', 'https://site.com'), isNull);
    expect(RssService.decodeBody([
      ...'<?xml version="1.0" encoding="windows-1254"?>'.codeUnits, 0xDE, 0xFD, 0xF0,
    ]), endsWith('Şığ'));
  });
}
