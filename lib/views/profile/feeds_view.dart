import 'package:flutter/cupertino.dart';

import '../../core/haptics.dart';
import '../../core/lang.dart';
import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../services/feed_store.dart';
import '../../services/rss_service.dart';
import '../../widgets/feed_icon.dart';
import '../../widgets/liquid_glass_list.dart';

/// Haber Akışları: ana ekranın akışı, eklenenler ve önerilen kaynaklar.
class FeedsView extends StatelessWidget {
  final String? backTitle;

  /// Dil değişiminden gelindiyse en üstte vurgulanan akış.
  final NewsFeed? highlight;
  const FeedsView({super.key, this.backTitle, this.highlight});

  void _openAddress(BuildContext context, {bool home = false}) =>
      Navigator.of(context)
          .push(CupertinoPageRoute(builder: (_) => FeedAddressView(home: home)));

  void _options(BuildContext context, NewsFeed feed) {
    final store = FeedStore.instance;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheet) => CupertinoActionSheet(
        title: Text(feed.title),
        actions: [
          if (store.homeUrl != feed.url)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheet).pop();
                store.setHome(feed.url);
              },
              child: Text(tx('Ana Ekranda Kullan', 'Use on Home Screen')),
            ),
          if (!store.contains(feed.url) && store.homeUrl != feed.url)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheet).pop();
                store.add(feed.url);
              },
              child: Text(tx('Akışlarıma Ekle', 'Add to My Feeds')),
            ),
          if (store.contains(feed.url))
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.of(sheet).pop();
                store.remove(feed.url);
              },
              child: Text(tx('Akışı Kaldır', 'Remove Feed')),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(sheet).pop(),
          child: Text(tx('Vazgeç', 'Cancel')),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = FeedStore.instance;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Haber Akışları', 'News Feeds')),
        previousPageTitle: backTitle ?? tx('Ayarlar', 'Settings'),
      ),
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            List<Widget> catalog(bool Function(NewsFeed) test) => [
                  for (final f in kFeedCatalog)
                    if (test(f))
                      FeedRow(
                        feed: f,
                        onTap: () => _options(context, f),
                        trailing: _AddButton(f),
                      ),
                ];
            final mine = store.feeds;
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 48),
              children: [
                if (highlight case final f?) _Highlight(f),
                IosGlassSection(
                  header: tx('Ana Ekran', 'Home Screen'),
                  footer: tx('Haberler sekmesinde bu akış gösterilir. Değiştirmek için dokunun.',
                      'This feed is shown in the News tab. Tap to change it.'),
                  children: [
                    FeedRow(
                      feed: store.home,
                      leading: const _GlyphTile(CupertinoIcons.house_fill),
                      onTap: () => _openAddress(context, home: true),
                      trailing: const CupertinoListTileChevron(),
                    ),
                  ],
                ),
                IosGlassSection(
                  header: tx('Akışlarım', 'My Feeds'),
                  footer: tx('Eklediğiniz akışlar, ana ekrandaki hava durumu kartından açılan sayfada diğer haberlerle karışık gösterilir.',
                      'Feeds you add are mixed into the news on the page opened from the weather card on the home screen.'),
                  children: [
                    for (final f in mine)
                      FeedRow(
                        feed: f,
                        onTap: () => _options(context, f),
                        trailing: Icon(
                            store.homeUrl == f.url
                                ? CupertinoIcons.house_fill
                                : CupertinoIcons.ellipsis,
                            size: 18,
                            color: store.homeUrl == f.url
                                ? accentOf(context)
                                : CupertinoColors.tertiaryLabel
                                    .resolveFrom(context)),
                      ),
                    FeedRow.action(
                      title: tx('Adresle Ekle', 'Add by Address'),
                      icon: CupertinoIcons.add,
                      onTap: () => _openAddress(context),
                    ),
                  ],
                ),
                IosGlassSection(
                  header: tx('Önerilenler', 'Recommended'),
                  children: catalog(
                      (f) => !f.otherSeries && f.language == appLanguage),
                ),
                IosGlassSection(
                  header: tx('İngilizce Kaynaklar', 'Turkish Sources'),
                  children: catalog(
                      (f) => !f.otherSeries && f.language != appLanguage),
                ),
                IosGlassSection(
                  header: tx('Diğer Seriler', 'Other Series'),
                  footer: tx('Haberler ve simgeler doğrudan sitelerden alınır. Eureka\'nın bu sitelerle bağı yoktur.',
                      'News and icons come directly from the sites. Eureka is not affiliated with them.'),
                  children: [
                    ...catalog((f) => f.otherSeries && f.language == appLanguage),
                    ...catalog((f) => f.otherSeries && f.language != appLanguage),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Simge, ad, açıklama ve sağda işlem bulunan akış satırı.
class FeedRow extends StatelessWidget {
  final NewsFeed? feed;
  final Widget? leading, trailing;
  final String? title;
  final VoidCallback onTap;
  const FeedRow(
      {super.key,
      required NewsFeed this.feed,
      required this.onTap,
      this.leading,
      this.trailing})
      : title = null;

  FeedRow.action(
      {super.key,
      required String this.title,
      required IconData icon,
      required this.onTap,
      this.trailing})
      : feed = null,
        leading = _GlyphTile(icon, filled: false);

  @override
  Widget build(BuildContext context) {
    final subtitle = feed?.subtitle ?? (feed == null ? null : feed!.url);
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      leadingSize: 44,
      leadingToTitle: 12,
      leading: leading ?? FeedIcon(feed!),
      title: Text(title ?? feed!.title,
          style: TextStyle(
              fontSize: 16,
              letterSpacing: -0.3,
              fontWeight: feed == null ? FontWeight.w400 : FontWeight.w600,
              color: feed == null
                  ? accentOf(context)
                  : CupertinoColors.label.resolveFrom(context))),
      subtitle: subtitle == null
          ? null
          : Text(subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context))),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class _GlyphTile extends StatelessWidget {
  final IconData icon;
  final bool filled;
  const _GlyphTile(this.icon, {this.filled = true});

  @override
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: filled ? accent : accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon,
          size: 22, color: filled ? CupertinoColors.white : accent),
    );
  }
}

