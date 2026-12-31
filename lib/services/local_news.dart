import 'package:flutter/foundation.dart';

import '../models/news_model.dart';
import 'feed_store.dart';
import 'rss_service.dart';

typedef SourcedNews = ({NewsItem item, NewsFeed feed});

/// Birden çok akışı en yeniden eskiye tek listede birleştirir.
class LocalNews {
  final List<SourcedNews> items;

  /// Bu sefer yüklenemeyen akışlar.
  final List<NewsFeed> failed;
  const LocalNews(this.items, this.failed);

  /// Sık yayın yapan bir site listeyi doldurmasın.
  static const _perFeed = 30;
  static const _fresh = Duration(minutes: 5);
  static final Map<String, (DateTime, List<NewsItem>)> _cache = {};

  @visibleForTesting
  static Future<List<NewsItem>> Function(String url) fetch = RssService.fetchFeed;

  @visibleForTesting
  static void clearCache() => _cache.clear();

  /// Akışlar aynı anda indirilir; biri açılmazsa diğerleri yine gösterilir.
  static Future<LocalNews> load(List<NewsFeed> feeds,
      {bool refresh = false}) async {
    final failed = <NewsFeed>[];
    final lists = await Future.wait([
      for (final f in feeds)
        _one(f.url, refresh).then<List<SourcedNews>>(
            (items) => [for (final i in items.take(_perFeed)) (item: i, feed: f)],
            onError: (Object _) {
          failed.add(f);
          return <SourcedNews>[];
        }),
    ]);
    return LocalNews(mix(lists), failed);
  }

  static Future<List<NewsItem>> _one(String url, bool refresh) async {
    if (_cache[url] case (final time, final items)
        when !refresh && DateTime.now().difference(time) < _fresh) {
      return items;
    }
    final items = await fetch(url).timeout(const Duration(seconds: 10));
    _cache[url] = (DateTime.now(), items);
    return items;
  }

  /// Aynı ajans haberi birkaç sitede çıkabildiği için başlıklar tekilleştirilir.
  @visibleForTesting
  static List<SourcedNews> mix(List<List<SourcedNews>> lists, [DateTime? now]) {
    final limit = (now ?? DateTime.now()).toUtc();
    // Bazı siteler Türkiye saatini UTC diye yazar; ileri tarihler düzeltilir.
    DateTime time(SourcedNews n) {
      final t = n.item.published;
      if (t == null) return DateTime.utc(1970);
      if (!t.isAfter(limit)) return t;
      final local = t.subtract(const Duration(hours: 3));
      return local.isAfter(limit) ? limit : local;
    }

    final all = [
      for (final list in lists)
        for (final n in list) (news: n, time: time(n)),
    ];
    // Eşit saatlerde akış sırası korunsun.
    final order = List.generate(all.length, (i) => i)
      ..sort((a, b) {
        final c = all[b].time.compareTo(all[a].time);
        return c != 0 ? c : a - b;
      });
    final seen = <String>{};
    return [
      for (final i in order)
        if (seen.add(all[i]
            .news
            .item
            .title
            .toLowerCase()
            .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '')))
          all[i].news,
    ];
  }
}
