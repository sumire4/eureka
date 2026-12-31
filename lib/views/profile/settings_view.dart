import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/haptics.dart';
import '../../core/theme/accent.dart';
import '../../services/ai_settings.dart';
import '../../services/app_cache.dart';
import '../../services/profile_store.dart';
import '../../services/update_service.dart';
import '../../widgets/ios27_switch.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import 'about_views.dart';
import 'ai_key_view.dart';
import 'easter_egg_view.dart';
import 'profile_view.dart' show ValueTrailing;
import 'updater_view.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  static const _github =
      'https://github.com/${UpdateConfig.owner}/${UpdateConfig.repo}';
  final _store = ProfileStore.instance;
  final _ai = AiSettings.instance;
  InstalledVersion? _version;
  int? _cacheSize;

  @override
  void initState() {
    super.initState();
    _store.load();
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
        title: 'Önbellek Temizlensin mi?',
        message: 'İndirilen görseller silinir ve gerektiğinde yeniden yüklenir. '
            'Profiliniz ve kaydettiğiniz haberler etkilenmez.',
        confirmText: 'Temizle',
        onConfirm: () async {
          await AppCache.clear();
          await _measureCache();
        },
      );

  void _resetSettings() => showIosGlassDialog(
        context: context,
        title: 'Ayarlar Sıfırlansın mı?',
        message: 'Görünüm ve uygulama ayarları varsayılana döner. Adınız, '
            'favorileriniz ve Gemini anahtarınız korunur.',
        confirmText: 'Sıfırla',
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

  void _share() => SharePlus.instance.share(ShareParams(
      text: 'Eureka: Türkçe Formula 1 haberleri, puan durumu ve yarış '
          'analizleri\n$_github'));

  void _pickStartTab() => showCupertinoModalPopup<void>(
        context: context,
        builder: (sheet) => CupertinoActionSheet(
          title: const Text('Uygulama hangi sekmeyle açılsın?'),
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
            child: const Text('Vazgeç'),
          ),
        ),
      );

  void _setAutoUpdate(bool v) {
    _store.setAutoUpdateCheck(v);
    // Açılır açılmaz ilk denetimi yap; profil ekranındaki rozet hemen görünsün.
    if (v) UpdateStatus.instance.refresh();
  }

  void _openAiKey() => Navigator.of(context)
      .push(CupertinoPageRoute(builder: (_) => const AiKeyView()));

  /// Anahtar yoksa switch, anahtar ekranını açar; geçerli anahtar girilince
  /// özellik kendiliğinden açılır.
  void _setAi(bool v) {
    if (v && !_ai.hasKey) {
      _openAiKey();
    } else {
      _ai.setEnabled(v);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: ListenableBuilder(
        listenable: Listenable.merge([_store, _ai]),
        builder: (context, _) => CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            const CupertinoSliverNavigationBar(
              largeTitle: Text('Ayarlar'),
              previousPageTitle: 'Profil',
              border: null,
            ),

            // Görünüm (açık / koyu / otomatik)
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Görünüm',
                children: [
                  _AppearancePicker(
                    selected: _store.themeMode,
                    onChanged: _store.setThemeMode,
                  ),
                  _AccentPicker(
                    selected: _store.accent,
                    onChanged: _store.setAccent,
                  ),
                  _TextSizePicker(
                    selected: _store.textSize,
                    onChanged: _store.setTextSize,
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.square_stack_fill,
                    iconColor: CupertinoColors.systemIndigo,
                    title: 'Saydamlığı Azalt',
                    subtitle: 'Bulanık cam yerine düz zemin; pili de korur',
                    trailing: Ios27Switch(
                      value: _store.reduceTransparency,
                      onChanged: _store.setReduceTransparency,
                    ),
                  ),
                ],
              ),
            ),

            // Yapay zekâ
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Yapay Zekâ',
                footer: 'Açıkken yarış yorumu ve haber özetleri kendi Gemini '
                    'anahtarınızla üretilir. İstatistiksel yarış analizi bu '
                    'ayardan bağımsız çalışır.',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.sparkles,
                    iconColor: const Color(0xFF8E2DE2),
                    title: 'Gemini Analizleri',
                    trailing: Ios27Switch(
                      value: _ai.active,
                      onChanged: _setAi,
                    ),
                  ),
                  if (_ai.hasKey)
                    IosGlassTile(
                      icon: CupertinoIcons.lock_fill,
                      iconColor: CupertinoColors.systemGrey,
                      title: 'API Anahtarı',
                      trailing: ValueTrailing(_ai.maskedKey),
                      onTap: _openAiKey,
                    ),
                ],
              ),
            ),

            // Uygulama
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Uygulama',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.square_grid_2x2_fill,
                    iconColor: CupertinoColors.systemTeal,
                    title: 'Açılış Sekmesi',
                    trailing: ValueTrailing(_store.startTab.label),
                    onTap: _pickStartTab,
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.thermometer,
                    iconColor: CupertinoColors.systemOrange,
                    title: 'Sıcaklık Birimi',
                    trailing: CupertinoSlidingSegmentedControl<bool>(
                      groupValue: _store.fahrenheit,
                      children: const {false: Text('°C'), true: Text('°F')},
                      onValueChanged: (v) => _store.setFahrenheit(v ?? false),
                    ),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.hand_point_right_fill,
                    iconColor: CupertinoColors.systemPink,
                    title: 'Dokunsal Geri Bildirim',
                    trailing: Ios27Switch(
                      value: _store.haptics,
                      onChanged: _store.setHaptics,
                    ),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.arrow_down_circle_fill,
                    iconColor: CupertinoColors.systemGrey,
                    title: 'Yazılım Güncelleme',
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute(builder: (_) => const UpdaterView()),
                    ),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.arrow_2_circlepath,
                    iconColor: CupertinoColors.systemBlue,
                    title: 'Güncellemeleri Otomatik Denetle',
                    subtitle: 'Uygulama açılırken yeni sürümü ara',
                    trailing: Ios27Switch(
                      value: _store.autoUpdateCheck,
                      onChanged: _setAutoUpdate,
                    ),
                  ),
                ],
              ),
            ),

            // Bildirimler
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Bildirimler',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.bell_fill,
                    iconColor: CupertinoColors.systemRed,
                    title: 'Yarış Bildirimleri',
                    subtitle: 'Seans başlangıçları ve haberler',
                    trailing: Ios27Switch(
                      value: _store.raceNotifications,
                      onChanged: _store.setRaceNotifications,
                    ),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.exclamationmark_triangle_fill,
                    iconColor: CupertinoColors.systemYellow,
                    title: 'Canlı Pist Olayları',
                    subtitle: 'Kırmızı bayrak ve güvenlik aracı',
                    trailing: Ios27Switch(
                      value: _store.liveTrackEvents,
                      onChanged: _store.setLiveTrackEvents,
                    ),
                  ),
                ],
              ),
            ),

            // Depolama
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Depolama',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.trash_fill,
                    iconColor: CupertinoColors.systemGrey,
                    title: 'Önbelleği Temizle',
                    trailing: ValueTrailing(
                        _cacheSize == null ? '…' : AppCache.label(_cacheSize!)),
                    onTap: _clearCache,
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.arrow_counterclockwise,
                    iconColor: CupertinoColors.systemRed,
                    title: 'Ayarları Sıfırla',
                    onTap: _resetSettings,
                  ),
                ],
              ),
            ),

            // Açık kaynak
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Açık Kaynak',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.chevron_left_slash_chevron_right,
                    iconColor: CupertinoColors.label,
                    title: 'GitHub Sayfası',
                    subtitle: 'Kaynak kodu',
                    onTap: () => openLink(_github),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.exclamationmark_bubble_fill,
                    iconColor: CupertinoColors.systemOrange,
                    title: 'Hata Bildir veya Öner',
                    onTap: _reportIssue,
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.list_bullet,
                    iconColor: CupertinoColors.systemBlue,
                    title: 'Sürüm Notları',
                    onTap: () => openLink('$_github/releases'),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.share,
                    iconColor: CupertinoColors.systemGreen,
                    title: 'Uygulamayı Paylaş',
                    onTap: _share,
                  ),
                ],
              ),
            ),

            // Hakkında
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Hakkında',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.hand_raised_fill,
                    iconColor: CupertinoColors.systemBlue,
                    title: 'Veri ve Gizlilik',
                    onTap: () => Navigator.of(context).push(CupertinoPageRoute(
                        builder: (_) => const DataSourcesView())),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.doc_text_fill,
                    iconColor: CupertinoColors.systemGrey,
                    title: 'Açık Kaynak Lisansları',
                    onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute(builder: (_) => const LicensesView())),
                  ),
                ],
              ),
            ),

            const SliverToBoxAdapter(child: _ProjectInfo()),

            if (_version != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: BuildNumberLabel(
                    version: _version!.version,
                    build: '${_version!.build}',
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- görünüm seçici

/// iOS "Ekran ve Parlaklık" tarzı: Otomatik / Açık / Koyu önizleme kartları.
class _AppearancePicker extends StatelessWidget {
  final AppThemeMode selected;
  final ValueChanged<AppThemeMode> onChanged;

  const _AppearancePicker({required this.selected, required this.onChanged});

  static const _options = [
    (AppThemeMode.system, 'Otomatik'),
    (AppThemeMode.light, 'Açık'),
    (AppThemeMode.dark, 'Koyu'),
  ];

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (mode, label) in _options)
                Expanded(
                  child: _AppearanceOption(
                    mode: mode,
                    label: label,
                    selected: selected == mode,
                    onTap: () {
                      if (selected != mode) Haptics.selectionClick();
                      onChanged(mode);
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Otomatik, cihazınızın açık/koyu ayarını izler.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: secondary),
          ),
        ],
      ),
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  final AppThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AppearanceOption({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final idle = CupertinoColors.systemGrey3.resolveFrom(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? accentOf(context) : const Color(0x00000000),
                width: 2,
              ),
            ),
            child: _ThemePreview(mode: mode),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 6),
          Icon(
            selected
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
            size: 22,
            color: selected ? accentOf(context) : idle,
          ),
        ],
      ),
    );
  }
}

