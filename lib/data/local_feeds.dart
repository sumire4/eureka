import '../core/lang.dart';
import '../services/feed_store.dart';

/// Şehir gazeteleri; il adları [trCities] ile aynıdır. Hepsi elle denendi,
/// simgeler sitelerin kendi adresleridir.
final Map<String, List<NewsFeed>> kCityFeeds = {
  for (final e in _cities.entries)
    e.key: [
      for (final f in e.value)
        NewsFeed(f.url, f.title,
            about: ('${e.key} haberleri', 'News from ${e.key}, in Turkish'),
            icon: f.icon,
            color: f.color,
            language: AppLanguage.tr),
    ],
};

/// Şehirden bağımsız haber kaynakları.
const kGeneralFeeds = [
  NewsFeed('https://www.trthaber.com/gundem_articles.rss', 'TRT Haber',
      about: ('Gündem haberleri', 'Headlines, in Turkish'),
      icon: 'https://trthaberstatic.cdn.wp.trt.com.tr/static/images/trt-haber-kare-logo-192x192.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://www.aa.com.tr/tr/rss/default?cat=guncel', 'Anadolu Ajansı',
      about: ('Son gelişmeler', 'Latest news, in Turkish'),
      color: 0xFF00558C,
      language: AppLanguage.tr),
  NewsFeed('https://www.ntv.com.tr/turkiye.rss', 'NTV',
      about: ('Türkiye haberleri', 'News from Türkiye, in Turkish'),
      icon: 'https://images.ntv.com.tr/images/apple-touch-icon.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://www.haberturk.com/rss', 'Habertürk',
      about: ('Günün haberleri', 'News of the day, in Turkish'),
      icon: 'https://www.haberturk.com/images/common/manifest/180x180.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://www.hurriyet.com.tr/rss/anasayfa', 'Hürriyet',
      about: ('Günün haberleri', 'News of the day, in Turkish'),
      icon: 'https://www.hurriyet.com.tr/apple-touch-icon.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://www.sozcu.com.tr/feeds-rss-category-sozcu', 'Sözcü',
      about: ('Gündem ve köşe yazıları', 'News and opinion, in Turkish'),
      icon: 'https://www.sozcu.com.tr/static/web/assets/favicon.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://www.cumhuriyet.com.tr/rss', 'Cumhuriyet',
      about: ('Son dakika haberleri', 'Breaking news, in Turkish'),
      icon: 'https://media.cumhuriyet.com.tr/assets/images/icons/cumhuriyet-152px.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://feeds.bbci.co.uk/turkce/rss.xml', 'BBC News Türkçe',
      about: ('Dünya ve Türkiye', 'World and Türkiye, in Turkish'),
      icon: 'https://static.files.bbci.co.uk/ws/simorgh-assets/public/turkce/images/icons/icon-192x192.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://rss.dw.com/rdf/rss-tur-all', 'DW Türkçe',
      about: ("Almanya'dan Türkçe haberler", 'News from Germany, in Turkish'),
      icon: 'https://www.dw.com/images/icons/favicon-180x180.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://tr.euronews.com/rss', 'Euronews Türkçe',
      about: ('Avrupa ve dünya', 'Europe and the world, in Turkish'),
      icon: 'https://tr.euronews.com/apple-touch-icon-precomposed.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.tr),
  NewsFeed('https://www.dailysabah.com/rssfeed/turkey', 'Daily Sabah',
      about: ('Türkiye haberleri, İngilizce', 'News from Türkiye'),
      icon: 'https://idsb.tmgrup.com.tr/ly/theme_dailysabah/images/favicon-180.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.en),
  NewsFeed('https://bianet.org/rss/english', 'bianet English',
      about: ('Bağımsız haberler, İngilizce', 'Independent news from Türkiye'),
      icon: 'https://bianet.org/favicon.ico',
      color: 0xFFFFFFFF,
      language: AppLanguage.en),
];

/// Şehrin hazır akışları; kaynağı olmayan illerde ve yurt dışında genel haber.
List<NewsFeed> defaultLocalFeeds(String? city) =>
    kCityFeeds[city] ??
    (isEnglish
        ? [for (final f in kGeneralFeeds) if (f.title == 'Daily Sabah') f]
        : kGeneralFeeds.take(2).toList());

class _Local {
  final String url, title;
  final String? icon;
  final int color;
  const _Local(this.url, this.title, {this.icon, this.color = 0xFFFFFFFF});
}

const _cities = {
  'Adana': [
    _Local('https://www.5ocakgazetesi.com/rss', '5 Ocak Gazetesi',
        icon: 'https://5ocakgazetesicom.teimg.com/5ocakgazetesi-com/uploads/2025/04/fav-3.png'),
  ],
  'Afyonkarahisar': [
    _Local('https://www.kocatepegazetesi.com/rss', 'Kocatepe Gazetesi',
        icon: 'https://s.kocatepegazetesi.com/dosya/logo/afyon-kocatepe-gazetesi-favicon.png'),
  ],
  'Ankara': [
    _Local('https://www.24saatgazetesi.com/rss', '24 Saat Gazetesi',
        icon: 'https://24saatgazetesicom.teimg.com/24saatgazetesi-com/uploads/2023/10/favicon.ico'),
    _Local('https://www.baskentgazete.com.tr/rss', 'Başkent Gazetesi',
        icon: 'https://baskentgazetecomtr.teimg.com/baskentgazete-com-tr/uploads/2025/05/adsiz-tasarim-9.png'),
    _Local('https://sonsoz.com.tr/rss', 'Ankara Sonsöz',
        icon: 'https://sonsozcomtr.teimg.com/sonsoz-com-tr/uploads/2025/03/favicon-3.png'),
  ],
  'Antalya': [
    _Local('https://www.antalyakorfez.com/rss', 'Antalya Körfez',
        icon: 'https://antalyakorfezcom.teimg.com/antalyakorfez-com/uploads/2024/01/favicon.ico'),
    _Local('https://www.antalyaekspres.com.tr/rss', 'Antalya Ekspres',
        icon: 'https://antalyaeksprescomtr.teimg.com/antalyaekspres-com-tr/uploads/2023/04/zaferrr.gif'),
  ],
  'Aydın': [
    _Local('https://www.sesgazetesi.com.tr/rss', 'Ses Gazetesi',
        icon: 'https://sesgazetesicomtr.teimg.com/sesgazetesi-com-tr/uploads/2024/03/favicon-32x32-1.png'),
  ],
  'Balıkesir': [
    _Local('https://www.balikesir24saat.com/feed', 'Balıkesir 24 Saat',
        icon: 'https://www.balikesir24saat.com/wp-content/uploads/2024/09/cropped-balikesir-24-saat-mavi-logo-192x192.jpg'),
  ],
  'Batman': [
    _Local('https://www.batmansonsoz.com/xml/rss.php', 'Batman Sonsöz',
        icon: 'https://www.batmansonsoz.com/apple-touch-icon.png'),
  ],
  'Bingöl': [
    _Local('https://www.bingolonline.com/rss/', 'Bingöl Online',
        icon: 'https://www.bingolonline.com/image/fav.png'),
  ],
  'Bolu': [
    _Local('https://www.bolugundem.com/rss', 'Bolu Gündem',
        icon: 'https://www.bolugundem.com/sites/1212/uploads/2022/09/03/favicon.ico'),
  ],
  'Bursa': [
    _Local('https://www.bursahakimiyet.com.tr/rss', 'Bursa Hakimiyet',
        icon: 'https://www.bursahakimiyet.com.tr/static/2025/01/07/bnrttrenm-1736258440-284-x80.jpeg'),
    _Local('https://www.yenidonem.com.tr/rss', 'Yeni Dönem',
        icon: 'https://www.yenidonem.com.tr/static//2024/04/28/ydlogo-1659348140-32.jpg'),
  ],
  'Çorum': [
    _Local('https://corumhaber.net/rss', 'Çorum Haber',
        icon: 'https://corumhabernet.teimg.com/corumhaber-net/uploads/2023/07/reklam/logo-001.png'),
  ],
  'Denizli': [
    _Local('https://www.denizlihaber.com/feed/', 'Denizli Haber',
        icon: 'https://www.denizlihaber.com/medya/2025/09/cropped-favicon-192x192.png'),
  ],
  'Diyarbakır': [
    _Local('https://www.tigrishaber.com/service/rss.php', 'Tigris Haber',
        icon: 'https://www.tigrishaber.com/assets/favicon/apple-touch-icon.png'),
  ],
  'Edirne': [
    _Local('https://hudutgazetesi.com/feed/', 'Hudut Gazetesi',
        icon: 'https://hudutgazetesi.com/wp-content/uploads/2023/11/cropped-hudut-gazetesi-logo.png'),
  ],
  'Elâzığ': [
    _Local('https://www.gunisigigazetesi.net/rss.xml', 'Günışığı Gazetesi',
        icon: 'https://www.gunisigigazetesi.net/sites/1282/uploads/2026/04/13/favicon.ico'),
    _Local('https://www.elazighakimiyethaber.com/rss/', 'Elazığ Hakimiyet',
        icon: 'https://s.elazighakimiyethaber.com/dosya/logo/elazig-hakimiyet-gazetesi-favicon.png'),
    _Local('https://www.elazigfirat.com/rss', 'Elazığ Fırat',
        icon: 'https://www.elazigfirat.com/sites/1575/uploads/2024/03/01/favicon.ico'),
  ],
  'Erzurum': [
    _Local('https://www.pusulagazetesi.com.tr/rss', 'Pusula Gazetesi',
        icon: 'https://pusulagazetesicomtr.teimg.com/pusulagazetesi-com-tr/uploads/2023/01/son-dakika/pusula-logo.jpg'),
  ],
  'Eskişehir': [
    _Local('https://www.eskisehir.net/rss', 'Eskişehir.net',
        icon: 'https://eskisehirnet.teimg.com/eskisehir-net/uploads/2022/12/color.png'),
    _Local('https://www.sehirgazetesi.com.tr/rss', 'Şehir Gazetesi',
        icon: 'https://sehirgazetesicomtr.teimg.com/sehirgazetesi-com-tr/uploads/2023/03/dsfsdf.png'),
  ],
  'Gaziantep': [
    _Local('https://www.gaziantep27.net/rss', 'Gaziantep27',
        icon: 'https://gaziantep27net.teimg.com/gaziantep27-net/uploads/2023/12/g27.png'),
  ],
  'Hatay': [
    _Local('https://antakyagazetesi.com/feed/', 'Antakya Gazetesi',
        icon: 'https://antakyagazetesi.com/wp-content/uploads/2024/08/Adsiz-tasarim-6-480x480.png'),
  ],
  'Isparta': [
    _Local('https://www.gazete32.com.tr/feed/', 'Gazete 32',
        icon: 'https://www.gazete32.com.tr/wp-content/uploads/2024/02/favson.png'),
  ],
  'İstanbul': [
    _Local('https://www.istanbulgazetesi.com.tr/rss', 'İstanbul Gazetesi',
        icon: 'https://istanbulgazetesicomtr.teimg.com/istanbulgazetesi-com-tr/uploads/2026/01/logo1.jpg'),
  ],
  'İzmir': [
    _Local('https://www.yeniasir.com.tr/rss/anasayfa.xml', 'Yeni Asır',
        icon: 'https://iysr.tmgrup.com.tr/site/v2/i/yeniasir_180x180.png'),
    _Local('https://www.gazeteyenigun.com.tr/rss', 'Gazete Yenigün',
        icon: 'https://www.gazeteyenigun.com.tr/sites/1475/uploads/2023/10/16/favicon.ico'),
    _Local('https://www.egedesonsoz.com/rss', "Ege'de Son Söz",
        icon: 'https://egedesonsozcom.teimg.com/egedesonsoz-com/uploads/2024/11/favicon-2.ico'),
  ],
  'Kahramanmaraş': [
    _Local('https://www.marasgundem.com.tr/service/rss.php', 'Maraş Gündem',
        icon: 'https://www.marasgundem.com.tr/apple-touch-icon.png'),
  ],
  'Kayseri': [
    _Local('https://www.kayserihaber.com.tr/rss', 'Kayseri Haber',
        icon: 'https://kayserihabercomtr.teimg.com/kayserihaber-com-tr/uploads/2026/09/logo-kayserihaber.webp'),
    _Local('https://www.kayseriolay.com/rss', 'Kayseri Olay',
        icon: 'https://s.kayseriolay.com/dosya/logo/kayseri-olay-gazetesi-favicon.png'),
  ],
  'Kocaeli': [
    _Local('https://www.kocaeligazetesi.com.tr/rss', 'Kocaeli Gazetesi',
        icon: 'https://www.kocaeligazetesi.com.tr/sites/77/uploads/2018/04/09/favicon.ico'),
    _Local('https://www.ozgurkocaeli.com.tr/rss', 'Özgür Kocaeli',
        icon: 'https://www.ozgurkocaeli.com.tr/sites/535/uploads/2020/06/19/favicon.ico'),
  ],
  'Konya': [
    _Local('https://www.yenimeram.com.tr/rss', 'Yeni Meram',
        icon: 'https://s.yenimeram.com.tr/dosya/logo/yeni-meram-com-tr-favicon.png'),
    _Local('https://www.konhaber.com/rss/', 'Konhaber',
        icon: 'https://www.konhaber.com/images/favicon/favicon.ico'),
  ],
  'Kütahya': [
    _Local('https://www.kutahyaninsesi.com/rss', "Kütahya'nın Sesi",
        icon: 'https://www.kutahyaninsesi.com/sites/1410/uploads/2023/06/09/favicon.ico'),
  ],
  'Malatya': [
    _Local('https://malatyahaber.com/rss', 'Malatya Haber',
        icon: 'https://malatyahabercom.teimg.com/malatyahaber-com/uploads/2026/09/favicon2.png'),
    _Local('https://malatyasonsoz.com.tr/rss', 'Malatya Sonsöz',
        icon: 'https://malatyasonsoz.com.tr/sites/1428/uploads/2023/07/10/favicon.ico'),
  ],
  'Manisa': [
    _Local('https://www.manisahaberleri.com/rss', 'Manisa Haberleri',
        icon: 'https://manisahaberlericom.teimg.com/manisahaberleri-com/uploads/2023/03/logo2-1.png'),
  ],
  'Mardin': [
    _Local('https://mardinhaber.com.tr/rss', 'Mardin Haber',
        icon: 'https://mardinhaber.com.tr/sites/1105/uploads/2022/03/09/favicon.ico'),
  ],
  'Mersin': [
    _Local('https://www.mersinportal.com/rss', 'Mersin Portal',
        icon: 'https://mersinportalcom.teimg.com/mersinportal-com/uploads/2025/07/favicon-1.png'),
  ],
  'Muğla': [
    _Local('https://www.hamlegazetesi.com.tr/rss', 'Hamle Gazetesi',
        icon: 'https://hamlegazetesicomtr.teimg.com/hamlegazetesi-com-tr/uploads/2026/01/favicon-4.ico'),
    _Local('https://www.muglagazetesi.com.tr/service/rss.php', 'Muğla Gazetesi', color: 0xFFC8102E),
  ],
  'Ordu': [
    _Local('https://www.orduolay.com/rss', 'Ordu Olay',
        icon: 'https://www.orduolay.com/sites/1369/uploads/2023/04/11/favicon.ico'),
  ],
  'Sakarya': [
    _Local('https://www.sakaryayenihaber.com/rss', 'Sakarya Yeni Haber',
        icon: 'https://www.sakaryayenihaber.com/sites/838/uploads/2021/03/18/favicon.ico'),
  ],
  'Samsun': [
    _Local('https://www.samsungazetesi.com/rss', 'Samsun Gazetesi',
        icon: 'https://samsungazetesicom.teimg.com/samsungazetesi-com/uploads/2024/06/samsungazetesi-logo-2.webp'),
  ],
  'Sivas': [
    _Local('https://www.bizimsivas.com.tr/rss', 'Bizim Sivas',
        icon: 'https://bizimsivascomtr.teimg.com/bizimsivas-com-tr/uploads/2026/03/bizimsivas-favicon.ico'),
    _Local('https://www.sivasirade.com/service/rss.php', 'Sivas İrade',
        icon: 'https://www.sivasirade.com/assets/favicon/apple-touch-icon.png'),
  ],
  'Şanlıurfa': [
    _Local('https://www.urfanatik.com/rss', 'Urfanatik',
        icon: 'https://urfanatikcom.teimg.com/urfanatik-com/uploads/2024/10/fav.ico'),
  ],
  'Tekirdağ': [
    _Local('https://www.tekirdaghaber.com/rss', 'Tekirdağ Haber', color: 0xFF1D4E89),
  ],
  'Tokat': [
    _Local('https://www.tokathaber.com.tr/rss', 'Tokat Haber',
        icon: 'https://tokathabercomtr.teimg.com/tokathaber-com-tr/uploads/2025/03/tokathaber-logojpg-kare.jpg'),
  ],
  'Trabzon': [
    _Local('https://www.gunebakis.com.tr/rss', 'Günebakış',
        icon: 'https://www.gunebakis.com.tr/sites/1262/uploads/2022/12/04/favicon.ico'),
    _Local('https://www.takagazete.com.tr/rss', 'Taka Gazete',
        icon: 'https://takagazetecomtr.teimg.com/takagazete-com-tr/uploads/2023/06/fav1.jpeg'),
  ],
  'Van': [
    _Local('https://www.vansesigazetesi.com/rss', 'Vansesi Gazetesi',
        icon: 'https://s.vansesigazetesi.com/dosya/logo/van-sesi-gazetesi-favicon.png'),
    _Local('https://www.sehrivangazetesi.com/rss', 'Şehrivan Gazetesi',
        icon: 'https://sehrivangazetesicom.teimg.com/sehrivangazetesi-com/uploads/2026/11/site-logo.png'),
  ],
  'Zonguldak': [
    _Local('https://www.halkinsesi.com.tr/rss', 'Halkın Sesi',
        icon: 'https://halkinsesicomtr.teimg.com/halkinsesi-com-tr/uploads/2024/08/20131102-436283-1.webp'),
  ],
};
