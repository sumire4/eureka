import 'dart:typed_data';

import 'package:flutter/cupertino.dart';

import '../../core/haptics.dart';
import '../../core/theme/accent.dart';
import '../../data/f1_grid.dart';
import '../../services/app_cache.dart';
import '../../services/favorites_store.dart';
import '../../services/profile_store.dart';
import '../../services/saved_news_store.dart';
import '../../services/update_service.dart';
import '../../widgets/floating_sheet.dart';
import '../../widgets/hold_button.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import '../news/saved_news_view.dart';
import 'about_views.dart';
import 'edit_profile_view.dart';
import 'favorite_items_view.dart';
import 'settings_view.dart';
import 'transfer_view.dart';
import 'updater_view.dart';
import '../../core/lang.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _store = ProfileStore.instance;

  final _updates = UpdateStatus.instance;
  InstalledVersion? _version;

  @override
  void initState() {
    super.initState();
    UpdateService.installedVersion().then((v) {
      if (mounted) setState(() => _version = v);
    });
  }

  void _push(Widget page) => Navigator.of(context)
      .push(CupertinoPageRoute(builder: (_) => page));

  /// iOS Ayarlar'daki "Yazılım Güncelleme" satırı: rozet + durum.
  Widget _buildUpdateTile() {
    final latest = _updates.result?.latest;
    return IosGlassTile(
      icon: CupertinoIcons.arrow_down_circle,
      title: tx('Yazılım Güncelleme', 'Software Update'),
      subtitle: tx('Eureka ${latest!.version} kullanıma hazır',
          'Eureka ${latest.version} is available'),
      trailing: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _UpdateBadge(count: 1),
          SizedBox(width: 8),
          CupertinoListTileChevron(),
        ],
      ),
      onTap: () => _push(const UpdaterView()),
    );
  }

  /// Önbellek, ad ve favoriler silinir; kurulum ekranı açılır.
  Future<void> _signOut() async {
    final root = Navigator.of(context, rootNavigator: true);
    await AppCache.clearSaved();
    // Dosyaların silinmesi uzarsa arkada sürer, çıkışı bekletmez.
    await AppCache.clear()
        .timeout(const Duration(seconds: 3), onTimeout: () {});
    await FavoritesStore.instance.clear();
    root.popUntil((r) => r.isFirst);
    await _store.signOut();
  }

  /// Ekran okuyucuda basılı tutma yerine onay penceresi çıkar.
  void _confirmSignOut() {
    showIosGlassDialog(
      context: context,
      title: tx('Çıkış Yapılsın mı?', 'Sign Out?'),
      message: tx('Adınız, fotoğrafınız, favorileriniz ve önbellek silinir; kurulum ekranı açılır.',
          'Your name, photo, favourites and cache are deleted and the setup screen opens.'),
      cancelText: tx('Vazgeç', 'Cancel'),
      confirmText: tx('Çıkış Yap', 'Sign Out'),
      isDestructive: true,
      onConfirm: _signOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
        middle: Text(tx('Hesap', 'Account')),
        trailing: CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(44, 44),
          onPressed: () => closeFloatingSheet(context),
          child: Text(tx('Bitti', 'Done'),
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: accentOf(context))),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
        listenable: Listenable.merge(
            [_store, _updates, SavedNewsStore.instance]),
        builder: (context, _) {
          final accent = teamColor(_store.favoriteTeam);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              // 1. Profil kartı ve favoriler
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: IosGlassSection(
                    children: [
                      _ProfileHeader(
                        initial: _store.initial,
                        photo: _store.photo,
                        name: _store.name,
                        subtitle: switch (_store.memberSince) {
                          final d? => tx('Üyelik tarihi: ${fullDate(d)}',
                              'Member since ${fullDate(d)}'),
                          _ => null,
                        },
                        accent: accent,
                        onTap: () => _push(const EditProfileView()),
                      ),
                      const FavoritesRows(),
                    ],
                  ),
                ),
              ),

              // 2. Yazılım güncelleme: yalnızca yeni sürüm varken
              if (_updates.hasUpdate) SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [_buildUpdateTile()],
                ),
              ),

              // 3. Menü
              SliverList.list(children: [
                IosGlassSection(
                    dividerInset: SettingsIcon.textInset, children: [
                  IosGlassTile(
                    icon: CupertinoIcons.bookmark,
                    title: tx('Kaydedilen Haberler', 'Saved News'),
                    trailing: SavedNewsStore.instance.items.isEmpty
                        ? null
                        : ValueTrailing(
                            '${SavedNewsStore.instance.items.length}'),
                    onTap: () => _push(const SavedNewsView()),
                  ),
                  IosGlassTile(
                    icon: CupertinoIcons.arrow_up_arrow_down,
                    title: tx('Verilerimi Aktar', 'Transfer My Data'),
                    onTap: () => _push(const TransferView()),
                  ),
                ]),
                IosGlassSection(children: [
                  IosGlassTile(
                    icon: CupertinoIcons.gear_alt,
                    title: tx('Ayarlar', 'Settings'),
                    onTap: () => _push(const SettingsView()),
                  ),
                ]),
                IosGlassSection(children: [
                  IosGlassTile(
                    icon: CupertinoIcons.hand_raised,
                    title: tx('Veri ve Gizlilik', 'Data & Privacy'),
                    onTap: () => _push(const DataSourcesView()),
                  ),
                ]),
                IosGlassSection(children: [
                  HoldToConfirmTile(
                    icon: CupertinoIcons.square_arrow_right,
                    title: tx('Çıkış Yap', 'Sign Out'),
                    onDone: _signOut,
                    onAccessibleTap: _confirmSignOut,
                  ),
                ]),
              ]),

              // 4. Uygulama bilgisi: boş kalan alanın dibinde
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const _ProjectInfo(),
                    if (_version case final v?)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 32, vertical: 10),
                        child: Text(
                          'Eureka ${v.version}\nBuild ${v.build}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: CupertinoColors.secondaryLabel
                                  .resolveFrom(context)),
                        ),
                      ),
                    SizedBox(
                        height: 12 + MediaQuery.paddingOf(context).bottom),
                  ],
                ),
              ),
            ],
          );
        },
      )),
    );
  }
}

