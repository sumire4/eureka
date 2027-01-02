import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/update_service.dart';
import '../../core/lang.dart';

enum _Phase { checking, upToDate, available, noRelease, error }

///"Yazılım Güncelleme" ekranı
class UpdaterView extends StatefulWidget {
  const UpdaterView({super.key});

  @override
  State<UpdaterView> createState() => _UpdaterViewState();
}

class _UpdaterViewState extends State<UpdaterView> {
  _Phase _phase = _Phase.checking;
  InstalledVersion? _installed;
  UpdateCheckResult? _result;
  String? _error;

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
        _phase = r.hasUpdate ? _Phase.available : _Phase.upToDate;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is UpdateException
            ? e.message
            : tx('Güncellemeler denetlenemedi. İnternet bağlantınızı kontrol edin.',
                'Could not check for updates. Check your internet connection.');
        _phase = e is UpdateException && e.noRelease
            ? _Phase.noRelease
            : _Phase.error;
      });
    }
  }

  /// İndirme ve kurulum kullanıcıya bırakılır; sürümün sayfası açılır.
  Future<void> _openRelease() => launchUrl(Uri.parse(_result!.latest.htmlUrl),
      mode: LaunchMode.externalApplication);

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor:
      CupertinoColors.systemGroupedBackground.resolveFrom(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Yazılım Güncelleme', 'Software Update')),
        previousPageTitle: tx('Ayarlar', 'Settings'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 100),
          children: _content(context),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    switch (_phase) {
      case _Phase.checking:
        return const [
          Padding(
            padding: EdgeInsets.only(top: 80),
            child: CupertinoActivityIndicator(radius: 14),
          ),
        ];
      case _Phase.upToDate:
      case _Phase.noRelease:
        return [
          ..._header(context, tx('Güncelsiniz', 'You\'re Up to Date'), tick: true),
          _checkButton(),
        ];
      case _Phase.error:
        return [
          ..._header(context, tx('Kontrol edilemedi', 'Could not check'), detail: _error),
          _checkButton(),
        ];
      case _Phase.available:
        return _release(context);
    }
  }

  /// Başlık, altında küçük ve soluk sürüm numaraları.
  List<Widget> _header(BuildContext context, String title,
      {bool tick = false, String? newVersion, String? detail}) {
    final faint = TextStyle(
      fontSize: 12,
      color: CupertinoColors.tertiaryLabel.resolveFrom(context),
    );
    return [
      const SizedBox(height: 48),
      if (tick) ...[
        Icon(CupertinoIcons.checkmark_circle_fill,
            size: 56, color: CupertinoColors.systemGreen.resolveFrom(context)),
        const SizedBox(height: 16),
      ],
      Text(title,
          textAlign: TextAlign.center,
          style: _style(context, 20, weight: FontWeight.w600)),
      const SizedBox(height: 4),
      if (_installed != null)
        Text(_installed!.version, textAlign: TextAlign.center, style: faint),
      if (newVersion != null)
        Text('→ $newVersion',
            textAlign: TextAlign.center,
            style: _style(context, 13, secondary: true)),
      if (detail != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
          child: Text(detail,
              textAlign: TextAlign.center,
              style: _style(context, 13, secondary: true)),
        ),
      const SizedBox(height: 28),
    ];
  }

  Widget _checkButton() =>
      _card([_button(tx('Güncellemeleri Kontrol Edin', 'Check for Updates'), _check)]);

  List<Widget> _release(BuildContext context) {
    final r = _result!.latest;

    return [
      ..._header(context, tx('Yeni sürüm mevcut', 'New version available'), newVersion: r.version),
      _card([
        _button(tx('GitHub\'da Görüntüle', 'View on GitHub'), _openRelease),
      ]),
      if (r.notes.isNotEmpty)
        _card([
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_cleanNotes(r.notes), style: _style(context, 15)),
          ),
        ]),
    ];
  }

  Widget _card(List<Widget> children) => Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
    decoration: BoxDecoration(
      color: CupertinoColors.secondarySystemGroupedBackground
          .resolveFrom(context),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _button(String text, VoidCallback onPressed) => CupertinoButton(
    onPressed: onPressed,
    child: Text(text),
  );

  TextStyle _style(BuildContext context, double size,
      {FontWeight? weight, bool secondary = false}) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: (secondary
            ? CupertinoColors.secondaryLabel
            : CupertinoColors.label)
            .resolveFrom(context),
      );

  // ---------------------------------------------------------------- yardımcılar

  /// Markdown başlık ve kalın işaretlerini sadeleştirir; maddeleri • yapar.
  static String _cleanNotes(String md) => md
      .replaceAll('\r', '')
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
      .replaceAll('**', '')
      .trim();
}