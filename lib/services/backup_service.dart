import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/news_model.dart';
import 'profile_store.dart';
import 'saved_news_store.dart';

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
  const BackupData(this.exportedAt, this.profile, this.savedNews, this.rssFeeds);
}

/// Eureka'lar arasında veri taşıyan `.json` yedek dosyası.
/// Gemini API anahtarı güvenlik nedeniyle dosyaya yazılmaz.
class BackupService {
  static const _format = 1;
  static const _maxBytes = 5 * 1024 * 1024;
  static const rssKey = 'custom_rss_urls';

  static String fileName([DateTime? now]) =>
      'eureka-yedek-${(now ?? DateTime.now()).toIso8601String().substring(0, 10)}.json';

  static Future<Uint8List> export() async {
    final prefs = await SharedPreferences.getInstance();
    return utf8.encode(const JsonEncoder.withIndent('  ').convert({
      'app': 'eureka',
      'format': _format,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'profile': ProfileStore.instance.toBackup(),
      'savedNews': [
        for (final n in SavedNewsStore.instance.items) n.toJson(),
      ],
      'rssFeeds': prefs.getStringList(rssKey) ?? <String>[],
    }));
  }

  static BackupData parse(Uint8List bytes) {
    const invalid = BackupException('Bu dosya bir Eureka yedeği değil.');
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
      throw const BackupException(
          'Bu yedek daha yeni bir sürümle alınmış. Önce uygulamayı güncelleyin.');
    }

    final profile = root['profile'];
    final feeds = root['rssFeeds'];
    return BackupData(
      DateTime.tryParse('${root['exportedAt']}')?.toLocal(),
      profile is Map ? Map<String, dynamic>.from(profile) : {},
      SavedNewsStore.parseList(root['savedNews']),
      feeds is List ? feeds.whereType<String>().where(isWebUrl).toList() : [],
    );
  }

  /// Profil ve ayarlar yedektekiyle değişir; haberler ve RSS akışları
  /// mevcutların üzerine eklenir, hiçbir kayıt silinmez.
  static Future<void> restore(BackupData data) async {
    await ProfileStore.instance.restoreBackup(data.profile);
    await SavedNewsStore.instance.merge(data.savedNews);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(rssKey, {
      ...?prefs.getStringList(rssKey),
      ...data.rssFeeds,
    }.toList());
  }
}