/// Vurgu rengi seçici.
class _AccentPicker extends StatelessWidget {
  final AppAccent selected;
  final ValueChanged<AppAccent> onChanged;
  const _AccentPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Vurgu Rengi',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.3)),
              ),
              Text(selected.label,
                  style: TextStyle(
                      fontSize: 15,
                      color:
                          CupertinoColors.secondaryLabel.resolveFrom(context))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final a in AppAccent.values)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: a == selected,
                    label: a.label,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (a != selected) Haptics.selectionClick();
                        onChanged(a);
                      },
                      child: SizedBox(
                        height: 40,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 32,
                            height: 32,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                width: 2,
                                color: a == selected
                                    ? a.color.resolveFrom(context)
                                    : const Color(0x00000000),
                              ),
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: a.color.resolveFrom(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Yazı boyutu; sistem ayarının üzerine eklenir.
class _TextSizePicker extends StatelessWidget {
  final AppTextSize selected;
  final ValueChanged<AppTextSize> onChanged;
  const _TextSizePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Yazı Boyutu',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.3)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<AppTextSize>(
              groupValue: selected,
              children: {
                for (final s in AppTextSize.values)
                  s: Text(s.label,
                      maxLines: 1,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(fontSize: 13)),
              },
              onValueChanged: (v) => onChanged(v ?? selected),
            ),
          ),
        ],
      ),
    );
  }
}

