import 'package:flutter/cupertino.dart';

import '../../core/lang.dart';
import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../services/dashboard_service.dart';
import '../../services/feed_store.dart';
import '../../services/local_news.dart';
import '../../services/profile_store.dart';
import '../../widgets/app_image.dart';
import '../../widgets/feed_icon.dart';
import 'local_feeds_view.dart';
import 'news_detail_view.dart';

/// Hava durumu kartından açılan sayfa: şehrin ve eklenen akışların haberleri
/// tek listede.
class CustomFeedView extends StatefulWidget {
  final WeatherData? initialWeather;

  const CustomFeedView({super.key, this.initialWeather});

  @override
  State<CustomFeedView> createState() => _CustomFeedViewState();
}

class _CustomFeedViewState extends State<CustomFeedView> {
  WeatherData? _weather;
  LocalNews _news = const LocalNews([], []);
  bool _loading = true;

  /// Yüklemenin sırası; geç gelen eski yanıt yenisinin yerine geçmesin.
  int _request = 0;

  String? get _city => _weather?.cityName;

  @override
  void initState() {
    super.initState();
    _weather = widget.initialWeather;
    FeedStore.instance.addListener(_load);
    _start();
  }

  @override
  void dispose() {
    FeedStore.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _start() async {
    if (_weather == null) {
      final w = await DashboardService.fetchCurrentWeather();
      if (!mounted) return;
      setState(() => _weather = w);
    }
    await _load();
  }

  Future<void> _load({bool refresh = false}) async {
    final request = ++_request;
    // Liste ekrandayken yenilenirse dönen simgeyle boşaltılmaz.
    if (_news.items.isEmpty) setState(() => _loading = true);
    final news = await LocalNews.load(FeedStore.instance.localFeeds(_city),
        refresh: refresh);
    if (!mounted || request != _request) return;
    setState(() {
      _news = news;
      _loading = false;
    });
  }

  void _edit() => Navigator.of(context).push(
      CupertinoPageRoute(builder: (_) => LocalFeedsView(city: _city)));

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final failed = _news.failed.map((f) => f.title).join(', ');
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Özel & Yerel Akış', 'Custom & Local Feed')),
        previousPageTitle: tx('Geri', 'Back'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _edit,
          child: Icon(CupertinoIcons.pencil,
              size: 24, semanticLabel: tx('Akışları Düzenle', 'Edit Feeds')),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: () => _load(refresh: true)),
            SliverToBoxAdapter(child: _buildDetailedWeatherSection(context)),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CupertinoActivityIndicator(radius: 14)),
              )
            else if (_news.items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmpty(context, secondary),
              )
            else ...[
              if (failed.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 4, 32, 4),
                    child: Text(
                      tx('Şu an yüklenemedi: $failed', 'Could not load right now: $failed'),
                      style: TextStyle(fontSize: 12.5, color: secondary),
                    ),
                  ),
                ),
              _buildNewsSliverList(),
              SliverToBoxAdapter(
                child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, Color secondary) {
    final none = FeedStore.instance.localFeeds(_city).isEmpty;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            none
                ? tx('Bu sayfada akış yok.', 'There are no feeds on this page.')
                : tx('Haberler yüklenemedi. İnternet bağlantınızı kontrol edin.',
                    'Could not load the news. Check your internet connection.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: secondary),
          ),
          const SizedBox(height: 8),
          CupertinoButton(
            onPressed: none ? _edit : () => _load(refresh: true),
            child: Text(none
                ? tx('Akış Ekle', 'Add Feed')
                : tx('Tekrar Dene', 'Try Again')),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedWeatherSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(context),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.location_fill, size: 18, color: accentOf(context)),
                    const SizedBox(width: 6),
                    Text(
                      _weather?.cityName ?? tx('Hava durumu yok', 'No weather'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      _weather?.icon ?? CupertinoIcons.sun_max_fill,
                      size: 26,
                      color: const Color(0xFFFF9500),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _weather?.label(ProfileStore.instance.fahrenheit) ?? '--°',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsSliverList() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
            (context, index) {
          final (:item, :feed) = _news.items[index];
          final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (context) => NewsDetailView(
                      allNews: [for (final n in _news.items) n.item],
                      initialIndex: index,
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppImage(
                          item.imageUrl!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(children: [
                      FeedIcon(feed, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          feed.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: secondary),
                        ),
                      ),
                      Text(newsDate(item.pubDate),
                          style: TextStyle(fontSize: 12.5, color: secondary)),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: secondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
        childCount: _news.items.length,
      ),
    );
  }
}