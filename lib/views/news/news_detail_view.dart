import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/edition.dart';
import '../../core/haptics.dart';
import '../../services/ad_filter.dart';
import '../../services/article_reader.dart';
import '../../services/profile_store.dart';
import '../../models/news_model.dart';
import '../../widgets/app_image.dart';
import '../../widgets/floating_sheet.dart';
import '../../core/lang.dart';

class NewsDetailView extends StatefulWidget {
  final List<NewsItem> allNews;
  final int initialIndex;

  const NewsDetailView({
    super.key,
    required this.allNews,
    required this.initialIndex,
  });

  @override
  State<NewsDetailView> createState() => _NewsDetailViewState();
}

class _NewsDetailViewState extends State<NewsDetailView> {
  late PageController _pageController;
  late int _currentIndex;

  /// null: uygulamanın görünümünü izle. Ay/güneş düğmesi bu haber için değiştirir.
  bool? _darkOverride;
  bool _popping = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _launchExternalUrl(String url) async {
    final uri = Uri.parse(url.trim());
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    }
  }

  void _openWebSheet(String url) {
    Haptics.mediumImpact();
    showFloatingSheet(
      context,
      builder: (_) => _WebSheet(
        url: url.trim(),
        onOpenExternal: () => _launchExternalUrl(url),
      ),
    );
  }

  /// Kaynağın alan adı: "tr.motorsport.com"
  static String _host(String link) =>
      (Uri.tryParse(link)?.host ?? '').replaceFirst('www.', '');

  @override
  Widget build(BuildContext context) {
    final isDark = _darkOverride ??
        CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final accent = isDark
        ? ProfileStore.instance.accent.dark
        : ProfileStore.instance.accent.light;
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final bgColor = isDark
        ? CupertinoColors.black
        : CupertinoColors.systemGroupedBackground;
    final cardColor = isDark
        ? const Color(0xFF1C1C1E)
        : CupertinoColors.white;
    final textColor = isDark
        ? CupertinoColors.white
        : CupertinoColors.black;
    final secondaryTextColor = isDark
        ? CupertinoColors.systemGrey
        : CupertinoColors.secondaryLabel;
    final buttonBg = isDark
        ? const Color(0xFF2C2C2E)
        : CupertinoColors.systemGrey6;

    return CupertinoTheme(
      data: CupertinoThemeData(
        brightness: brightness,
        primaryColor: accent,
        scaffoldBackgroundColor: bgColor,
        barBackgroundColor: isDark
            ? const Color(0xCC1C1C1E)
            : const Color(0xCCFFFFFF),
      ),
      child: CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).pop(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.back, size: 26),
                Text(tx('Geri', 'Back'), style: TextStyle(fontSize: 16)),
              ],
            ),
          ),
          middle: Text(
            '${_currentIndex + 1} / ${widget.allNews.length}',
            style: TextStyle(
              fontSize: 14,
              color: secondaryTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              setState(() => _darkOverride = !isDark);
            },
            child: Icon(
              isDark ? CupertinoIcons.sun_max_fill : CupertinoIcons.moon_fill,
              size: 22,
              color: isDark
                  ? CupertinoColors.systemYellow
                  : CupertinoColors.systemIndigo,
            ),
          ),
        ),
        child: NotificationListener<OverscrollNotification>(
          onNotification: (overscroll) {
            if (!_popping &&
                overscroll.metrics.axis == Axis.horizontal &&
                _currentIndex == 0 &&
                overscroll.overscroll < -15) {
              _popping = true; // tek kaydırma birden çok sayfa kapatmasın
              Navigator.of(context).pop();
              return true;
            }
            return false;
          },
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.allNews.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final item = widget.allNews[index];
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                // Üst bar yarı saydam: içerik onun altından başlamasın.
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.paddingOf(context).top + 14,
                  16,
                  MediaQuery.paddingOf(context).bottom + 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.imageUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: AppImage(
                          item.imageUrl!,
                          width: double.infinity,
                          height: 230,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _fallbackImage(isDark),
                        ),
                      )
                    else
                      _fallbackImage(isDark),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _host(item.link),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: accent,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          newsDate(item.pubDate),
                          style: TextStyle(fontSize: 12, color: secondaryTextColor),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.6,
                        height: 1.25,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: CupertinoColors.systemGrey.withValues(alpha: 0.06),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ArticleText(
                            key: ValueKey(item.link),
                            item: item,
                            color: textColor.withValues(alpha: 0.92),
                            secondary: secondaryTextColor,
                          ),

                          const SizedBox(height: 24),

                          // Tıklandığında direkt canlı web sayfası sheet'i açılır
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => _openWebSheet(item.link),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: buttonBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      CupertinoIcons.compass,
                                      size: 16,
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _host(item.link),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: textColor,
                                          ),
                                        ),
                                        Text(
                                          tx('Haberin web önizlemesini aç', 'Open the web preview of this story'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    CupertinoIcons.chevron_forward,
                                    size: 16,
                                    color: secondaryTextColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 48),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _fallbackImage(bool isDark) {
    return Container(
      height: 230,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: Icon(CupertinoIcons.photo, size: 54, color: CupertinoColors.systemGrey),
      ),
    );
  }
}

