import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/lang.dart';
import '../../services/app_cache.dart';
import '../../services/profile_store.dart';
import '../../core/edition.dart';
import '../../services/update_service.dart';
import '../../widgets/ios27_switch.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import 'about_views.dart';
import 'profile_view.dart' show ValueTrailing;

/// Seyrek değiştirilen ayarlar.
class AdvancedSettingsView extends StatefulWidget {
  const AdvancedSettingsView({super.key});

  @override
  State<AdvancedSettingsView> createState() => _AdvancedSettingsViewState();
}

class _AdvancedSettingsViewState extends State<AdvancedSettingsView> {
  static const _github =
      'https://github.com/${UpdateConfig.owner}/${UpdateConfig.repo}';
  final _store = ProfileStore.instance;
  InstalledVersion? _version;
  int? _cacheSize;

  @override
  void initState() {
    super.initState();
    UpdateService.installedVersion().then((v) {
      if (mounted) setState(() => _version = v);
    });
    _measureCache();
  }

  Future<void> _measureCache() async {
    final size = await AppCache.size();
    if (mounted) setState(() => _cacheSize = size);
  }

  void _clearCache() => showIosGlassDialog(
        context: context,
        title: tx('Önbellek Temizlensin mi?', 'Clear Cache?'),
        message: tx('İndirilen görseller silinir ve gerektiğinde yeniden yüklenir. '
            'Profiliniz ve kaydettiğiniz haberler etkilenmez.',
            'Downloaded images are deleted and loaded again when needed. Your profile and saved news are not affected.'),
        confirmText: tx('Temizle', 'Clear'),
        onConfirm: () async {
          await AppCache.clear();
          await _measureCache();
        },
      );

  void _resetSettings() => showIosGlassDialog(
        context: context,
        title: tx('Ayarlar Sıfırlansın mı?', 'Reset Settings?'),
        message: tx('Görünüm ve uygulama ayarları varsayılana döner. Adınız, '
            'favorileriniz ve Gemini anahtarınız korunur.',
            'Appearance and app settings return to their defaults. Your name, favourites, language and Gemini key are kept.'),
        confirmText: tx('Sıfırla', 'Reset'),
        isDestructive: true,
        onConfirm: _store.resetSettings,
      );

  /// Hata bildirimi, sürüm bilgisi hazır doldurulmuş olarak GitHub'da açılır.
  void _reportIssue() {
    final info =
        'Eureka ${_version?.label ?? ''} · ${defaultTargetPlatform.name}';
    openLink(
        '$_github/issues/new?body=${Uri.encodeComponent('\n\n---\n$info')}');
  }

  static const _shareUrl = isPlayEdition ? playStoreUrl : _github;

  void _share() => SharePlus.instance.share(ShareParams(
      text: tx('Eureka: Türkçe Formula 1 haberleri, puan durumu ve yarış '
          'analizleri\n$_shareUrl',
          'Eureka: Formula 1 news, standings and race analysis\n$_shareUrl')));

  void _pickStartTab() => showCupertinoModalPopup<void>(
        context: context,
        builder: (sheet) => CupertinoActionSheet(
          title: Text(tx('Uygulama hangi sekmeyle açılsın?', 'Which tab should the app open with?')),
          actions: [
            for (final t in AppStartTab.values)
              CupertinoActionSheetAction(
                isDefaultAction: t == _store.startTab,
                onPressed: () {
                  _store.setStartTab(t);
                  Navigator.of(sheet).pop();
                },
                child: Text(t.label),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(sheet).pop(),
            child: Text(tx('Vazgeç', 'Cancel')),
          ),
        ),
      );

  void _setAutoUpdate(bool v) {
    _store.setAutoUpdateCheck(v);
    // Açılır açılmaz ilk denetimi yap; profil ekranındaki rozet hemen görünsün.
    if (v) UpdateStatus.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverNavigationBar(
              largeTitle: Text(tx('İleri Seviye', 'Advanced')),
              previousPageTitle: tx('Ayarlar', 'Settings'),
              border: null,
            ),

            SliverToBoxAdapter(
              child: IosGlassSection(
                header: tx('Uygulama', 'App'),
                children: [
                  IosGlassTile(
                    title: tx('Açılış Sekmesi', 'Start Tab'),
                    trailing: ValueTrailing(_store.startTab.label),
                    onTap: _pickStartTab,
                  ),
                  IosGlassTile(
                    title: tx('Sıcaklık Birimi', 'Temperature Unit'),
                    trailing: CupertinoSlidingSegmentedControl<bool>(
                      groupValue: _store.fahrenheit,
                      children: const {false: Text('°C'), true: Text('°F')},
                      onValueChanged: (v) => _store.setFahrenheit(v ?? false),
                    ),
                  ),
                  IosGlassTile(
                    title: tx('Saydamlığı Azalt', 'Reduce Transparency'),
                    subtitle: tx('Bulanık cam yerine düz zemin; pili de korur',
                        'Solid background instead of blurred glass; saves battery'),
                    trailing: Ios27Switch(
                      value: _store.reduceTransparency,
                      onChanged: _store.setReduceTransparency,
                    ),
                  ),
                  IosGlassTile(
                    title: tx('Dokunsal Geri Bildirim', 'Haptic Feedback'),
                    trailing: Ios27Switch(
                      value: _store.haptics,
                      onChanged: _store.setHaptics,
                    ),
                  ),
                  if (!isPlayEdition) IosGlassTile(
                    title: tx('Güncellemeleri Otomatik Denetle', 'Check for Updates Automatically'),
                    subtitle: tx('Uygulama açılırken yeni sürümü ara',
                        'Look for a new version when the app opens'),
                    trailing: Ios27Switch(
                      value: _store.autoUpdateCheck,
                      onChanged: _setAutoUpdate,
                    ),
                  ),
                ],
              ),
            ),

            // Depolama
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: tx('Depolama', 'Storage'),
                children: [
                  IosGlassTile(
                    title: tx('Önbelleği Temizle', 'Clear Cache'),
                    trailing: ValueTrailing(
                        _cacheSize == null ? '…' : AppCache.label(_cacheSize!)),
                    onTap: _clearCache,
                  ),
                  IosGlassTile(
                    title: tx('Ayarları Sıfırla', 'Reset Settings'),
                    onTap: _resetSettings,
                  ),
                ],
              ),
            ),

            // Açık kaynak
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: tx('Açık Kaynak', 'Open Source'),
                children: [
                  IosGlassTile(
                    title: tx('GitHub Sayfası', 'GitHub Page'),
                    subtitle: tx('Kaynak kodu', 'Source code'),
                    onTap: () => openLink(_github),
                  ),
                  IosGlassTile(
                    title: tx('Hata Bildir veya Öner', 'Report a Bug or Suggest'),
                    onTap: _reportIssue,
                  ),
                  if (!isPlayEdition) IosGlassTile(
                    title: tx('Sürüm Notları', 'Release Notes'),
                    onTap: () => openLink('$_github/releases'),
                  ),
                  IosGlassTile(
                    title: tx('Uygulamayı Paylaş', 'Share the App'),
                    onTap: _share,
                  ),
                  IosGlassTile(
                    title: tx('Açık Kaynak Lisansları', 'Open Source Licences'),
                    onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute(builder: (_) => const LicensesView())),
                  ),
                ],
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}
