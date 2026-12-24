import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../services/profile_store.dart';
import '../../services/update_service.dart';
import '../../widgets/ios27_switch.dart';
import '../../widgets/liquid_glass_list.dart';
import 'updater_view.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  static const _red = Color(0xFFE10600);
  final _store = ProfileStore.instance;
  String _versionLabel = '…';

  @override
  void initState() {
    super.initState();
    _store.load();
    UpdateService.installedVersion().then((v) {
      if (mounted) setState(() => _versionLabel = v.label);
    });
  }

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
                ],
              ),
            ),

            // Uygulama
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Uygulama',
                children: [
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
                      activeColor: _red,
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
                    iconColor: _red,
                    title: 'Yarış Bildirimleri',
                    subtitle: 'Seans başlangıçları ve haberler',
                    trailing: Ios27Switch(
                      value: _store.raceNotifications,
                      activeColor: _red,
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
                      activeColor: _red,
                      onChanged: _store.setLiveTrackEvents,
                    ),
                  ),
                ],
              ),
            ),

            // Hakkında bilgisi
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Hakkında',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.info_circle_fill,
                    iconColor: CupertinoColors.systemGrey,
                    title: 'Sürüm',
                    trailing: Text(
                      _versionLabel,
                      style: TextStyle(
                        fontSize: 15,
                        color: CupertinoColors.secondaryLabel.resolveFrom(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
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
                _AppearanceOption(
                  mode: mode,
                  label: label,
                  selected: selected == mode,
                  onTap: () {
                    if (selected != mode) HapticFeedback.selectionClick();
                    onChanged(mode);
                  },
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

  static const _red = Color(0xFFE10600);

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
                color: selected ? _red : const Color(0x00000000),
                width: 2,
              ),
            ),
            child: _ThemePreview(mode: mode),
          ),
          const SizedBox(height: 8),
          Text(
            label,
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
            color: selected ? _red : idle,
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
              color: const Color(0xFFE10600),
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