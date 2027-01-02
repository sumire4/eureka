import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import '../core/edition.dart';
import '../core/lang.dart';

/// GitHub Releases üzerinden güncelleme kontrolü. Uygulama yalnızca yeni
/// sürümü haber verir; dosya indirmez ve kurmaz.
///
/// Yayın akışı: GitHub'da `v1.1.0` gibi bir tag ile Release oluştur.
/// Açıklama (body) sürüm notu olarak gösterilir.
class UpdateConfig {
  static const owner = 'sumire4';
  static const repo = 'eureka';

  static const releasesPage = 'https://github.com/$owner/$repo/releases/latest';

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

  ReleaseInfo({
    required this.version,
    required this.build,
    required this.name,
    required this.notes,
    required this.publishedAt,
    required this.htmlUrl,
  });

  factory ReleaseInfo.fromJson(Map<String, dynamic> j) {
    final tag = (j['tag_name'] as String? ?? '').replaceFirst(RegExp(r'^[vV]'), '');
    final parts = tag.split('+');

    return ReleaseInfo(
      version: parts.first,
      build: parts.length > 1 ? int.tryParse(parts[1]) : null,
      name: (j['name'] as String?)?.trim().isNotEmpty == true ? j['name'] : tag,
      notes: (j['body'] as String? ?? '').trim(),
      publishedAt: DateTime.tryParse(j['published_at'] as String? ?? ''),
      htmlUrl: j['html_url'] as String? ?? UpdateConfig.releasesPage,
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
    // Play sürümünü yalnızca Play Store günceller.
    if (isPlayEdition || checking) return;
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