/// Ana sayfadaki küçük profil düğmesi. Yeni sürüm varsa köşesinde nokta çıkar.
class ProfileButton extends StatelessWidget {
  const ProfileButton({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ProfileStore.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([store, UpdateStatus.instance]),
      builder: (context, _) => Semantics(
        container: true,
        button: true,
        label: tx('Profil', 'Profile'),
        excludeSemantics: true,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          onPressed: () {
            Haptics.lightImpact();
            showFloatingSheet(context,
                nested: true, builder: (_) => const ProfileView());
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProfileAvatar(
                initial: store.initial,
                photo: store.photo,
                accent: teamColor(store.favoriteTeam),
                size: 36,
              ),
              if (UpdateStatus.instance.hasUpdate)
                Positioned(
                  right: -1,
                  top: -1,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: AppUpdateColors.badge,
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: 1.5,
                        color: CupertinoTheme.of(context)
                            .scaffoldBackgroundColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Güncelleme rozeti için ortak renk.
class AppUpdateColors {
  static const badge = Color(0xFFE10600);
}

/// Koyu modda çok koyu bir rengi, simgenin okunabileceği kadar açar.
Color legibleColor(BuildContext context, Color c) {
  final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
  if (isDark && c.computeLuminance() < 0.08) {
    return Color.lerp(c, const Color(0xFFFFFFFF), 0.6)!;
  }
  return c;
}

/// iOS'taki kırmızı bildirim rozeti.
class _UpdateBadge extends StatelessWidget {
  final int count;
  const _UpdateBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppUpdateColors.badge,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFFFFF),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final String initial;
  final Uint8List? photo;
  final String name;
  final String? subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _ProfileHeader({
    required this.initial,
    required this.photo,
    required this.name,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      leadingSize: 60,
      leadingToTitle: 14,
      leading: ProfileAvatar(
          initial: initial, photo: photo, accent: accent, size: 60),
      title: Text(
        name.isEmpty ? tx('İsimsiz', 'No name') : name,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.4,
          color: label,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle!,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: secondary),
              ),
            ),
      trailing: const CupertinoListTileChevron(),
      onTap: onTap,
    );
  }
}

/// Profil ve düzenleme ekranında ortak kullanılan avatar.
class ProfileAvatar extends StatelessWidget {
  final String initial;

  /// Yoksa veya açılamazsa baş harf gösterilir.
  final Uint8List? photo;
  final Color accent;
  final double size;

  const ProfileAvatar({
    super.key,
    required this.initial,
    this.photo,
    required this.accent,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    final color = legibleColor(context, accent);
    final letter = Text(
      initial,
      style: TextStyle(
        fontSize: size * 0.42,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.5,
      ),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.16),
      ),
      alignment: Alignment.center,
      child: photo == null
          ? letter
          : ClipOval(
              child: Image.memory(photo!,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => Center(child: letter)),
            ),
    );
  }
}

/// "Değer  >" şeklinde sağ taraf (iOS Ayarlar satırı).
class ValueTrailing extends StatelessWidget {
  final String value;
  const ValueTrailing(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              color: CupertinoDynamicColor.resolve(
                  CupertinoColors.secondaryLabel, context),
            ),
          ),
        ),
        const SizedBox(width: 6),
        const CupertinoListTileChevron(),
      ],
    );
  }
}

/// Uygulamanın kısa tanıtımı.
class _ProjectInfo extends StatelessWidget {
  const _ProjectInfo();

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 10, 40, 0),
      child: Column(
        children: [
          Icon(CupertinoIcons.info_circle, size: 58, color: secondary),
          const SizedBox(height: 8),
          Text(
            'Project Eureka',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: CupertinoColors.label.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tx('F1 tutkunlarının haberleri, puan durumunu ve yarış '
                'analizlerini tek yerden takip edebilmesi için '
                'geliştirilen açık kaynaklı bir uygulama.',
                'An open source app made so that F1 fans can follow news, standings and race analysis in one place.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.4, color: secondary),
          ),
        ],
      ),
    );
  }
}
