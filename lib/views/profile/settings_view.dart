import 'package:flutter/cupertino.dart';

import '../../services/profile_store.dart';
import '../../services/update_service.dart';
import '../../widgets/ios27_switch.dart';
import '../../widgets/liquid_glass_list.dart';
import 'profile_view.dart' show ValueTrailing;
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

            // Hakkında
            SliverToBoxAdapter(
              child: IosGlassSection(
                header: 'Hakkında',
                children: [
                  IosGlassTile(
                    icon: CupertinoIcons.arrow_down_circle_fill,
                    iconColor: CupertinoColors.systemGrey,
                    title: 'Sürüm',
                    trailing: ValueTrailing(_versionLabel),
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute(builder: (_) => const UpdaterView()),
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