/// Önce akıştaki özet, hazır olunca haberin tamamı.
class _ArticleText extends StatefulWidget {
  final NewsItem item;
  final Color color, secondary;
  const _ArticleText(
      {super.key,
      required this.item,
      required this.color,
      required this.secondary});

  @override
  State<_ArticleText> createState() => _ArticleTextState();
}

class _ArticleTextState extends State<_ArticleText> {
  late List<ArticleBlock>? _blocks = ArticleReader.cached(widget.item.link);
  late bool _loading = !isPlayEdition && _blocks == null;

  @override
  void initState() {
    super.initState();
    if (_loading) _load();
  }

  Future<void> _load() async {
    final blocks = await ArticleReader.load(widget.item.link);
    if (mounted) {
      setState(() {
        _blocks = blocks;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 16.5,
      height: 1.6,
      letterSpacing: -0.2,
      color: widget.color,
    );
    final blocks = _blocks;
    final note = TextStyle(fontSize: 13, color: widget.secondary);

    if (blocks != null) {
      return SelectableText.rich(
        TextSpan(
          style: style,
          children: [
            for (final (i, b) in blocks.indexed)
              TextSpan(
                text: i == blocks.length - 1 ? b.text : '${b.text}\n\n',
                style: b.heading
                    ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)
                    : null,
              ),
          ],
        ),
      );
    }
    final summary = widget.item.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary.isNotEmpty) ...[
          SelectableText(summary, style: style),
          const SizedBox(height: 16),
        ],
        if (_loading)
          Row(
            children: [
              const CupertinoActivityIndicator(radius: 8),
              const SizedBox(width: 8),
              Flexible(child: Text(tx('Haberin tamamı yükleniyor', 'Loading the full story'), style: note)),
            ],
          )
        else
          Text(isPlayEdition
              ? tx('Haberin tamamını aşağıdan kaynağında okuyabilirsiniz.',
                  'Read the full story at the source below.')
              : tx('Haberin tamamı alınamadı. Aşağıdan kaynağında okuyabilirsiniz.',
              'Could not load the full story. You can read it at the source below.'),
              style: note),
      ],
    );
  }
}

/// Haberin kaynağı, yüzen sayfa içinde.
class _WebSheet extends StatefulWidget {
  final String url;
  final VoidCallback onOpenExternal;
  const _WebSheet({required this.url, required this.onOpenExternal});

  @override
  State<_WebSheet> createState() => _WebSheetState();
}

class _WebSheetState extends State<_WebSheet> {
  late final WebViewController _web;
  bool _loading = true;

  void _filterAds() {
    if (isPlayEdition) return;
    _web.runJavaScript(AdFilter.script).catchError((_) {});
  }

  void _ready() {
    if (mounted && _loading) setState(() => _loading = false);
  }

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (r) => AdFilter.isAd(r.url)
              ? NavigationDecision.prevent
              : NavigationDecision.navigate,
          onPageStarted: (_) => _filterAds(),
          onProgress: (p) {
            _filterAds();
            // Reklamsız sayfanın son istekleri uzun sürebilir; beklemeyelim.
            if (p >= 70) _ready();
          },
          onPageFinished: (_) {
            _filterAds();
            _ready();
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        transitionBetweenRoutes: false,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
        leading: SheetButton(
          icon: CupertinoIcons.xmark,
          label: tx('Kapat', 'Close'),
          onTap: () => closeFloatingSheet(context),
        ),
        middle: Text(tx('Haber Kaynağı', 'News Source')),
        trailing: SheetButton(
          icon: CupertinoIcons.compass,
          label: tx('Tarayıcıda aç', 'Open in browser'),
          color: CupertinoTheme.of(context).primaryColor,
          onTap: widget.onOpenExternal,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Dikey kaydırma sayfanın kendisine gitsin; sayfa başlığından
            // çekilerek kapanır.
            WebViewWidget(
              controller: _web,
              gestureRecognizers: {
                Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
              },
            ),
            if (_loading)
              ColoredBox(
                color: CupertinoColors.systemBackground.resolveFrom(context),
                child: const Center(
                    child: CupertinoActivityIndicator(radius: 14)),
              ),
          ],
        ),
      ),
    );
  }
}
