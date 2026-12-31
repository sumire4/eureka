import 'dart:io';
import '../core/lang.dart';

import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'feed_store.dart';
import 'season_stats.dart';

/// Geçici dosyalar: görseller ve indirilmiş güncelleme paketleri.
/// Profil, ayarlar ve kaydedilen haberler burada tutulmaz.
abstract final class AppCache {
  static Future<int> size() async {
    var total = 0;
    try {
      final dir = await getTemporaryDirectory();
      await for (final f in dir.list(recursive: true, followLinks: false)) {
        if (f is File) total += await f.length();
      }
    } catch (_) {}
    return total;
  }

  static Future<void> clear() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    SeasonStats.instance.clearCache();
    try {
      await DefaultCacheManager().emptyCache();
      final dir = await getTemporaryDirectory();
      await for (final f in dir.list()) {
        // Görsel klasörü yöneticinin; onu yukarıda boşalttık.
        if (f is File && f.path.endsWith('.apk')) await f.delete();
      }
    } catch (_) {}
  }

  /// Çıkışta silinen kayıtlı kopyalar: ana ekran haberleri ve son aramalar.
  static Future<void> clearSaved() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(FeedStore.newsCacheKey);
    await p.remove('search.recent');
  }

  /// 1536000 → "1,5 MB"
  static String label(int bytes) {
    if (bytes < 1024 * 100) return '0 MB';
    return '${decimalText((bytes / (1024 * 1024)).toStringAsFixed(1))} MB';
  }
}