/// App Store'daki "Al" düğmesi gibi: Ekle → Eklendi.
class _AddButton extends StatelessWidget {
  final NewsFeed feed;
  const _AddButton(this.feed);

  @override
  Widget build(BuildContext context) {
    final store = FeedStore.instance;
    if (store.contains(feed.url) || store.homeUrl == feed.url) {
      return const AddedMark();
    }
    return PillButton(
      label: tx('Ekle', 'Add'),
      onPressed: () {
        Haptics.lightImpact();
        store.add(feed.url);
      },
    );
  }
}

class AddedMark extends StatelessWidget {
  const AddedMark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: tx('Eklendi', 'Added'),
        child: SizedBox(
          width: 44,
          child: Icon(CupertinoIcons.checkmark_alt,
              size: 22, color: CupertinoColors.systemGrey.resolveFrom(context)),
        ),
      );
}

/// Küçük, yuvarlak kenarlı vurgu düğmesi.
class PillButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback? onPressed;
  const PillButton(
      {super.key, required this.label, required this.onPressed, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 44),
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
        decoration: BoxDecoration(
          color: filled
              ? accent
              : CupertinoColors.tertiarySystemFill.resolveFrom(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: filled ? CupertinoColors.white : accent)),
      ),
    );
  }
}

/// Vurgu renginde çerçeveli öneri kartı.
class _Highlight extends StatelessWidget {
  final NewsFeed feed;
  const _Highlight(this.feed);

