import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../core/lang.dart';

/// GitHub Releases üzerinden güncelleme kontrolü.
///
/// Yayın akışı: GitHub'da `v1.1.0` gibi bir tag ile Release oluştur,
/// APK'yı release'e asset olarak ekle. Açıklama (body) sürüm notu olarak gösterilir.
class UpdateConfig {
  static const owner = 'sumire4';
  static const repo = 'eureka';

  static Uri get latestReleaseApi =>
      Uri.parse('https://api.github.com/repos/$owner/$repo/releases/latest');
}

class ReleaseInfo {
  final String version; // "1.1.0"
  final int? build; // tag "v1.1.0+31" ise 31
  final String name;
  final String notes;
  final DateTime? publishedAt;
  final String htmlUrl;
  final String? apkUrl;
  final int? apkSize;

  ReleaseInfo({
    required this.version,
    required this.build,
    required this.name,
    required this.notes,
    required this.publishedAt,
    required this.htmlUrl,
    required this.apkUrl,
    required this.apkSize,
  });

  factory ReleaseInfo.fromJson(Map<String, dynamic> j) {
    final tag = (j['tag_name'] as String? ?? '').replaceFirst(RegExp(r'^[vV]'), '');
    final parts = tag.split('+');

    // Önce "release" adlı APK'yı, yoksa ilk APK'yı seç.
    final assets = (j['assets'] as List? ?? []).cast<Map<String, dynamic>>();
    final apks = assets.where((a) => (a['name'] as String).toLowerCase().endsWith('.apk')).toList();
    Map<String, dynamic>? apk;
    if (apks.isNotEmpty) {
      apk = apks.firstWhere(
            (a) => (a['name'] as String).toLowerCase().contains('release'),
        orElse: () => apks.first,
      );
    }

    return ReleaseInfo(
      version: parts.first,
      build: parts.length > 1 ? int.tryParse(parts[1]) : null,
      name: (j['name'] as String?)?.trim().isNotEmpty == true ? j['name'] : tag,
      notes: (j['body'] as String? ?? '').trim(),
      publishedAt: DateTime.tryParse(j['published_at'] as String? ?? ''),
      htmlUrl: j['html_url'] as String? ?? '',
      apkUrl: apk?['browser_download_url'] as String?,
      apkSize: apk?['size'] as int?,
    );
  }
}

class InstalledVersion {
  final String version;
  final int build;
  InstalledVersion(this.version, this.build);
  String get label => '$version (Build $build)';
}

class UpdateCheckResult {
  final InstalledVersion installed;
  final ReleaseInfo latest;
  final bool hasUpdate;
  UpdateCheckResult(this.installed, this.latest, this.hasUpdate);
}

class UpdateService {
  static Future<InstalledVersion> installedVersion() async {
    final info = await PackageInfo.fromPlatform();
    return InstalledVersion(info.version, int.tryParse(info.buildNumber) ?? 0);
  }

  static Future<UpdateCheckResult> check() async {
    final installed = await installedVersion();
    final res = await http.get(
      UpdateConfig.latestReleaseApi,
      headers: {'Accept': 'application/vnd.github+json'},
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode == 404) {
      throw UpdateException(tx('Henüz yayınlanmış bir sürüm bulunamadı.',
          'No published release found yet.'),
          noRelease: true);
    }
    if (res.statusCode == 403) {
      throw UpdateException(tx('GitHub istek sınırına ulaşıldı. Biraz sonra tekrar deneyin.',
          'GitHub rate limit reached. Try again in a moment.'));
    }
    if (res.statusCode != 200) {
      throw UpdateException(tx('Sunucu hatası (${res.statusCode}).', 'Server error (${res.statusCode}).'));
    }

    final latest = ReleaseInfo.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    final cmp = compareVersions(latest.version, installed.version);
    final hasUpdate = cmp > 0 ||
        (cmp == 0 && latest.build != null && latest.build! > installed.build);
    return UpdateCheckResult(installed, latest, hasUpdate);
  }

  /// "1.10.0" > "1.9.2" doğru karşılaştırılır. Pozitif: a daha yeni.
  static int compareVersions(String a, String b) {
    List<int> parse(String s) =>
        s.split('-').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pa = parse(a), pb = parse(b);
    for (var i = 0; i < 3; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  /// APK'yı indirir, ilerlemeyi 0..1 aralığında bildirir. Dosya yolunu döner.
  static Future<String> downloadApk(
      ReleaseInfo release, {
        required void Function(double progress) onProgress,
      }) async {
    final url = release.apkUrl;
    if (url == null) throw UpdateException(tx('Bu sürümde APK dosyası yok.', 'This release has no APK file.'));

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/f1-update-${release.version}.apk');
    if (await file.exists()) await file.delete();

    final client = http.Client();
    try {
      final resp = await client.send(http.Request('GET', Uri.parse(url)));
      if (resp.statusCode != 200) {
        throw UpdateException(tx('İndirme başarısız (${resp.statusCode}).',
            'Download failed (${resp.statusCode}).'));
      }
      final total = resp.contentLength ?? release.apkSize ?? 0;
      var received = 0;
      final sink = file.openWrite();
      await for (final chunk in resp.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress(received / total);
      }
      await sink.close();
      return file.path;
    } finally {
      client.close();
    }
  }

  /// Android paket yükleyicisini açar. Kullanıcı onayı sistem tarafından istenir.
  static Future<void> installApk(String path) async {
    final r = await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
    if (r.type != ResultType.done) {
      throw UpdateException(tx('Yükleyici açılamadı: ${r.message}',
          'Could not open the installer: ${r.message}'));
    }
  }
}

class UpdateException implements Exception {
  final String message;
  final bool noRelease;
  const UpdateException(this.message, {this.noRelease = false});
  @override
  String toString() => message;
}

/// Profil ekranındaki güncelleme kartı ve rozeti için paylaşılan durum.
/// Arka planda denetler; UpdaterView de sonucunu buraya yazar, böylece
/// iki ekran aynı bilgiyi gösterir.
class UpdateStatus extends ChangeNotifier {
  UpdateStatus._();
  static final UpdateStatus instance = UpdateStatus._();

  /// GitHub anonim API sınırı saatte 60 istek; sık sık sormayalım.
  static const _minInterval = Duration(minutes: 10);

  bool checking = false;
  UpdateCheckResult? result;
  String? error;
  DateTime? lastChecked;

  bool get hasUpdate => result?.hasUpdate ?? false;

  Future<void> refresh({bool force = false}) async {
    if (checking) return;
    final last = lastChecked;
    if (!force && last != null && DateTime.now().difference(last) < _minInterval) {
      return;
    }

    checking = true;
    error = null;
    notifyListeners();
    try {
      result = await UpdateService.check();
      lastChecked = DateTime.now();
    } catch (e) {
      error = e is UpdateException
          ? e.message
          : tx('Güncellemeler denetlenemedi.', 'Could not check for updates.');
    } finally {
      checking = false;
      notifyListeners();
    }
  }

  /// UpdaterView kendi denetiminin sonucunu paylaşır.
  void record(UpdateCheckResult r) {
    result = r;
    error = null;
    lastChecked = DateTime.now();
    notifyListeners();
  }
}