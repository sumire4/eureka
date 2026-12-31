import 'package:flutter/cupertino.dart';

import '../../core/haptics.dart';
import '../../core/lang.dart';
import '../../data/local_feeds.dart';
import '../../services/feed_store.dart';
import '../../widgets/liquid_glass_list.dart';
import '../profile/feeds_view.dart';

/// Şehir sayfasının "Düzenle" ekranı: gösterilen akışlar, şehrin gazeteleri
/// ve genel haber kaynakları.
class LocalFeedsView extends StatelessWidget {
  /// Konumdan bulunan il; bilinmiyorsa null.
  final String? city;
  const LocalFeedsView({super.key, this.city});

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(CupertinoPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final store = FeedStore.instance;
    final own = kCityFeeds[city];
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Akışları Düzenle', 'Edit Feeds')),
        previousPageTitle: tx('Geri', 'Back'),
      ),
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(top: 8, bottom: 48),
            children: [
              IosGlassSection(
                header: tx('Bu Sayfada', 'On This Page'),
                footer: tx('Hepsi tek listede, en yeniden eskiye karışık gösterilir.',
                    'All of them are mixed into one list, newest first.'),
                children: [
                  for (final f in store.localFeeds(city))
                    LocalFeedRow(f, city: city, shown: true),
                  FeedRow.action(
                    title: tx('Adresle Ekle', 'Add by Address'),
                    icon: CupertinoIcons.add,
                    onTap: () => _push(context, const FeedAddressView()),
                  ),
                ],
              ),
              if (own != null)
                IosGlassSection(
                  header: tx('$city Kaynakları', 'Sources in $city'),
                  children: [for (final f in own) LocalFeedRow(f, city: city)],
                ),
              IosGlassSection(
                children: [
                  FeedRow.action(
                    title: tx('Diğer Şehirler', 'Other Cities'),
                    icon: CupertinoIcons.building_2_fill,
                    onTap: () => _push(context, CityFeedsView(city: city)),
                    trailing: const CupertinoListTileChevron(),
                  ),
                ],
              ),
              IosGlassSection(
                header: tx('Genel Haberler', 'General News'),
                footer: tx('Haberler ve simgeler doğrudan sitelerden alınır. Eureka\'nın bu sitelerle bağı yoktur.',
                    'News and icons come directly from the sites. Eureka is not affiliated with them.'),
                children: [
                  for (final same in [true, false])
                    for (final f in kGeneralFeeds)
                      if ((f.language == appLanguage) == same)
                        LocalFeedRow(f, city: city),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bütün illerin gazeteleri, aramayla.
class CityFeedsView extends StatefulWidget {
  final String? city;
  const CityFeedsView({super.key, this.city});

  @override
  State<CityFeedsView> createState() => _CityFeedsViewState();
}

class _CityFeedsViewState extends State<CityFeedsView> {
  String _query = '';

  /// "elazig" yazınca Elâzığ da bulunsun.
  static String _fold(String s) {
    const plain = {
      'â': 'a', 'î': 'i', 'û': 'u', 'ı': 'i', 'ğ': 'g',
      'ü': 'u', 'ş': 's', 'ö': 'o', 'ç': 'c',
    };
    return s
        .replaceAll('İ', 'i')
        .toLowerCase()
        .split('')
        .map((c) => plain[c] ?? c)
        .join();
  }

  @override
  Widget build(BuildContext context) {
    final q = _fold(_query.trim());
    final cities = [
      for (final e in kCityFeeds.entries)
        if (e.key != widget.city &&
            (_fold(e.key).contains(q) ||
                e.value.any((f) => _fold(f.title).contains(q))))
          e,
    ];
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Diğer Şehirler', 'Other Cities')),
        previousPageTitle: tx('Akışlar', 'Feeds'),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: CupertinoSearchTextField(
                placeholder: tx('Şehir veya gazete ara', 'Search city or newspaper'),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: cities.isEmpty
                  ? Center(
                      child: Text(tx('Sonuç bulunamadı.', 'No results.'),
                          style: TextStyle(
                              color: CupertinoColors.secondaryLabel
                                  .resolveFrom(context))),
                    )
                  : ListenableBuilder(
                      listenable: FeedStore.instance,
                      builder: (context, _) => ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.only(bottom: 48),
                        itemCount: cities.length,
                        itemBuilder: (context, i) => IosGlassSection(
                          header: cities[i].key,
                          children: [
                            for (final f in cities[i].value)
                              LocalFeedRow(f, city: widget.city),
                          ],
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

/// Şehir sayfasına eklenip çıkarılabilen akış.
class LocalFeedRow extends StatelessWidget {
  final NewsFeed feed;
  final String? city;

  /// Üstteki "Bu Sayfada" listesinde onay işareti yerine üç nokta çıkar.
  final bool shown;
  const LocalFeedRow(this.feed, {super.key, this.city, this.shown = false});

  void _add() {
    Haptics.lightImpact();
    FeedStore.instance.addLocal(feed.url, city);
  }

  void _options(BuildContext context) => showCupertinoModalPopup<void>(
        context: context,
        builder: (sheet) => CupertinoActionSheet(
          title: Text(feed.title),
          actions: [
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.of(sheet).pop();
                FeedStore.instance.removeLocal(feed.url, city);
              },
              child: Text(tx('Bu Sayfadan Kaldır', 'Remove from This Page')),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(sheet).pop(),
            child: Text(tx('Vazgeç', 'Cancel')),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = FeedStore.instance;
    final home = store.homeUrl == feed.url;
    final active = store.localFeeds(city).any((f) => f.url == feed.url);
    return FeedRow(
      feed: feed,
      onTap: home ? () {} : (active ? () => _options(context) : _add),
      trailing: shown
          ? Icon(CupertinoIcons.ellipsis,
              size: 18,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context))
          : active || home
              ? const AddedMark()
              : PillButton(label: tx('Ekle', 'Add'), onPressed: _add),
    );
  }
}
