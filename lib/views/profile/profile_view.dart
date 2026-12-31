import 'package:flutter/cupertino.dart';

import '../../core/haptics.dart';
import '../../data/f1_grid.dart';
import '../../services/profile_store.dart';
import '../../services/update_service.dart';
import '../../widgets/floating_sheet.dart';
import '../../widgets/ios_glass_dialog.dart';
import '../../widgets/liquid_glass_list.dart';
import '../news/saved_news_view.dart';
import 'edit_profile_view.dart';
import 'settings_view.dart';
import 'transfer_view.dart';
import 'updater_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _store = ProfileStore.instance;

  final _updates = UpdateStatus.instance;

  void _openUpdater() {
    Navigator.of(context).push(
      CupertinoPageRoute(builder: (_) => const UpdaterView()),
    );
  }

  /// iOS Ayarlar'daki "Yazılım Güncelleme" satırı: rozet + durum.
  Widget _buildUpdateTile() {
    final latest = _updates.result?.latest;
    return IosGlassTile(
      icon: CupertinoIcons.arrow_down_circle_fill,
      iconColor: AppUpdateColors.badge,
      title: 'Yazılım Güncelleme',
      subtitle: 'F1 App ${latest!.version} kullanıma hazır',
      trailing: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _UpdateBadge(count: 1),
          SizedBox(width: 8),
          CupertinoListTileChevron(),
        ],
      ),
      onTap: _openUpdater,
    );
  }

  void _openEdit() {
    Navigator.of(context).push(
      CupertinoPageRoute(builder: (_) => const EditProfileView()),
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
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
        middle: const Text('Profil'),
        trailing: SheetButton(
          icon: CupertinoIcons.xmark,
          label: 'Kapat',
          onTap: () => closeFloatingSheet(context),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
        listenable: Listenable.merge([_store, _updates]),
        builder: (context, _) {
          final accent = teamColor(_store.favoriteTeam);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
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

              // 2. Yazılım güncelleme: yalnızca yeni sürüm varken
              if (_updates.hasUpdate) SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [_buildUpdateTile()],
                ),
              ),

              // 3. Kaydedilen haberler
              SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [
                    _ActionButton(
                      icon: CupertinoIcons.bookmark_fill,
                      text: 'Kaydedilen Haberler',
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                            builder: (_) => const SavedNewsView()),
                      ),
                    ),
                  ],
                ),
              ),

              // 4. Ayarlar
              SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [
                    _ActionButton(
                      icon: CupertinoIcons.gear_alt_fill,
                      text: 'Ayarlar',
                      onTap: _openSettings,
                    ),
                  ],
                ),
              ),

              // 5. Verilerimi Aktar
              SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [
                    _ActionButton(
                      icon: CupertinoIcons.arrow_right_arrow_left,
                      text: 'Verilerimi Aktar',
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                            builder: (_) => const TransferView()),
                      ),
                    ),
                  ],
                ),
              ),

              // 6. Çıkış Yap
              SliverToBoxAdapter(
                child: IosGlassSection(
                  children: [
                    _ActionButton(
                      icon: CupertinoIcons.square_arrow_right,
                      text: 'Çıkış Yap',
                      color: CupertinoColors.destructiveRed,
                      onTap: _confirmSignOut,
                    ),
                  ],
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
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
        label: 'Profil',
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
    final color = legibleColor(context, accent);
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
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}

/// Ortalanmış ikon + yazıdan oluşan satır butonu.
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.text,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = CupertinoDynamicColor.resolve(
        color ?? CupertinoColors.label, context);
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19, color: c),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: c, fontWeight: FontWeight.w600, fontSize: 16.0),
            ),
          ),
        ],
      ),
      onTap: onTap,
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