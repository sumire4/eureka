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

              // 2. Yazılım güncelleme: yalnızca yeni sürüm varken
              if (_updates.hasUpdate) SliverToBoxAdapter(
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
                    IosGlassTile(
                      icon: CupertinoIcons.bookmark_fill,
                      iconColor: const Color(0xFF8E2DE2),
                      title: 'Kaydedilen Haberler',
                      trailing: const CupertinoListTileChevron(),
                      onTap: () {},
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
                      onTap: () {
                        // Daha sonra eklenecek
                      },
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

              // 7. Proje hakkında
              const SliverToBoxAdapter(child: _ProjectInfo()),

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
    final color = _legible(context, accent);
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
          Text(
            text,
            style: TextStyle(
                color: c, fontWeight: FontWeight.w600, fontSize: 16.0),
          ),
        ],
      ),
      onTap: onTap,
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