/// Küçük telefon ekranı önizlemesi. Otomatik: sol yarı açık, sağ yarı koyu.
class _ThemePreview extends StatelessWidget {
  final AppThemeMode mode;
  const _ThemePreview({required this.mode});

  static const double _w = 84;
  static const double _h = 118;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: SizedBox(
        width: _w,
        height: _h,
        child: switch (mode) {
          AppThemeMode.light => const _MiniScreen(dark: false),
          AppThemeMode.dark => const _MiniScreen(dark: true),
          AppThemeMode.system => Stack(
            children: [
              const Positioned.fill(child: _MiniScreen(dark: true)),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: _w / 2,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    minWidth: _w,
                    maxWidth: _w,
                    child: const _MiniScreen(dark: false),
                  ),
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

/// Profil ekranının minyatürü: başlık çizgisi + iki kart.
class _MiniScreen extends StatelessWidget {
  final bool dark;
  const _MiniScreen({required this.dark});

  @override
  Widget build(BuildContext context) {
    final bg = dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    final card = dark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);
    final line = dark ? const Color(0xFF48484A) : const Color(0xFFD1D1D6);

    Widget bar(double w, double h, Color c) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(h / 2),
      ),
    );

    Widget tile() => Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: accentOf(context),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 5),
          bar(26, 4, line),
        ],
      ),
    );

    return Container(
      color: bg,
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(34, 7, dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000)),
          const SizedBox(height: 10),
          tile(),
          const SizedBox(height: 6),
          tile(),
          const SizedBox(height: 6),
          tile(),
        ],
      ),
    );
  }
}

/// Sayfanın altındaki kısa proje tanıtımı.
class _ProjectInfo extends StatelessWidget {
  const _ProjectInfo();

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 36, 40, 0),
      child: Column(
        children: [
          Icon(CupertinoIcons.info_circle, size: 52, color: secondary),
          const SizedBox(height: 12),
          Text(
            'Project Eureka',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: CupertinoColors.label.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Türk F1 tutkunlarının haberleri, puan durumunu ve yarış '
                'analizlerini tek yerden Türkçe takip edebilmesi için '
                'geliştirilen açık kaynaklı bir uygulama.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.4, color: secondary),
          ),
        ],
      ),
    );
  }
}
