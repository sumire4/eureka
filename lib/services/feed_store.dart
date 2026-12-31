import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/lang.dart';
import '../data/local_feeds.dart';
import '../models/news_model.dart';

/// Bir haber akışı. Katalogdakilerin adı ve simgesi hazırdır; elle
/// eklenenlerde alan adı kullanılır.
class NewsFeed {
  final String url, title;

  /// Katalog açıklaması (Türkçe, İngilizce).
  final (String, String)? about;

  /// Sitenin kendi simgesi; yoksa baş harf gösterilir.
  final String? icon;

  /// Simgenin zemini.
  final int color;
  final AppLanguage? language;

  /// Formula 1 dışındaki seriler ayrı listelenir.
  final bool otherSeries;

  const NewsFeed(this.url, this.title,
      {this.about,
      this.icon,
      this.color = 0xFF5A5A60,
      this.language,
      this.otherSeries = false});

  String? get subtitle => switch (about) { (final tr, final en) => tx(tr, en), _ => null };
}

const _motorsportIcon =
    'https://cdn-1.motorsportnetwork.com/msnt/static/logo/motorsport.jpg';
const _motorsportColor = 0xFF0C131B;

const kDefaultFeed = NewsFeed(
    'https://tr.motorsport.com/rss/f1/news/', 'Motorsport.com Türkiye',
    about: ('Türkçe Formula 1 haberleri', 'Formula 1 news in Turkish'),
    icon: _motorsportIcon,
    color: _motorsportColor,
    language: AppLanguage.tr);

/// İngilizceye geçenlere önerilen akış.
const kEnglishFeed = NewsFeed(
    'https://www.motorsport.com/rss/f1/news/', 'Motorsport.com',
    about: ('Uluslararası İngilizce sürüm', 'The international English edition'),
    icon: _motorsportIcon,
    color: _motorsportColor,
    language: AppLanguage.en);

