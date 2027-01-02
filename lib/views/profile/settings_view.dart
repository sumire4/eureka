import 'package:flutter/cupertino.dart';

import '../../core/edition.dart';
import '../../core/haptics.dart';
import '../../core/theme/accent.dart';
import '../../services/ai_settings.dart';
import '../../services/feed_store.dart';
import '../../services/profile_store.dart';
import '../../services/race_notifications.dart';
import '../../widgets/notification_toggle.dart';
import '../../widgets/ios27_switch.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/language_flag.dart';
import '../../widgets/liquid_glass_list.dart';
import 'advanced_settings_view.dart';
import 'ai_key_view.dart';
import 'feeds_view.dart';
import 'profile_view.dart' show ValueTrailing;
import 'updater_view.dart';
import '../../core/lang.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _store = ProfileStore.instance;
  final _ai = AiSettings.instance;
  final _notifications = RaceNotifications.instance;
  final _feeds = FeedStore.instance;
  @override
  void initState() {
    super.initState();
    _store.load();
  }

  void _push(Widget page) =>
      Navigator.of(context).push(CupertinoPageRoute(builder: (_) => page));

  /// İngilizceye geçildiğinde ana ekran hâlâ Türkçe bir akış gösteriyorsa
  /// İngilizce olanı önerilir.
  void _setLanguage(AppLanguage v) {
    final changed = v != _store.language;
    _store.setLanguage(v);
    if (!changed ||
        v != AppLanguage.en ||
        _feeds.home.language != AppLanguage.tr) {
      return;
    }
    showIosGlassDialog(
      context: context,
      title: tx('Haber Akışı Türkçe', 'Your News Is in Turkish'),
      message: tx('Ana ekrandaki haberler Türkçe bir kaynaktan geliyor. İngilizce bir akışa geçmek ister misiniz?',
          'The news on your home screen comes from a Turkish source. Would you like to switch to an English feed?'),
      cancelText: tx('Şimdi Değil', 'Not Now'),
      confirmText: tx('Akış Seç', 'Choose Feed'),
      onConfirm: () => _push(const FeedsView(highlight: kEnglishFeed)),
    );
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
        listenable: Listenable.merge([_store, _ai, _notifications, _feeds]),
        builder: (context, _) => CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverNavigationBar(
              largeTitle: Text(tx('Ayarlar', 'Settings')),
              previousPageTitle: tx('Hesap', 'Account'),
              border: null,
            ),

            // Görünüm (açık / koyu / otomatik)
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: tx('Görünüm', 'Appearance'),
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
                ],
              ),
            ),

            // Uygulama
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: tx('Genel', 'General'),
                children: [
                  IosGlassTile(
                    title: tx('Dil', 'Language'),
                    subtitle: _store.language.label,
                    trailing: CupertinoSlidingSegmentedControl<AppLanguage>(
                      groupValue: _store.language,
                      children: {
                        for (final l in AppLanguage.values)
                          l: LanguageFlag(l),
                      },
                      onValueChanged: (v) {
                        Haptics.selectionClick();
                        _setLanguage(v ?? AppLanguage.tr);
                      },
                    ),
                  ),
                  IosGlassTile(
                    title: tx('Haber Akışları', 'News Feeds'),
                    trailing: ValueTrailing(_feeds.home.title),
                    onTap: () => _push(const FeedsView()),
                  ),
                  if (!isPlayEdition) IosGlassTile(
                    title: tx('Yazılım Güncelleme', 'Software Update'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute(builder: (_) => const UpdaterView()),
                    ),
                  ),
                ],
              ),
            ),

            // Bildirimler
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: tx('Bildirimler', 'Notifications'),
                footer: tx('Yarış haftasında en çok 3–4 bildirim gelir. Gece '
                    '23.00–08.00 arasında bildirim gönderilmez.',
                    'You get at most 3–4 notifications in a race week, and none between 23:00 and 08:00.'),
                children: [
                  IosGlassTile(
                    title: tx('Yarış Bildirimleri', 'Race Reminders'),
                    subtitle: tx('Sıralama, sprint ve yarıştan 30 dk önce',
                        '30 min before qualifying, sprint and race'),
                    trailing: Ios27Switch(
                      value: _notifications.remindersOn,
                      onChanged: (v) =>
                          toggleNotification(context, v, _store.setRaceNotifications),
                    ),
                  ),
                  IosGlassTile(
                    title: tx('Yarış Sonuçları', 'Race Results'),
                    subtitle: tx('Yarış bitince, sonucu ele vermeden', 'After the race, without spoilers'),
                    trailing: Ios27Switch(
                      value: _notifications.resultsOn,
                      onChanged: (v) =>
                          toggleNotification(context, v, _store.setResultNotifications),
                    ),
                  ),
                ],
              ),
            ),

            // Yapay zekâ
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: tx('Yapay Zekâ', 'AI'),
                footer: tx('Açıkken yarış yorumu ve haber özetleri kendi Gemini '
                    'anahtarınızla üretilir. İstatistiksel yarış analizi bu '
                    'ayardan bağımsız çalışır.',
                    'When on, race commentary and news summaries are generated with your own Gemini key. The statistical race analysis works without it.'),
                children: [
                  IosGlassTile(
                    title: tx('Gemini Analizleri', 'Gemini Analysis'),
                    trailing: Ios27Switch(
                      value: _ai.active,
                      onChanged: _setAi,
                    ),
                  ),
                  if (_ai.hasKey)
                    IosGlassTile(
                      title: tx('API Anahtarı', 'API Key'),
                      trailing: ValueTrailing(_ai.maskedKey),
                      onTap: _openAiKey,
                    ),
                ],
              ),
            ),

            SliverToBoxAdapter(
              child: IosGlassSection(
                children: [
                  IosGlassTile(
                    title: tx('İleri Seviye Ayarlar', 'Advanced Settings'),
                    onTap: () => _push(const AdvancedSettingsView()),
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

// ---------------------------------------------------------------- görünüm seçici

/// iOS "Ekran ve Parlaklık" tarzı: Otomatik / Açık / Koyu önizleme kartları.
class _AppearancePicker extends StatelessWidget {
  final AppThemeMode selected;
  final ValueChanged<AppThemeMode> onChanged;

  const _AppearancePicker({required this.selected, required this.onChanged});

  static List<(AppThemeMode, String)> get _options => [
    (AppThemeMode.system, tx('Otomatik', 'Automatic')),
    (AppThemeMode.light, tx('Açık', 'Light')),
    (AppThemeMode.dark, tx('Koyu', 'Dark')),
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
            tx('Otomatik, cihazınızın açık/koyu ayarını izler.',
                'Automatic follows your device\'s light/dark setting.'),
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
              Expanded(
                child: Text(tx('Vurgu Rengi', 'Accent Colour'),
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
          Text(tx('Yazı Boyutu', 'Text Size'),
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
