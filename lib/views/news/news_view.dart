import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/profile_store.dart';
import '../../core/haptics.dart';
import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../models/news_model.dart';
import '../../services/ai_settings.dart';
import '../../services/dashboard_service.dart';
import '../../services/feed_store.dart';
import '../../services/gemini_service.dart';
import '../../services/live_timing.dart';
import '../../services/rss_service.dart';
import '../../services/saved_news_store.dart';
import '../../widgets/app_image.dart';
import '../../widgets/live_badge.dart';
import '../ai/race_analysis_data.dart' show sessionNameTr;
import '../profile/profile_view.dart' show ProfileButton;
import 'custom_feed_view.dart';
import 'news_detail_view.dart';
import 'race_detail_view.dart';
import '../../core/lang.dart';

const _purple = Color(0xFF8E2DE2);

class NewsView extends StatefulWidget {
  const NewsView({super.key});

  @override
  State<NewsView> createState() => _NewsViewState();
}

class _NewsViewState extends State<NewsView> {
  /// Büyük kartla gösterilen haber sayısı; kalanlar kompakt listede.
  static const _topCount = 20;

  final _rss = RssService();
  final _saved = SavedNewsStore.instance;
  final _feeds = FeedStore.instance;
  late String _url = _feeds.homeUrl;

  List<NewsItem> _items = [];
  bool _loading = true;
  bool _failed = false;

  WeatherData? _weather;
  NextRaceInfo? _nextRace;
  bool _raceLoaded = false;

  @override
  void initState() {
    super.initState();
    _feeds.addListener(_onFeed);
    _loadNews();
    _loadWeather();
    _loadNextRace();
  }

  @override
  void dispose() {
    _feeds.removeListener(_onFeed);
    super.dispose();
  }

  /// Ana ekranın akışı değişince eski haberler hemen kalkar.
  void _onFeed() {
    if (_url == _feeds.homeUrl) return;
    _url = _feeds.homeUrl;
    setState(() {
      _items = [];
      _loading = true;
      _failed = false;
    });
    _loadNews();
  }

  /// Önce diskteki son haberler, ardından güncelleri. Yenilerken mevcut
  /// liste ekranda kalır.
  Future<void> _loadNews() async {
    final url = _url;
    if (_items.isEmpty) {
      final cached = await _rss.cachedNews();
      if (mounted && url == _url && cached.isNotEmpty) {
        setState(() {
          _items = cached;
          _loading = false;
        });
      }
    }
    try {
      final fresh = await _rss.fetchNews();
      if (!mounted || url != _url) return;
      setState(() {
        _items = fresh;
        _failed = false;
      });
    } catch (_) {
      if (mounted && url == _url) setState(() => _failed = true);
    } finally {
      if (mounted && url == _url) setState(() => _loading = false);
    }
  }

  Future<void> _loadNextRace() async {
    final race = await DashboardService.fetchNextRace();
    if (mounted) {
      setState(() {
        _nextRace = race ?? _nextRace;
        _raceLoaded = true;
      });
    }
  }

  Future<void> _loadWeather() async {
    final w = await DashboardService.fetchCurrentWeather();
    if (mounted && w != null) setState(() => _weather = w);
  }

