import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';

import 'core/theme/ios_theme.dart';
import 'services/ai_settings.dart';
import 'services/favorites_store.dart';
import 'services/feed_store.dart';
import 'services/profile_store.dart';
import 'services/race_notifications.dart';
import 'services/saved_news_store.dart';
import 'services/update_service.dart';
import 'views/ai/race_analysis_page.dart';
import 'views/news/news_view.dart';
import 'views/search/search_view.dart';
import 'views/setup/setup_view.dart';
import 'views/standings/standings_view.dart';
import 'widgets/liquid_bottom_bar.dart';
import 'core/lang.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Kayıtlı tema ilk karede hazır olsun (açılışta açık→koyu yanıp sönmesin).
  await Future.wait([
    ProfileStore.instance.load(),
    SavedNewsStore.instance.load(),
    FeedStore.instance.load(),
  ]);
  await FavoritesStore.instance.load();
  // Güvenli depo yavaş açılabilir; açılışı bekletmez.
  AiSettings.instance.load();
  runApp(const EurekaApp());
  RaceNotifications.instance.start();
}

class EurekaApp extends StatefulWidget {
  const EurekaApp({super.key});

  @override
  State<EurekaApp> createState() => _EurekaAppState();
}

class _EurekaAppState extends State<EurekaApp> {
  final _store = ProfileStore.instance;
  AppLanguage _language = appLanguage;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStore);
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    super.dispose();
  }

  /// Dil değişince const olanlar dahil bütün ekranlar yeniden kurulur; açık
  /// sayfalar ve kaydırma konumu korunur.
  void _onStore() {
    if (_language == appLanguage) return;
    _language = appLanguage;
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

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
        home: const _Home(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

/// Kurulum bitmediyse kurulum ekranı, bittiyse sekmeler.
class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ProfileStore.instance,
        builder: (context, _) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: ProfileStore.instance.setupDone
              ? const MainTabScaffold()
              : const SetupView(),
        ),
      );
}

class MainTabScaffold extends StatefulWidget {
  const MainTabScaffold({super.key});

  @override
  State<MainTabScaffold> createState() => _MainTabScaffoldState();
}

class _MainTabScaffoldState extends State<MainTabScaffold> {
  static const _searchIndex = 3;
  final _searchFocus = FocusNode();

  List<Widget> get _views => [
    const NewsView(),
    const StandingsView(),
    // Gemini yorumu da yeni dilde istensin.
    RaceAnalysisPage(key: ValueKey(appLanguage)),
    SearchView(focusNode: _searchFocus),
  ];

  int _currentIndex = ProfileStore.instance.startTab.index;

  /// Sekmeler ilk açıldıklarında kurulur; açılışta yalnızca biri yüklenir.
  late final Set<int> _visited = {_currentIndex};
  bool _isCompact = false;

  /// Kapsüldeki son sekme; aramadan dönünce vurgu oradan kayar.
  late int _tab = _currentIndex;

  @override
  void initState() {
    super.initState();
    // Yeni sürüm varsa profil düğmesinde nokta çıkar.
    if (ProfileStore.instance.autoUpdateCheck) UpdateStatus.instance.refresh();
    _openTab.addListener(_onNotification);
    _lifecycle = AppLifecycleListener(onResume: () async {
      await RaceNotifications.instance.checkPermission();
      await RaceNotifications.instance.refresh();
    });
  }

  final _openTab = RaceNotifications.instance.openTab;
  late final AppLifecycleListener _lifecycle;

  /// Bildirime dokununca açık sayfaları kapatıp ilgili sekmeye geçer.
  void _onNotification() {
    final tab = _openTab.value;
    if (tab == null || tab < 0 || tab >= _searchIndex) return;
    _openTab.value = null;
    Navigator.of(context).popUntil((r) => r.isFirst);
    _select(tab);
  }

  @override
  void dispose() {
    _openTab.removeListener(_onNotification);
    _lifecycle.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Aramadayken yeniden dokununca klavye açılır (iOS'taki gibi).
  void _openSearch() => _currentIndex == _searchIndex
      ? _searchFocus.requestFocus()
      : _select(_searchIndex);

  void _select(int index) {
    if (index == _currentIndex) return;
    _searchFocus.unfocus();
    if (index != _searchIndex) _tab = index;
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
      // Klavye açılınca alt bar yerinde (klavyenin altında) kalır.
      resizeToAvoidBottomInset: false,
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
              currentIndex: _tab,
              searchSelected: _currentIndex == _searchIndex,
              onSearch: _openSearch,
              isCompact: _isCompact,
              onTap: _select,
              items: [
                LiquidBottomBarItem(
                  icon: CupertinoIcons.news,
                  activeIcon: CupertinoIcons.news_solid,
                  label: tx('Haberler', 'News'),
                ),
                LiquidBottomBarItem(
                  icon: CupertinoIcons.flag,
                  activeIcon: CupertinoIcons.flag_fill,
                  label: tx('Sıralama', 'Standings'),
                ),
                LiquidBottomBarItem(
                  icon: CupertinoIcons.sparkles,
                  activeIcon: CupertinoIcons.sparkles,
                  label: tx('Eureka YZ', 'Eureka AI'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
