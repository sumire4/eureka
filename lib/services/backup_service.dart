import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/news_model.dart';
import 'favorites_store.dart';
import 'feed_store.dart';
import 'profile_store.dart';
import 'saved_news_store.dart';
import '../core/lang.dart';

class BackupException implements Exception {
  final String message;
  const BackupException(this.message);
  @override
  String toString() => message;
}

/// Okunmuş ve doğrulanmış yedek; kullanıcı onaylayınca uygulanır.
class BackupData {
  final DateTime? exportedAt;
  final Map<String, dynamic> profile;
  final List<NewsItem> savedNews;
  final List<String> rssFeeds;
  final List<String> favorites;

  /// Eski yedeklerde yoktur; o zaman ana ekran akışı değişmez.
  final String? homeFeed;

  /// Şehir sayfasından çıkarılmış hazır akışlar.
  final List<String> hiddenFeeds;
  const BackupData(this.exportedAt, this.profile, this.savedNews, this.rssFeeds,
      [this.favorites = const [], this.homeFeed, this.hiddenFeeds = const []]);
}

/// Eureka'lar arasında veri taşıyan `.json` yedek dosyası.
/// Gemini API anahtarı güvenlik nedeniyle dosyaya yazılmaz.
class BackupService {
  static const _format = 1;
  static const _maxBytes = 5 * 1024 * 1024;

  static String fileName([DateTime? now]) =>
      'eureka-yedek-${(now ?? DateTime.now()).toIso8601String().substring(0, 10)}.json';

  static Future<Uint8List> export() async {
    final feeds = FeedStore.instance;
    return utf8.encode(const JsonEncoder.withIndent('  ').convert({
      'app': 'eureka',
      'format': _format,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'profile': ProfileStore.instance.toBackup(),
      'savedNews': [
        for (final n in SavedNewsStore.instance.items) n.toJson(),
      ],
      'favorites': FavoritesStore.instance.keys,
      'rssFeeds': [for (final f in feeds.feeds) f.url],
      'homeFeed': feeds.homeUrl,
      'hiddenFeeds': feeds.hidden,
    }));
  }

  static BackupData parse(Uint8List bytes) {
    final invalid = BackupException(tx('Bu dosya bir Eureka yedeği değil.', 'This file is not a Eureka backup.'));
    if (bytes.length > _maxBytes) throw invalid;

    final Object? root;
    try {
      root = json.decode(utf8.decode(bytes));
    } catch (_) {
      throw invalid;
    }
    if (root is! Map || root['app'] != 'eureka' || root['format'] is! int) {
      throw invalid;
    }
    if (root['format'] > _format) {
      throw BackupException(
          tx('Bu yedek daha yeni bir sürümle alınmış. Önce uygulamayı güncelleyin.',
              'This backup was made with a newer version. Update the app first.'));
    }

    final profile = root['profile'];
    final feeds = root['rssFeeds'];
    final favorites = root['favorites'];
    final home = root['homeFeed'];
    final hidden = root['hiddenFeeds'];
    return BackupData(
      DateTime.tryParse('${root['exportedAt']}')?.toLocal(),
      profile is Map ? Map<String, dynamic>.from(profile) : {},
      SavedNewsStore.parseList(root['savedNews']),
      feeds is List ? feeds.whereType<String>().where(isWebUrl).toList() : [],
      favorites is List ? favorites.whereType<String>().toList() : [],
      home is String && isWebUrl(home) ? home : null,
      hidden is List ? hidden.whereType<String>().where(isWebUrl).toList() : [],
    );
  }

  /// Profil ve ayarlar yedektekiyle değişir; haberler, favoriler ve RSS akışları
  /// mevcutların üzerine eklenir, hiçbir kayıt silinmez.
  static Future<void> restore(BackupData data) async {
    await ProfileStore.instance.restoreBackup(data.profile);
    await SavedNewsStore.instance.merge(data.savedNews);
    await FavoritesStore.instance.addAll(data.favorites);
    await FeedStore.instance.addAll(data.rssFeeds);
    await FeedStore.instance.hideAll(data.hiddenFeeds);
    if (data.homeFeed case final url?) await FeedStore.instance.setHome(url);
  }
}