  @override
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    final store = FeedStore.instance;
    final used = store.homeUrl == feed.url;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Container(
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: cardDecoration(context).copyWith(
          border: Border.all(width: 2, color: accent.withValues(alpha: v)),
          boxShadow: [
            BoxShadow(
                color: accent.withValues(alpha: 0.22 * v),
                blurRadius: 22,
                offset: const Offset(0, 6)),
          ],
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(CupertinoIcons.sparkles, size: 15, color: accent),
              const SizedBox(width: 5),
              Text(tx('Sizin İçin Önerilen', 'Recommended for You'),
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: accent)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              FeedIcon(feed, size: 54),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(feed.title,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4)),
                    const SizedBox(height: 2),
                    Text(feed.subtitle ?? '',
                        style: TextStyle(
                            fontSize: 13.5,
                            color: CupertinoColors.secondaryLabel
                                .resolveFrom(context))),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: accent,
                disabledColor:
                    CupertinoColors.tertiarySystemFill.resolveFrom(context),
                borderRadius: BorderRadius.circular(14),
                padding: const EdgeInsets.symmetric(vertical: 12),
                onPressed: used
                    ? null
                    : () {
                        Haptics.mediumImpact();
                        store.setHome(feed.url);
                      },
                child: Text(
                    used
                        ? tx('Ana Ekranda Kullanılıyor', 'In Use on Home Screen')
                        : tx('Ana Ekranda Kullan', 'Use on Home Screen'),
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: used
                            ? CupertinoColors.secondaryLabel.resolveFrom(context)
                            : CupertinoColors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Adres girerek akış ekleme. [home] açıksa ana ekranın akışı seçilir ve
/// eklenmiş akışlar da listelenir.
class FeedAddressView extends StatefulWidget {
  final bool home;
  const FeedAddressView({super.key, this.home = false});

  @override
  State<FeedAddressView> createState() => _FeedAddressViewState();
}

class _FeedAddressViewState extends State<FeedAddressView> {
  final _ctrl = TextEditingController();
  final _store = FeedStore.instance;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _ctrl.text.trim().isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = await RssService.findFeed(_ctrl.text);
      await (widget.home ? _store.setHome(url) : _store.add(url));
      Haptics.mediumImpact();
      if (mounted) Navigator.of(context).pop();
    } on FeedException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final red = CupertinoColors.destructiveRed.resolveFrom(context);
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.home
            ? tx('Ana Ekran Akışı', 'Home Screen Feed')
            : tx('Akış Ekle', 'Add Feed')),
        previousPageTitle: tx('Akışlar', 'Feeds'),
        trailing: _busy
            ? const CupertinoActivityIndicator()
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _ctrl.text.trim().isEmpty ? null : _submit,
                child: Text(
                    widget.home ? tx('Kullan', 'Use') : tx('Ekle', 'Add'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) => ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(top: 12, bottom: 40),
            children: [
              IosGlassSection(
                header: tx('RSS Adresi', 'RSS Address'),
                footer: _error == null
                    ? tx('RSS bağlantısını veya sitenin adresini yazın. Akış eklenmeden önce denenir.',
                        'Enter the RSS link or the site address. The feed is checked before it is added.')
                    : null,
                children: [
                  CupertinoTextField(
                    controller: _ctrl,
                    placeholder: 'site.com/rss',
                    autofocus: !widget.home,
                    readOnly: _busy,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    clearButtonMode: OverlayVisibilityMode.editing,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: null,
                    style: TextStyle(
                        fontSize: 17,
                        color: CupertinoColors.label.resolveFrom(context)),
                  ),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(30, 0, 30, 6),
                  child: Text(_error!,
                      style: TextStyle(fontSize: 13, height: 1.35, color: red)),
                ),
              if (widget.home)
                IosGlassSection(
                  header: tx('Akışlardan Seç', 'Choose a Feed'),
                  children: [
                    for (final f in {
                      kDefaultFeed.url: kDefaultFeed,
                      kEnglishFeed.url: kEnglishFeed,
                      for (final f in _store.feeds) f.url: f,
                    }.values)
                      FeedRow(
                        feed: f,
                        onTap: () {
                          Haptics.selectionClick();
                          _store.setHome(f.url);
                        },
                        trailing: f.url == _store.homeUrl
                            ? Icon(CupertinoIcons.checkmark_alt,
                                size: 22, color: accentOf(context))
                            : const SizedBox(width: 22),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
