import 'dart:io' show Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/backup_service.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import '../../core/lang.dart';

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
      _message(tx('Yedek Açılamadı', 'Could Not Open Backup'), e.message);
    } catch (_) {
      _message(tx('İşlem Tamamlanamadı', 'Something Went Wrong'), tx('Lütfen tekrar deneyin.', 'Please try again.'));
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
            child: Text(tx('Tamam', 'OK')),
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
      _message(tx('Yedek Kaydedildi', 'Backup Saved'),
          tx('Bu dosyayı başka bir Eureka uygulamasında "Yedekten Geri Yükle" ile açabilirsiniz.',
              'You can open this file in another Eureka app with "Restore from Backup".'));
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
    final date = d == null ? '' : tx('${fullDate(d)} tarihli yedek: ', 'Backup from ${fullDate(d)}: ');
    final ok = await showIosGlassDialog<bool>(
      context: context,
      title: tx('Yedek Geri Yüklensin mi?', 'Restore Backup?'),
      message: tx('${date}profil, ayarlar, ${backup.savedNews.length} kayıtlı haber ve '
          '${backup.rssFeeds.length} RSS akışı. Profil ve ayarlarınız yedektekiyle '
          'değişir, kayıtlı haberleriniz silinmez.',
          '${date}profile, settings, ${backup.savedNews.length} saved stories and ${backup.rssFeeds.length} RSS feeds. Your profile and settings will be replaced; your saved news is kept.'),
      confirmText: tx('Geri Yükle', 'Restore'),
    );
    if (ok != true) return;
    await BackupService.restore(backup);
    _message(tx('Geri Yüklendi', 'Restored'), tx('Verileriniz bu cihaza aktarıldı.',
        'Your data has been moved to this device.'));
  }

  @override
  Widget build(BuildContext context) {
    final cloud = Platform.isIOS
        ? tx('iCloud Yedekleme açıksa Eureka verileriniz cihaz yedeğinize kendiliğinden eklenir.',
            'If iCloud Backup is on, your Eureka data is included in your device backup automatically.')
        : tx('Android yedeklemesi açıksa Eureka verileriniz Google hesabınıza kendiliğinden '
            'yedeklenir ve uygulamayı yeniden kurduğunuzda geri gelir.',
            'If Android backup is on, your Eureka data is backed up to your Google account and comes back when you reinstall the app.');

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Verilerimi Aktar', 'Transfer My Data')),
        previousPageTitle: tx('Hesap', 'Account'),
        trailing: _busy ? const CupertinoActivityIndicator() : null,
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 40),
          children: [
            IosGlassSection(
              header: tx('Dışa Aktar', 'Export'),
              footer: tx('Yedekte profiliniz, favorileriniz, ayarlarınız, kayıtlı '
                  'haberleriniz ve RSS akışlarınız bulunur. Gemini anahtarınız '
                  'güvenlik için eklenmez.',
                  'The backup contains your profile, favourites, settings, saved news and RSS feeds. Your Gemini key is left out for security.'),
              children: [
                IosGlassTile(
                  title: tx('Yedeği Kaydet', 'Save Backup'),
                  subtitle: Platform.isIOS
                      ? tx('Dosyalar, iCloud Drive veya Google Drive',
                          'Files, iCloud Drive or Google Drive')
                      : tx('Telefon belleği veya Google Drive', 'Phone storage or Google Drive'),
                  onTap: () => _run(_save),
                ),
                IosGlassTile(
                  key: _shareKey,
                  title: tx('Yedeği Paylaş', 'Share Backup'),
                  subtitle: tx('Başka bir cihaza veya uygulamaya gönder',
                      'Send to another device or app'),
                  onTap: () => _run(_share),
                ),
              ],
            ),
            IosGlassSection(
              header: tx('İçe Aktar', 'Import'),
              children: [
                IosGlassTile(
                  title: tx('Yedekten Geri Yükle', 'Restore from Backup'),
                  subtitle: tx('Kaydettiğiniz Eureka yedeğini seçin', 'Choose your saved Eureka backup'),
                  onTap: () => _run(_import),
                ),
              ],
            ),
            IosGlassSection(
              header: tx('Otomatik Bulut Yedeği', 'Automatic Cloud Backup'),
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
