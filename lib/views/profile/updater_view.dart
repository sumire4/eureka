import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/update_service.dart';
import '../../widgets/liquid_glass_list.dart';

enum _Phase { checking, upToDate, available, downloading, readyToInstall, error }

///"Yazılım Güncelleme" ekranı
class UpdaterView extends StatefulWidget {
  const UpdaterView({super.key});

  @override
  State<UpdaterView> createState() => _UpdaterViewState();
}

class _UpdaterViewState extends State<UpdaterView> {
  static const _red = Color(0xFFE10600);

  _Phase _phase = _Phase.checking;
  InstalledVersion? _installed;
  UpdateCheckResult? _result;
  String? _error;
  double _progress = 0;
  String? _apkPath;
  DateTime? _lastChecked;

  bool get _isAndroid => Platform.isAndroid;

  @override
  void initState() {
    super.initState();
    UpdateService.installedVersion().then((v) {
      if (mounted) setState(() => _installed = v);
    });
    _check();
  }

  Future<void> _check() async {
    setState(() {
      _phase = _Phase.checking;
      _error = null;
    });
    try {
      final r = await UpdateService.check();
      UpdateStatus.instance.record(r); // profil ekranındaki rozet de güncellensin
      if (!mounted) return;
      setState(() {
        _result = r;
        _installed = r.installed;
        _lastChecked = DateTime.now();
        _phase = r.hasUpdate ? _Phase.available : _Phase.upToDate;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is UpdateException
            ? e.message
            : 'Güncellemeler denetlenemedi. İnternet bağlantınızı kontrol edin.';
        _phase = _Phase.error;
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    final release = _result!.latest;

    // iOS uygulama içinden kurulum yapamaz → release sayfasını aç.
    if (!_isAndroid || release.apkUrl == null) {
      await launchUrl(Uri.parse(release.htmlUrl),
          mode: LaunchMode.externalApplication);
      return;
    }

    setState(() {
      _phase = _Phase.downloading;
      _progress = 0;
    });
    try {
      final path = await UpdateService.downloadApk(
        release,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _apkPath = path;
        _phase = _Phase.readyToInstall;
      });
      await _install();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is UpdateException ? e.message : 'İndirme başarısız oldu.';
        _phase = _Phase.error;
      });
    }
  }

  Future<void> _install() async {
    try {
      await UpdateService.installApk(_apkPath!);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _phase = _Phase.error;
      });
    }
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Yazılım Güncelleme'),
        previousPageTitle: 'Ayarlar',
      ),
      child: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: [
            const SizedBox(height: 12),
            IosGlassSection(
              header: 'Yüklü Sürüm',
              children: [
                _AppRow(
                  title: 'F1 App',
                  subtitle: _installed == null
                      ? 'Yükleniyor…'
                      : 'Sürüm ${_installed!.label}',
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(
                key: ValueKey(_phase),
                child: _buildPhase(context),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildPhase(BuildContext context) {
    switch (_phase) {
      case _Phase.checking:
        return const _CenterStatus(
          top: CupertinoActivityIndicator(radius: 12),
          title: 'Güncellemeler denetleniyor…',
        );

      case _Phase.upToDate:
        return _CenterStatus(
          top: const Icon(CupertinoIcons.checkmark_seal_fill,
              size: 44, color: CupertinoColors.systemGreen),
          title: 'F1 App güncel',
          subtitle: _lastChecked == null
              ? null
              : 'Son denetleme: ${_hhmm(_lastChecked!)}',
          action: CupertinoButton(
            onPressed: _check,
            child: const Text('Tekrar Denetle'),
          ),
        );

      case _Phase.error:
        return _CenterStatus(
          top: const Icon(CupertinoIcons.exclamationmark_circle_fill,
              size: 44, color: CupertinoColors.systemOrange),
          title: 'Bir sorun oluştu',
          subtitle: _error,
          action: CupertinoButton(
            onPressed: _check,
            child: const Text('Tekrar Dene'),
          ),
        );

      case _Phase.available:
      case _Phase.downloading:
      case _Phase.readyToInstall:
        return _buildRelease(context);
    }
  }

  Widget _buildRelease(BuildContext context) {
    final r = _result!.latest;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final label = CupertinoColors.label.resolveFrom(context);

    final meta = [
      if (r.apkSize != null && _isAndroid) _formatSize(r.apkSize!),
      if (r.publishedAt != null) _formatDate(r.publishedAt!),
    ].join(' · ');

    return Column(
      children: [
        IosGlassSection(
          header: 'Yeni Sürüm',
          children: [
            _AppRow(
              title: 'F1 App ${r.version}',
              subtitle: meta.isEmpty ? r.name : meta,
            ),
            if (r.notes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Text(
                  _cleanNotes(r.notes),
                  style: TextStyle(fontSize: 15, height: 1.4, color: label),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: _buildActionArea(secondary),
        ),
      ],
    );
  }

  Widget _buildActionArea(Color secondary) {
    if (_phase == _Phase.downloading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProgressBar(value: _progress, color: _red),
          const SizedBox(height: 8),
          Text(
            'İndiriliyor… %${(_progress * 100).round()}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: secondary),
          ),
        ],
      );
    }

    final hasApk = _isAndroid && _result!.latest.apkUrl != null;
    final String text;
    if (_phase == _Phase.readyToInstall) {
      text = 'Şimdi Yükle';
    } else if (hasApk) {
      text = 'İndir ve Yükle';
    } else {
      text = 'GitHub\'da Görüntüle';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CupertinoButton.filled(
          borderRadius: BorderRadius.circular(14),
          onPressed:
          _phase == _Phase.readyToInstall ? _install : _downloadAndInstall,
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        if (!_isAndroid)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'iOS\'ta güncellemeler App Store / TestFlight üzerinden yüklenir.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: secondary),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------- yardımcılar

  static String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static const _months = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  static String _formatDate(DateTime d) {
    final l = d.toLocal();
    return '${l.day} ${_months[l.month - 1]} ${l.year}';
  }

  static String _formatSize(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Markdown başlık ve kalın işaretlerini sadeleştirir; maddeleri • yapar.
  static String _cleanNotes(String md) => md
      .replaceAll('\r', '')
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
      .replaceAll('**', '')
      .trim();
}

// ---------------------------------------------------------------- parçalar

class _AppRow extends StatelessWidget {
  final String title;
  final String subtitle;
  const _AppRow({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFF2D20), Color(0xFFB00500)],
              ),
            ),
            child: const Icon(CupertinoIcons.flag_fill,
                color: Color(0xFFFFFFFF), size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterStatus extends StatelessWidget {
  final Widget top;
  final String title;
  final String? subtitle;
  final Widget? action;

  const _CenterStatus({
    required this.top,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
      child: Column(
        children: [
          top,
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.label.resolveFrom(context),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
          if (action != null) action!,
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  const _ProgressBar({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Container(
        height: 6,
        color: CupertinoColors.systemFill.resolveFrom(context),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 200),
          builder: (_, v, __) => FractionallySizedBox(
            widthFactor: v,
            child: Container(color: color),
          ),
        ),
      ),
    );
  }
}
