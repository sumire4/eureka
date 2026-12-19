import 'package:flutter/cupertino.dart';

import '../../data/f1_grid.dart';
import '../../services/profile_store.dart';
import '../../services/update_service.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import 'edit_profile_view.dart';
import 'settings_view.dart';
import 'updater_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _store = ProfileStore.instance;

  final _updates = UpdateStatus.instance;

  @override
  void initState() {
    super.initState();
    _store.load().then((_) {
      // Ayarlardan kapatılmadıysa güncellemeyi arka planda denetle.
      if (mounted && _store.autoUpdateCheck) _updates.refresh();
    });
  }

  void _openUpdater() {
    Navigator.of(context).push(
      CupertinoPageRoute(builder: (_) => const UpdaterView()),
    );
  }

  /// iOS Ayarlar'daki "Yazılım Güncelleme" satırı: rozet + durum.
  Widget _buildUpdateTile() {
    final latest = _updates.result?.latest;
    final available = _updates.hasUpdate && latest != null;

    final Widget trailing;
    if (available) {
      trailing = const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _UpdateBadge(count: 1),
          SizedBox(width: 8),
          CupertinoListTileChevron(),
        ],
      );
    } else if (_updates.checking && _updates.result == null) {
      trailing = const CupertinoActivityIndicator();
    } else if (_updates.result != null) {
      trailing = const ValueTrailing('Güncel');
    } else if (_updates.error != null) {
      trailing = const ValueTrailing('Denetlenemedi');
    } else {
      trailing = const CupertinoListTileChevron();
    }

    return IosGlassTile(
      icon: CupertinoIcons.arrow_down_circle_fill,
      iconColor: available ? AppUpdateColors.badge : CupertinoColors.systemGrey,
      title: 'Yazılım Güncelleme',
      subtitle: available ? 'F1 App ${latest!.version} kullanıma hazır' : null,
      trailing: trailing,
      onTap: _openUpdater,
    );
  }

  void _openEdit() {
    // rootNavigator: düzenleme ekranı alt tab bar'ın da üstünde, modal olarak açılır.
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => const EditProfileView(),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      CupertinoPageRoute(builder: (_) => const SettingsView()),
    );
  }

  void _confirmSignOut() {
    showIosGlassDialog(
      context: context,
      title: 'Çıkış Yapılsın mı?',
      message: 'Hesabınızdan çıkış yapmak istediğinize emin misiniz?',
      cancelText: 'Vazgeç',
      confirmText: 'Çıkış Yap',
      isDestructive: true,
      onConfirm: () {
        // Çıkış oturum temizleme mantığı
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: ListenableBuilder(
        listenable: Listenable.merge([_store, _updates]),
        builder: (context, _) {
          final accent = teamColor(_store.favoriteTeam);
          final driverTeam = teamOfDriver(_store.favoriteDriver);
          // Koyu modda çok koyu takım renkleri (Cadillac) kaybolmasın.
          final accentTile = _legible(context, accent);
          final driverTile = _legible(context, teamColor(driverTeam ?? ''));

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverNavigationBar(
                largeTitle: const Text('Profil'),
                border: null,
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _openEdit,
                  child: const Text('Düzenle'),
                ),
              ),

              // 1. Profil kartı
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: IosGlassSection(
                    children: [
                      _ProfileHeader(
                        initial: _store.initial,
                        name: _store.name,
                        subtitle:
                        '${_store.favoriteTeam} · ${_store.favoriteDriver}',
                        accent: accent,
                        onTap: _openEdit,
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Yazılım güncelleme (iOS Ayarlar'daki gibi profil kartının hemen altında)
              SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [_buildUpdateTile()],
                ),
              ),

              // 3. Favoriler
              SliverToBoxAdapter(
                child: IosGlassSection(
                  header: 'Favoriler',
                  children: [
                    IosGlassTile(
                      icon: CupertinoIcons.flag_fill,
                      iconColor: accentTile,
                      title: 'Favori Takım',
                      trailing: ValueTrailing(_store.favoriteTeam),
                      onTap: _openEdit,
                    ),
                    IosGlassTile(
                      icon: CupertinoIcons.person_fill,
                      iconColor: driverTile,
                      title: 'Favori Pilot',
                      trailing: ValueTrailing(_store.favoriteDriver),
                      onTap: _openEdit,
                    ),
                  ],
                ),
              ),

              // 4. Uygulama
              SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [
                    IosGlassTile(
                      icon: CupertinoIcons.bookmark_fill,
                      iconColor: const Color(0xFF8E2DE2),
                      title: 'Kaydedilen Haberler',
                      trailing: const CupertinoListTileChevron(),
                      onTap: () {},
                    ),
                    IosGlassTile(
                      icon: CupertinoIcons.gear_alt_fill,
                      iconColor: CupertinoColors.systemGrey,
                      title: 'Ayarlar',
                      trailing: const CupertinoListTileChevron(),
                      onTap: _openSettings,
                    ),
                  ],
                ),
              ),

              // 5. Çıkış Yap
              SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [
                    CupertinoListTile(
                      padding: const EdgeInsets.symmetric(vertical: 14.0),
                      title: const Center(
                        child: Text(
                          'Çıkış Yap',
                          style: TextStyle(
                            color: CupertinoColors.destructiveRed,
                            fontWeight: FontWeight.w600,
                            fontSize: 16.0,
                          ),
                        ),
                      ),
                      onTap: _confirmSignOut,
                    ),
                  ],
                ),
              ),

              // Alt bar boşluğu
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
    );
  }
}

/// Güncelleme rozeti için ortak renk.
class AppUpdateColors {
  static const badge = Color(0xFFE10600);
}

/// Koyu modda çok koyu bir rengi, simgenin okunabileceği kadar açar.
Color _legible(BuildContext context, Color c) {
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
  final String name;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _ProfileHeader({
    required this.initial,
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
      leading: ProfileAvatar(initial: initial, accent: accent, size: 60),
      title: Text(
        name.isEmpty ? 'İsimsiz' : name,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          color: label,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          subtitle,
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
  final Color accent;
  final double size;

  const ProfileAvatar({
    super.key,
    required this.initial,
    required this.accent,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.95),
            Color.lerp(accent, const Color(0xFF000000), 0.35)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.30),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: const Color(0xFFFFFFFF),
          letterSpacing: -0.5,
        ),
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
