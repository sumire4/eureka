import 'dart:convert';
import 'dart:ui' as ui;

import 'package:eureka/data/tr_cities.dart';
import 'package:eureka/data/local_feeds.dart';
import 'package:eureka/data/f1_circuits.dart';
import 'package:eureka/data/f1_grid.dart';
import 'package:eureka/models/news_model.dart';
import 'package:eureka/services/backup_service.dart';
import 'package:eureka/services/dashboard_service.dart';
import 'package:eureka/services/profile_photo.dart';
import 'package:eureka/services/feed_store.dart';
import 'package:eureka/services/profile_store.dart';
import 'package:eureka/services/rss_service.dart';
import 'package:eureka/services/saved_news_store.dart';
import 'package:eureka/views/news/circuit_coordinates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('şehir konumdan bulunur ve yerel akışla eşleşir', () {
    expect(trCities.length, 81);
    expect(nearestTrCity(38.68, 39.22), 'Elâzığ');
    expect(nearestTrCity(40.99, 29.03), 'İstanbul'); // Kadıköy
    expect(nearestTrCity(37.42, -122.08), isNull);
    final fallback = defaultLocalFeeds(null);
    for (final c in ['İstanbul', 'Ankara', 'İzmir', 'Elâzığ', 'Bursa', 'Antalya']) {
      expect(defaultLocalFeeds(c), isNot(fallback), reason: c);
    }
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  NewsItem news(String id) => NewsItem(
      title: 'Haber $id',
      description: 'ığüşöç',
      link: 'https://example.com/$id',
      pubDate: '1 Oca 2027');

  group('Yedek', () {
    test('dışa aktarılan dosya başka kurulumda geri yüklenir', () async {
      final store = ProfileStore.instance;
      await store.setName('Ayşe');
      await store.setDriver('Ayrton Senna');
      await store.setTeam('Team Lotus');
      await store.setCircuit('Suzuka');
      await store.setThemeMode(AppThemeMode.dark);
      await SavedNewsStore.instance.toggle(news('a'));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(FeedStore.listKey, ['https://a.com/rss']);
      await FeedStore.instance.load();
      await FeedStore.instance.setHome(kEnglishFeed.url);
      final bytes = await BackupService.export();

      // Yeni cihaz: farklı profil, kendi haberi ve akışı var.
      SharedPreferences.setMockInitialValues({
        FeedStore.listKey: ['https://b.com/rss'],
      });
      await store.setName('Başka');
      await store.setThemeMode(AppThemeMode.light);
      await SavedNewsStore.instance.load();
      await FeedStore.instance.load();
      expect(FeedStore.instance.homeUrl, kDefaultFeed.url);
      await SavedNewsStore.instance.toggle(news('b'));

      await BackupService.restore(BackupService.parse(bytes));

      expect(store.name, 'Ayşe');
      expect(store.favoriteDriver, 'Ayrton Senna');
      expect(store.favoriteCircuit, 'Suzuka');
      expect(store.themeMode, AppThemeMode.dark);
      expect(SavedNewsStore.instance.items.map((e) => e.title),
          ['Haber b', 'Haber a']);
      final p = await SharedPreferences.getInstance();
      expect(p.getStringList(FeedStore.listKey),
          ['https://b.com/rss', 'https://a.com/rss', kEnglishFeed.url]);
      expect(FeedStore.instance.homeUrl, kEnglishFeed.url);
      expect(p.getString('profile.name'), 'Ayşe');
    });

    test('API anahtarı dosyaya yazılmaz', () async {
      final text = utf8.decode(await BackupService.export()).toLowerCase();
      expect(text, isNot(contains('api')));
      expect(text, isNot(contains('gemini')));
    });

    test('yabancı, bozuk ve daha yeni dosyalar reddedilir', () {
      for (final s in [
        'merhaba',
        '[]',
        '{"app":"baska","format":1}',
        '{"app":"eureka","format":99}',
      ]) {
        expect(() => BackupService.parse(utf8.encode(s)),
            throwsA(isA<BackupException>()), reason: s);
      }
    });

    test('hatalı alanlar atlanır, web dışı adresler alınmaz', () async {
      final data = BackupService.parse(utf8.encode(json.encode({
        'app': 'eureka',
        'format': 1,
        'profile': {'profile.name': 5, 'settings.themeMode': 'yok'},
        'savedNews': [
          {'title': 'x', 'link': 'javascript:alert(1)'},
          7,
        ],
        'rssFeeds': ['file:///etc/passwd', 3, 'https://ok.com/rss'],
      })));
      expect(data.savedNews, isEmpty);
      expect(data.rssFeeds, ['https://ok.com/rss']);
      await ProfileStore.instance.setName('Kalıcı');
      await BackupService.restore(data);
      expect(ProfileStore.instance.name, 'Kalıcı');
    });
  });

  group('Sıradaki yarış', () {
    Map<String, dynamic> m(String name, String start, String end,
            {bool cancelled = false}) =>
        {
          'meeting_key': 1,
          'meeting_name': name,
          'circuit_short_name': 'Sakhir',
          'country_name': 'Bahrain',
          'date_start': start,
          'date_end': end,
          'is_cancelled': cancelled,
        };

    test('testler ve iptal edilen yarışlar atlanır', () {
      final race = DashboardService.pickNextRace([
        m('Pre-Season Testing', '2027-02-24T04:00:00+00:00', '2027-02-26T16:00:00+00:00'),
        m('İptal GP', '2027-03-05T04:00:00+00:00', '2027-03-07T16:00:00+00:00', cancelled: true),
        m('Saudi Arabian Grand Prix', '2027-03-19T13:30:00+00:00', '2027-03-21T19:00:00+00:00'),
        m('Bahrain Grand Prix', '2027-03-12T11:30:00+00:00', '2027-03-14T17:00:00+00:00'),
      ], DateTime.utc(2026, 12, 31));
      expect(race!.meetingName, 'Bahrain Grand Prix');
      expect(race.circuit!.laps, 57);
    });

    test('süren hafta sonu gösterilir, sezon bittiyse null döner', () {
      final list = [
        m('Bahrain Grand Prix', '2027-03-12T11:30:00+00:00', '2027-03-14T17:00:00+00:00'),
      ];
      final during = DashboardService.pickNextRace(list, DateTime.utc(2027, 3, 13));
      expect(during, isNotNull);
      expect(DashboardService.pickNextRace(list, DateTime.utc(2027, 4)), isNull);
    });
  });

  test('2026 ve 2027 takviminin tüm pistleri eşleşir', () {
    const expected = {
      'Melbourne': 'Avustralya', 'Shanghai': 'Çin', 'Suzuka': 'Japonya',
      'Sakhir': 'Bahreyn', 'Jeddah': 'Suudi Arabistan', 'Miami': 'ABD',
      'Montreal': 'Kanada', 'Monte Carlo': 'Monako', 'Catalunya': 'İspanya',
      'Spielberg': 'Avusturya', 'Silverstone': 'Birleşik Krallık',
      'Spa-Francorchamps': 'Belçika', 'Hungaroring': 'Macaristan',
      'Zandvoort': 'Hollanda', 'Monza': 'İtalya', 'Madring': 'İspanya',
      'Baku': 'Azerbaycan', 'Kuala Lumpur': 'Malezya', 'Singapore': 'Singapur',
      'Austin': 'ABD', 'Mexico City': 'Meksika', 'Interlagos': 'Brezilya',
      'Las Vegas': 'ABD', 'Lusail': 'Katar', 'Yas Marina Circuit': 'Abu Dabi',
      'Algarve International Circuit': 'Portekiz', 'Istanbul': 'Türkiye',
    };
    expected.forEach((name, country) {
      expect(F1Circuit.find(name)?.country, country, reason: name);
      expect(CircuitCoordinates.find(name, ''), isNotNull, reason: name);
    });
    // Yarış adı başka bir pisti işaret etse de pist adı esas alınır.
    expect(F1Circuit.find('Kuala Lumpur', 'Bahrain Grand Prix')!.name, 'Sepang');
    expect(CircuitCoordinates.find('Madring', 'Spanish Grand Prix')!.lat,
        closeTo(40.47, 0.1));
  });

  test('pilot, takım ve pist listeleri tutarlı', () {
    final teams = [...kF1Teams, ...kLegacyTeams].map((t) => t.name).toList();
    final drivers = [
      for (final t in kF1Teams) ...t.drivers,
      for (final d in kLegacyDrivers) d.name,
    ];
    final circuits = kCircuits.map((c) => c.name).toList();
    for (final list in [teams, drivers, circuits]) {
      expect(list.toSet().length, list.length, reason: 'tekrar eden kayıt');
    }
    for (final d in kLegacyDrivers) {
      expect(teams, contains(d.team), reason: d.name);
      expect(d.from <= d.to, isTrue, reason: d.name);
    }
    expect(circuits, contains(ProfileStore.instance.favoriteCircuit));
  });

  test('RSS ayrıştırma', () {
    final items = RssService.parseFeed('''
<rss><channel><item>
<title><![CDATA[Başlık "tırnak"]]></title>
<link>https://tr.motorsport.com/x/</link>
<description><![CDATA[Bir.<br>İki &amp; üç <a class='more' href='u'>Okumaya devam et</a>]]></description>
<enclosure url="https://cdn.x/y.jpg"/>
<pubDate>Thu, 31 Dec 2026 10:53:32 +0000</pubDate>
</item></channel></rss>''');
    expect(items.single.description, 'Bir.\nİki & üç');
    expect(items.single.pubDate, '31 Ara 2026');
    expect(items.single.imageUrl, 'https://cdn.x/y.jpg');
  });

  test('üyelik tarihi bir kez yazılır, çıkışta kalır, yedekten geri gelir', () async {
    final store = ProfileStore.instance;
    Future<void> join() => store.completeSetup(
        name: 'A', team: 'Ferrari', driver: 'Charles Leclerc', circuit: 'Monza');
    store.memberSince = null;
    await join();
    final first = store.memberSince!;
    expect(DateTime.now().difference(first).inMinutes, 0);
    await store.signOut();
    await join();
    expect(store.memberSince, first);

    // Eski telefondan gelen yedekteki tarih daha eskidir, o geçerli olur.
    store.memberSince = DateTime(2025, 3, 9, 12);
    final backup = BackupService.parse(await BackupService.export());
    store.memberSince = first;
    await BackupService.restore(backup);
    expect(store.memberSince, DateTime(2025, 3, 9, 12));
    final saved = (await SharedPreferences.getInstance())
        .getString('profile.memberSince')!;
    expect(DateTime.parse(saved).toLocal(), DateTime(2025, 3, 9, 12));

    // Yeni, bozuk veya ileri tarih eskisinin yerine geçmez.
    for (final bad in ['2026-01-01', 'x', '2999-01-01']) {
      await store.restoreBackup({'profile.memberSince': bad});
      expect(store.memberSince, DateTime(2025, 3, 9, 12), reason: bad);
    }
  });

  test('profil fotoğrafı kare küçültülür, yedekle taşınır, çıkışta silinir', () async {
    final store = ProfileStore.instance;
    // Sol yarısı kırmızı, sağ yarısı mavi 1200×600 fotoğraf.
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..drawRect(const ui.Rect.fromLTWH(0, 0, 600, 600),
          ui.Paint()..color = const ui.Color(0xFFFF0000))
      ..drawRect(const ui.Rect.fromLTWH(600, 0, 600, 600),
          ui.Paint()..color = const ui.Color(0xFF0000FF));
    final big = await recorder.endRecording().toImage(1200, 600);
    final png = await big.toByteData(format: ui.ImageByteFormat.png);
    final photo = await ProfilePhoto.square(png!.buffer.asUint8List());

    final out = (await (await ui.instantiateImageCodec(photo)).getNextFrame()).image;
    expect((out.width, out.height), (256, 256));
    final pixels = (await out.toByteData())!;
    int at(int x) => pixels.getUint32((128 * 256 + x) * 4);
    expect(at(10), 0xFF0000FF); // kırmızı (RGBA)
    expect(at(245), 0x0000FFFF); // mavi

    await store.setPhoto(photo);
    final backup = BackupService.parse(await BackupService.export());
    await store.signOut();
    expect(store.photo, isNull);
    expect((await SharedPreferences.getInstance()).containsKey('profile.photo'),
        isFalse);
    await BackupService.restore(backup);
    expect(store.photo, photo);
    await store.restoreBackup({'profile.photo': '%%'});
    expect(store.photo, photo);
    await store.setPhoto(null);
    expect(store.toBackup().containsKey('profile.photo'), isFalse);
  });
}
