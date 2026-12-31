import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';

import 'core/theme/ios_theme.dart';
import 'services/ai_settings.dart';
import 'services/profile_store.dart';
import 'services/saved_news_store.dart';
import 'services/update_service.dart';
import 'views/ai/race_analysis_page.dart';
import 'views/news/news_view.dart';
import 'views/standings/standings_view.dart';
import 'widgets/liquid_bottom_bar.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Kayıtlı tema ilk karede hazır olsun (açılışta açık→koyu yanıp sönmesin).
  await Future.wait([
    ProfileStore.instance.load(),
    SavedNewsStore.instance.load(),
  ]);
  // Güvenli depo yavaş açılabilir; açılışı bekletmez.
  AiSettings.instance.load();
  runApp(const EurekaApp());
}

class EurekaApp extends StatelessWidget {
  const EurekaApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Ayarlar'dan görünüm değişince tüm uygulama anında yeniden boyanır.
    return ListenableBuilder(
      listenable: ProfileStore.instance,
      builder: (context, _) => CupertinoApp(
        title: 'Eureka',
        theme: AppIosTheme.themeFor(
            ProfileStore.instance.themeMode, ProfileStore.instance.accent),
        builder: (context, child) {
          // Kullanıcının seçtiği boyut, sistem ayarının üzerine eklenir.
          final system = MediaQuery.textScalerOf(context).scale(16) / 16;
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                  system * ProfileStore.instance.textSize.factor),
            ),
            child: child!,
          );
        },
        home: const MainTabScaffold(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class MainTabScaffold extends StatefulWidget {
  const MainTabScaffold({super.key});

  @override
  State<MainTabScaffold> createState() => _MainTabScaffoldState();
}

class _MainTabScaffoldState extends State<MainTabScaffold> {
  static const _views = [
    NewsView(),
    StandingsView(),
    RaceAnalysisPage(),
  ];

  int _currentIndex = ProfileStore.instance.startTab.index;

  /// Sekmeler ilk açıldıklarında kurulur; açılışta yalnızca biri yüklenir.
  late final Set<int> _visited = {_currentIndex};
  bool _isCompact = false;

  @override
  void initState() {
    super.initState();
    // Yeni sürüm varsa profil düğmesinde nokta çıkar.
    if (ProfileStore.instance.autoUpdateCheck) UpdateStatus.instance.refresh();
  }

  void _select(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _visited.add(index);
      _isCompact = false;
    });
  }

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    // Aşağı kaydırırken bar kompaktlaşır, yukarı kaydırınca geri büyür.
    final compact = switch (n.direction) {
      ScrollDirection.reverse => true,
      ScrollDirection.forward => false,
      ScrollDirection.idle => _isCompact,
    };
    if (compact != _isCompact) setState(() => _isCompact = compact);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<UserScrollNotification>(
              onNotification: _onScroll,
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  for (var i = 0; i < _views.length; i++)
                    _visited.contains(i) ? _views[i] : const SizedBox.shrink(),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: LiquidPillBottomBar(
              currentIndex: _currentIndex,
              isCompact: _isCompact,
              onTap: _select,
              items: const [
                LiquidBottomBarItem(
                  icon: CupertinoIcons.news,
                  activeIcon: CupertinoIcons.news_solid,
                  label: 'Haberler',
                ),
                LiquidBottomBarItem(
                  icon: CupertinoIcons.flag,
                  activeIcon: CupertinoIcons.flag_fill,
                  label: 'Sıralama',
                ),
                LiquidBottomBarItem(
                  icon: CupertinoIcons.sparkles,
                  activeIcon: CupertinoIcons.sparkles,
                  label: 'Eureka YZ',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
