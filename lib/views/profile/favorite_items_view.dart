import 'package:flutter/cupertino.dart';

import '../../core/lang.dart';
import '../../core/theme/accent.dart';
import '../../services/favorites_store.dart';
import '../../widgets/liquid_glass_list.dart';
import 'profile_view.dart' show ValueTrailing;
import '../search/item_opener.dart';
import '../search/search_index.dart';
import '../search/search_view.dart';

/// Yıldızlanan kayıtlar; dizinde artık olmayanlar atlanır.
List<SearchItem> favoriteItems() {
  final byKey = {for (final i in kSearchItems) i.key: i};
  return [for (final k in FavoritesStore.instance.keys) ?byKey[k]];
}

/// Hesap sayfasındaki Favoriler kartı: başlık satırı ve kaydırılan şerit.
class FavoritesRows extends StatefulWidget {
  const FavoritesRows({super.key});

  @override
  State<FavoritesRows> createState() => _FavoritesRowsState();
}

class _FavoritesRowsState extends State<FavoritesRows> with ItemOpener {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: FavoritesStore.instance,
        builder: (context, _) {
          final items = favoriteItems();
          final text = MediaQuery.textScalerOf(context).scale(11) * 1.4;
          return Column(children: [
            IosGlassTile(
              icon: CupertinoIcons.star,
              iconSize: 24,
              title: tx('Favoriler', 'Favourites'),
              trailing: items.isEmpty ? null : ValueTrailing('${items.length}'),
              onTap: () => Navigator.of(context).push(
                  CupertinoPageRoute(builder: (_) => const FavoriteItemsView())),
            ),
            if (items.isNotEmpty) ...[
              const ListDivider(inset: SettingsIcon.textInset),
              SizedBox(
                height: 44 + 5 + text + 22,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemExtent: 70,
                  itemCount: items.length,
                  itemBuilder: (_, i) => CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    onPressed: () =>
                        openItem(items[i], tx('Hesap', 'Account')),
                    child: Column(children: [
                      SearchAvatar(
                          item: items[i], photo: photoOf(items[i]), size: 44),
                      const SizedBox(height: 5),
                      SizedBox(
                        height: text,
                        child: Text(items[i].shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11,
                                color: CupertinoColors.secondaryLabel
                                    .resolveFrom(context))),
                      ),
                    ]),
                  ),
                ),
              ),
            ],
          ]);
        },
      );
}

/// Favorilerin tamamı, türe göre gruplu.
class FavoriteItemsView extends StatefulWidget {
  const FavoriteItemsView({super.key});

  @override
  State<FavoriteItemsView> createState() => _FavoriteItemsViewState();
}

class _FavoriteItemsViewState extends State<FavoriteItemsView> with ItemOpener {
  @override
  Widget build(BuildContext context) {
    final title = tx('Favoriler', 'Favourites');
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(title),
        previousPageTitle: tx('Hesap', 'Account'),
      ),
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: FavoritesStore.instance,
          builder: (context, _) {
            final items = favoriteItems();
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(CupertinoIcons.star, size: 40, color: accentOf(context)),
                    const SizedBox(height: 12),
                    Text(
                      tx('Pilot, takım ve pist sayfalarının sağ üstündeki yıldıza dokunduğunuzda burada görünür.',
                          'Tap the star at the top right of a driver, team or circuit page and it will appear here.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          height: 1.4,
                          color: CupertinoColors.secondaryLabel
                              .resolveFrom(context)),
                    ),
                  ]),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 40),
              children: [
                for (final kind in SearchKind.values)
                  if (items.any((i) => i.kind == kind))
                    IosGlassSection(header: kind.title, children: [
                      for (final i in items.where((i) => i.kind == kind))
                        SearchRow(
                          item: i,
                          photo: photoOf(i),
                          divider: false,
                          onTap: () => openItem(i, title),
                        ),
                    ]),
              ],
            );
          },
        ),
      ),
    );
  }
}