  void _openNewsDetail(List<NewsItem> all, int index) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => NewsDetailView(allNews: all, initialIndex: index),
      ),
    );
  }

  void _toggleBookmark(NewsItem item) {
    Haptics.lightImpact();
    _saved.toggle(item);
  }

  void _share(NewsItem item) {
    Haptics.selectionClick();
    SharePlus.instance.share(
      ShareParams(
        text: tx('${item.title}\n\nDetaylar: ${item.link}',
            '${item.title}\n\nDetails: ${item.link}'),
        subject: item.title,
      ),
    );
  }

  void _showAiSummary(NewsItem item) {
    Haptics.mediumImpact();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => _AiSummarySheet(
        item: item,
        onOpen: () {
          Navigator.of(ctx).pop();
          _openNewsDetail([item], 0);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoPageScaffold(
      child: ListenableBuilder(
        // Gemini açılıp kapanınca ve yer imi değişince satırlar tazelenir.
        listenable: Listenable.merge(
            [_saved, AiSettings.instance, ProfileStore.instance, LiveTiming.instance]),
        builder: (context, _) => CustomScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            CupertinoSliverNavigationBar(
              // Büyük başlıkta düğme var; geçişte başlık uçurulmaz.
              transitionBetweenRoutes: false,
              alwaysShowMiddle: false,
              middle: Text(tx('Haberler', 'News')),
              largeTitle: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    Expanded(child: Text(tx('Haberler', 'News'))),
                    const ProfileButton(),
                  ],
                ),
              ),
              border: null,
            ),
            CupertinoSliverRefreshControl(
              onRefresh: () =>
                  Future.wait([_loadNews(), _loadWeather(), _loadNextRace()]),
            ),
            SliverToBoxAdapter(child: _buildHeader(context)),
            if (_items.isNotEmpty)
              ..._buildNews(context)
            else
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: _loading
                        ? const CupertinoActivityIndicator(radius: 14)
                        : Text(
                            _failed
                                ? tx('Haberler yüklenemedi.\nİnternet bağlantınızı kontrol edip aşağı çekerek yenileyin.',
                                    'Could not load the news.\nCheck your internet connection and pull down to refresh.')
                                : tx('Güncel haber bulunamadı.', 'No recent news found.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: secondary, height: 1.4),
                          ),
                  ),
                ),
              ),
            // Alt barın kartları örtmemesi için boşluk
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- üst kartlar

  Widget _headerCard({required VoidCallback? onTap, required List<Widget> children}) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                Haptics.lightImpact();
                onTap();
              },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: cardDecoration(context),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final race = _nextRace;
    final live = LiveTiming.instance.session;
    final weather = _weather;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hava durumu ve selamlama
            _headerCard(
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) => CustomFeedView(initialWeather: _weather),
                ),
              ),
              children: [
                FittedBox(
                  child: Text(
                    DashboardService.getGreeting(),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.location_solid,
                        size: 14, color: secondary),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        weather?.cityName ?? tx('Yerel akış', 'Local feed'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: secondary,
                        ),
                      ),
                    ),
                    if (weather != null) ...[
                      const SizedBox(width: 8),
                      Icon(weather.icon,
                          size: 19, color: const Color(0xFFFF9500)),
                      const SizedBox(width: 4),
                      Text(
                        weather.label(ProfileStore.instance.fahrenheit),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(width: 12),

            // Sıradaki yarış
            _headerCard(
              onTap: race == null
                  ? null
                  : () => Navigator.of(context).push(
                        CupertinoPageRoute(
                          builder: (_) => RaceDetailView(race: race),
                        ),
                      ),
              children: live != null ? _liveRace(live, secondary) : [
                FittedBox(
                  child: Text(
                    race?.countdownText ?? (_raceLoaded ? tx('Takvim yok', 'No calendar') : '…'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  race?.circuitName ?? tx('Sıradaki yarış', 'Next race'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: secondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Seans sürerken geri sayımın yerine: canlı simgesi, tur ve ilk üç.
  List<Widget> _liveRace(LiveSession live, Color secondary) {
    final top = live.top();
    return [
      LiveBadge(flag: live.flag),
      const SizedBox(height: 7),
      FittedBox(
        child: Text(
          switch (live.laps) {
            (final lap, final total) => tx('Tur $lap/$total', 'Lap $lap/$total'),
            null => sessionNameTr(live.name),
          },
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ),
      if (top.isNotEmpty) ...[
        const SizedBox(height: 3),
        FittedBox(
          child: Text(
            top.join(' · '),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: secondary,
            ),
          ),
        ),
      ],
    ];
  }

  // ---------------------------------------------------------------- haberler

  List<Widget> _buildNews(BuildContext context) {
    final top = _items.length > _topCount ? _topCount : _items.length;
    final rest = _items.length - top;
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;

    return [
      SliverList.builder(
        itemCount: top,
        itemBuilder: (context, i) => _buildCard(context, _items[i], i),
      ),
      if (rest > 0) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(30, 20, 16, 8),
            child: Text(
              tx('Diğer Gelişmeler', 'More Stories'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: DecoratedSliver(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(22),
            ),
            sliver: SliverList.separated(
              itemCount: rest,
              separatorBuilder: (context, _) => Container(
                height: 0.5,
                margin: const EdgeInsets.only(left: 74),
                color: CupertinoColors.separator.resolveFrom(context),
              ),
              itemBuilder: (context, i) =>
                  _buildRow(context, _items[top + i], top + i),
            ),
          ),
        ),
      ],
    ];
  }

  Widget _iconButton(IconData icon, Color color, VoidCallback onTap) =>
      CupertinoButton(
        padding: const EdgeInsets.all(6),
        minimumSize: const Size(34, 34),
        onPressed: onTap,
        child: Icon(icon, size: 20, color: color),
      );

  /// Gemini (açıksa), paylaş ve kaydet düğmeleri.
  List<Widget> _actions(BuildContext context, NewsItem item) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final saved = _saved.contains(item.link);
    return [
      if (AiSettings.instance.active)
        _iconButton(CupertinoIcons.sparkles, _purple, () => _showAiSummary(item)),
      _iconButton(CupertinoIcons.share, secondary, () => _share(item)),
      _iconButton(
        saved ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
        saved
            ? accentOf(context)
            : secondary,
        () => _toggleBookmark(item),
      ),
    ];
  }

  Widget _buildCard(BuildContext context, NewsItem item, int index) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openNewsDetail(_items, index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bazı akışlar görsel vermez; boş kutu gösterilmez.
            if (item.imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AppImage(
                  item.imageUrl!,
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _placeholder(context),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                if (index == 0)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: accentOf(context).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tx('Öne Çıkan', 'Featured'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accentOf(context),
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    newsDate(item.pubDate),
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ),
                ..._actions(context, item),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13.5, color: secondary, height: 1.35),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, NewsItem item, int index) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openNewsDetail(_items, index),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item.imageUrl == null
                  ? _placeholder(context, size: 48)
                  : AppImage(
                      item.imageUrl!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholder(context, size: 48),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    newsDate(item.pubDate),
                    style: TextStyle(
                      fontSize: 12,
                      color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    ),
                  ),
                ],
              ),
            ),
            ..._actions(context, item),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context, {double? size}) => Container(
        width: size ?? double.infinity,
        height: size ?? 190,
        color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
        child: Icon(
          CupertinoIcons.photo,
          size: size == null ? 44 : 20,
          color: CupertinoColors.systemGrey.resolveFrom(context),
        ),
      );
}

/// Gemini haber özeti. Yalnızca Gemini açıkken gösterilir.
class _AiSummarySheet extends StatefulWidget {
  final NewsItem item;
  final VoidCallback onOpen;
  const _AiSummarySheet({required this.item, required this.onOpen});

  @override
  State<_AiSummarySheet> createState() => _AiSummarySheetState();
}

class _AiSummarySheetState extends State<_AiSummarySheet> {
  late final Future<AiSummaryResult?> _summary = GeminiService.summarizeNews(
    title: widget.item.title,
    description: widget.item.description,
  );

  Widget _bullet(BuildContext context, String title, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                  text: '$title  ',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: text),
            ],
          ),
          style: TextStyle(
            fontSize: 14,
            height: 1.35,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(20),
        decoration: cardDecoration(context, radius: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(CupertinoIcons.sparkles, color: _purple, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tx('Haber Özeti', 'Story Summary'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(32, 32),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Icon(CupertinoIcons.clear_circled_solid,
                      color: secondary, size: 24),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: secondary),
            ),
            const SizedBox(height: 14),
            FutureBuilder<AiSummaryResult?>(
              future: _summary,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 110,
                    child: Center(child: CupertinoActivityIndicator()),
                  );
                }
                final s = snap.data;
                if (s == null) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      tx('Özet alınamadı. İnternet bağlantınızı ve Ayarlar\'daki Gemini anahtarınızı kontrol edin.',
                          'Could not get the summary. Check your internet connection and the Gemini key in Settings.'),
                      style:
                          TextStyle(fontSize: 14, height: 1.35, color: secondary),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bullet(context, tx('Öne çıkan', 'Highlight'), s.highlight),
                    _bullet(context, tx('Etkisi', 'Impact'), s.impact),
                    _bullet(context, tx('Son durum', 'Latest'), s.status),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: accentOf(context),
                borderRadius: BorderRadius.circular(14),
                padding: const EdgeInsets.symmetric(vertical: 12),
                onPressed: widget.onOpen,
                child: Text(
                  tx('Haberi Aç', 'Open Story'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
