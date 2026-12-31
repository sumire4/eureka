import 'dart:io' show Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/backup_service.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';

/// "Verilerimi Aktar": yedeği dışa aktarma ve geri yükleme.
/// Sistem dosya seçicisi iCloud Drive ve Google Drive'ı da gösterir.
class TransferView extends StatefulWidget {
  const TransferView({super.key});

  @override
  State<TransferView> createState() => _TransferViewState();
}

class _TransferViewState extends State<TransferView> {
  bool _busy = false;
  final _shareKey = GlobalKey();

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } on BackupException catch (e) {
      _message('Yedek Açılamadı', e.message);
    } catch (_) {
      _message('İşlem Tamamlanamadı', 'Lütfen tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String title, String text) {
    if (!mounted) return;
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final uri = await FilePicker.saveFile(
      fileName: BackupService.fileName(),
      bytes: await BackupService.export(),
      mimeType: 'application/json',
    );
    if (uri != null) {
      _message('Yedek Kaydedildi',
          'Bu dosyayı başka bir Eureka uygulamasında "Yedekten Geri Yükle" ile açabilirsiniz.');
    }
  }

  Future<void> _share() async {
    // iPad'de paylaşım balonu butonun yanında açılır.
    final box = _shareKey.currentContext?.findRenderObject() as RenderBox?;
    final origin =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    final name = BackupService.fileName();
    await SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(await BackupService.export(),
            mimeType: 'application/json', name: name),
      ],
      fileNameOverrides: [name],
      sharePositionOrigin: origin,
    ));
  }

  Future<void> _import() async {
    final file = await FilePicker.pickFile();
    if (file == null) return;
    final backup = BackupService.parse(await file.readAsBytes());
    if (!mounted) return;

    final d = backup.exportedAt;
    final date = d == null ? '' : '${d.day}.${d.month}.${d.year} tarihli yedek: ';
    final ok = await showIosGlassDialog<bool>(
      context: context,
      title: 'Yedek Geri Yüklensin mi?',
      message: '${date}profil, ayarlar, ${backup.savedNews.length} kayıtlı haber ve '
          '${backup.rssFeeds.length} RSS akışı. Profil ve ayarlarınız yedektekiyle '
          'değişir, kayıtlı haberleriniz silinmez.',
      confirmText: 'Geri Yükle',
    );
    if (ok != true) return;
    await BackupService.restore(backup);
    _message('Geri Yüklendi', 'Verileriniz bu cihaza aktarıldı.');
  }

  @override
  Widget build(BuildContext context) {
    final cloud = Platform.isIOS
        ? 'iCloud Yedekleme açıksa Eureka verileriniz cihaz yedeğinize kendiliğinden eklenir.'
        : 'Android yedeklemesi açıksa Eureka verileriniz Google hesabınıza kendiliğinden '
            'yedeklenir ve uygulamayı yeniden kurduğunuzda geri gelir.';

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Verilerimi Aktar'),
        previousPageTitle: 'Profil',
        trailing: _busy ? const CupertinoActivityIndicator() : null,
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 40),
          children: [
            IosGlassSection(
              header: 'Dışa Aktar',
              footer: 'Yedekte profiliniz, favorileriniz, ayarlarınız, kayıtlı '
                  'haberleriniz ve RSS akışlarınız bulunur. Gemini anahtarınız '
                  'güvenlik için eklenmez.',
              children: [
                IosGlassTile(
                  icon: CupertinoIcons.floppy_disk,
                  iconColor: CupertinoColors.systemBlue,
                  title: 'Yedeği Kaydet',
                  subtitle: Platform.isIOS
                      ? 'Dosyalar, iCloud Drive veya Google Drive'
                      : 'Telefon belleği veya Google Drive',
                  onTap: () => _run(_save),
                ),
                IosGlassTile(
                  key: _shareKey,
                  icon: CupertinoIcons.share,
                  iconColor: CupertinoColors.systemGreen,
                  title: 'Yedeği Paylaş',
                  subtitle: 'Başka bir cihaza veya uygulamaya gönder',
                  onTap: () => _run(_share),
                ),
              ],
            ),
            IosGlassSection(
              header: 'İçe Aktar',
              children: [
                IosGlassTile(
                  icon: CupertinoIcons.arrow_counterclockwise,
                  title: 'Yedekten Geri Yükle',
                  subtitle: 'Kaydettiğiniz Eureka yedeğini seçin',
                  onTap: () => _run(_import),
                ),
              ],
            ),
            IosGlassSection(
              header: 'Otomatik Bulut Yedeği',
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.cloud_fill,
                          color: CupertinoColors.systemBlue.resolveFrom(context)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          cloud,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.35,
                            color: CupertinoColors.secondaryLabel
                                .resolveFrom(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