/// Önerilen akışlar. Hepsi elle denendi; simgeler sitelerin kendi adresleri.
const kFeedCatalog = [
  kDefaultFeed,
  NewsFeed('https://www.ntvspor.net/rss/kategori/formula-1', 'NTV Spor',
      about: ('Formula 1 sayfası', 'Formula 1 page, in Turkish'),
      icon: 'https://images.ntvspor.net/favicon/apple-icon-180x180.png',
      color: 0xFF3B62A3,
      language: AppLanguage.tr),
  kEnglishFeed,
  NewsFeed('https://www.autosport.com/rss/f1/news/', 'Autosport',
      about: ('İngiltere\'nin köklü yarış dergisi', 'The long-running UK racing magazine'),
      color: 0xFFD5001C,
      language: AppLanguage.en),
  NewsFeed('https://www.the-race.com/rss/', 'The Race',
      about: ('Analiz ve teknik yazılar', 'Analysis and technical stories'),
      icon: 'https://storage.ghost.io/c/dd/af/ddafbd99-2ccd-468c-b622-4b3cccf80b49/content/images/size/w256h256/2023/09/favicon.png',
      color: 0xFF000000,
      language: AppLanguage.en),
  NewsFeed('https://feeds.bbci.co.uk/sport/formula1/rss.xml', 'BBC Sport',
      about: ('Formula 1 haberleri', 'Formula 1 news'),
      icon: 'https://static.files.bbci.co.uk/core/website/assets/static/icons/touch/bbc/touch-icon-180.6bfec341fa.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.en),
  NewsFeed('https://www.skysports.com/rss/12433', 'Sky Sports F1',
      about: ('Haberler ve röportajlar', 'News and interviews'),
      icon: 'https://www.skysports.com/apple-touch-icon.png',
      color: 0xFF00266B,
      language: AppLanguage.en),
  NewsFeed('https://www.racefans.net/feed/', 'RaceFans',
      about: ('Bağımsız haber ve istatistik', 'Independent news and statistics'),
      icon: 'https://www.racefans.net/apple-touch-icon.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.en),
  NewsFeed('https://www.planetf1.com/feed', 'PlanetF1',
      about: ('Gün boyu F1 haberleri', 'F1 news throughout the day'),
      icon: 'https://www.planetf1.com/content/themes/planet2/img/icons/apple-touch-icon.png',
      color: 0xFF27272C,
      language: AppLanguage.en),
  NewsFeed('https://racingnews365.com/feed/news.xml', 'RacingNews365',
      about: ('Padoktan haberler', 'News from the paddock'),
      icon: 'https://cdn.racingnews365.com/production/origin/images/favicons/apple-touch-icon.png',
      color: 0xFF27272C,
      language: AppLanguage.en),
  NewsFeed('https://www.gpfans.com/en/rss.xml', 'GPFans',
      about: ('Haberler ve söylentiler', 'News and rumours'),
      icon: 'https://www.gpfans.com/images/favicon/2024/2/apple-touch-icon.png',
      color: 0xFF000000,
      language: AppLanguage.en),
  NewsFeed('https://www.crash.net/rss/f1', 'Crash.net',
      about: ('Formula 1 haberleri', 'Formula 1 news'),
      icon: 'https://www.crash.net/themes/custom/crash_theme/images/icons/apple-touch-icon-180.png',
      color: 0xFFFFFFFF,
      language: AppLanguage.en),
  NewsFeed('https://www.theguardian.com/sport/formulaone/rss', 'The Guardian',
      about: ('Köşe yazıları ve yarış haberleri', 'Opinion and race reports'),
      icon: 'https://assets.guim.co.uk/static/frontend/icons/homescreen/apple-touch-icon-240.png',
      color: 0xFF052962,
      language: AppLanguage.en),
  NewsFeed('https://tr.motorsport.com/rss/motogp/news/', 'Motorsport.com MotoGP',
      about: ('Türkçe MotoGP haberleri', 'MotoGP news in Turkish'),
      icon: _motorsportIcon,
      color: _motorsportColor,
      language: AppLanguage.tr,
      otherSeries: true),
  NewsFeed('https://tr.motorsport.com/rss/wrc/news/', 'Motorsport.com WRC',
      about: ('Türkçe ralli haberleri', 'Rally news in Turkish'),
      icon: _motorsportIcon,
      color: _motorsportColor,
      language: AppLanguage.tr,
      otherSeries: true),
  NewsFeed('https://www.motorsport.com/rss/motogp/news/', 'Motorsport.com MotoGP',
      about: ('İngilizce MotoGP haberleri', 'MotoGP news in English'),
      icon: _motorsportIcon,
      color: _motorsportColor,
      language: AppLanguage.en,
      otherSeries: true),
  NewsFeed('https://www.motorsport.com/rss/wrc/news/', 'Motorsport.com WRC',
      about: ('İngilizce ralli haberleri', 'Rally news in English'),
      icon: _motorsportIcon,
      color: _motorsportColor,
      language: AppLanguage.en,
      otherSeries: true),
  NewsFeed('https://www.motorsportweek.com/feed/', 'Motorsport Week',
      about: ('F1, WEC, IndyCar ve daha fazlası', 'F1, WEC, IndyCar and more'),
      icon: 'https://www.motorsportweek.com/wp-content/uploads/2019/12/cropped-favicon-1-192x192.png',
      color: 0xFFB90000,
      language: AppLanguage.en,
      otherSeries: true),
];

/// Ana ekranın akışı ve kullanıcının eklediği akışlar.
class FeedStore extends ChangeNotifier {
  FeedStore._();
  static final FeedStore instance = FeedStore._();

  static const listKey = 'custom_rss_urls';
  static const _homeKey = 'news.homeFeed';
  static const _hiddenKey = 'news.hiddenLocalFeeds';

  /// Ana ekran haberlerinin çevrimdışı kopyası.
  static const newsCacheKey = 'cache.news';

  List<String> _urls = [];
  String _home = kDefaultFeed.url;

  /// Şehir sayfasından çıkarılan hazır akışlar.
  Set<String> _hidden = {};

  String get homeUrl => _home;
  NewsFeed get home => describe(_home);

  /// Eklenen akışlar, ekleme sırasıyla.
  List<NewsFeed> get feeds => [for (final u in _urls) describe(u)];

  bool contains(String url) => _urls.contains(url);

  List<String> get hidden => _hidden.toList();

  /// Şehir sayfasında karışık gösterilen akışlar: şehrin hazır kaynakları ve
  /// eklenenler. Ana ekranda zaten görünen akış burada tekrarlanmaz.
  List<NewsFeed> localFeeds(String? city) => {
        for (final f in defaultLocalFeeds(city))
          if (!_hidden.contains(f.url)) f.url: f,
        for (final f in feeds) f.url: f,
      }.values.where((f) => f.url != _home).toList();

  Future<void> addLocal(String url, String? city) async {
    if (_hidden.remove(url)) await _saveHidden();
    if (!defaultLocalFeeds(city).any((f) => f.url == url)) await add(url);
  }

  Future<void> removeLocal(String url, String? city) async {
    if (defaultLocalFeeds(city).any((f) => f.url == url)) {
      _hidden.add(url);
      await _saveHidden();
    }
    if (contains(url)) await remove(url);
  }

  Future<void> hideAll(Iterable<String> urls) {
    _hidden = {..._hidden, ...urls};
    return _saveHidden();
  }

  Future<void> _saveHidden() async {
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setStringList(_hiddenKey, hidden);
  }

  static NewsFeed describe(String url) {
    for (final f in [
      ...kFeedCatalog,
      ...kGeneralFeeds,
      for (final city in kCityFeeds.values) ...city,
    ]) {
      if (f.url == url) return f;
    }
    final host = (Uri.tryParse(url)?.host ?? url).replaceFirst('www.', '');
    return NewsFeed(url, host, icon: 'https://$host/apple-touch-icon.png');
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _urls = p.getStringList(listKey)?.toList() ?? [];
    _hidden = p.getStringList(_hiddenKey)?.toSet() ?? {};
    final home = p.getString(_homeKey);
    _home = home != null && isWebUrl(home) ? home : kDefaultFeed.url;
    notifyListeners();
  }

  Future<void> add(String url) => addAll([url]);

  Future<void> addAll(Iterable<String> urls) async {
    _urls = {..._urls, ...urls}.toList();
    if (urls.any(_hidden.contains)) {
      _hidden.removeAll(urls);
      await _saveHidden();
    }
    return _saveList();
  }

  /// Ana ekranda kullanılan akış silinirse varsayılana dönülür.
  Future<void> remove(String url) async {
    _urls.remove(url);
    await _saveList();
    if (url == _home) await setHome(kDefaultFeed.url);
  }

  Future<void> setHome(String url) async {
    if (!isWebUrl(url)) return;
    if (url != kDefaultFeed.url && !contains(url)) await add(url);
    if (url == _home) return;
    _home = url;
    final p = await SharedPreferences.getInstance();
    // Eski akışın haberleri yenisinin yerine görünmesin.
    await p.remove(newsCacheKey);
    await p.setString(_homeKey, url);
    notifyListeners();
  }

  Future<void> _saveList() async {
    notifyListeners();
    await (await SharedPreferences.getInstance()).setStringList(listKey, _urls);
  }
}
