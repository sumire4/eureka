import 'package:flutter/cupertino.dart';

import '../core/haptics.dart';
import '../core/lang.dart';
import '../core/theme/accent.dart';
import '../data/history.dart';
import '../data/team_profiles.dart';
import '../services/favorites_store.dart';
import '../views/search/search_index.dart';

/// Profil sayfalarının sağ üstündeki yıldız.
class FavoriteButton extends StatelessWidget {
  /// Arama dizinindeki kayıt bulunamazsa düğme gösterilmez.
  final bool Function(SearchItem, F1History) match;
  const FavoriteButton._(this.match);

  FavoriteButton(SearchKind kind, String name)
      : this._((i, _) => i.kind == kind && i.name == name);

  /// Sıralamadaki adlar dizindekinden farklı yazılabildiği için kimlikle.
  FavoriteButton.driverId(String id)
      : this._((i, h) =>
            i.kind == SearchKind.driver && h.drivers[i.name]?.id == id);

  FavoriteButton.constructor(String name)
      : this._((i, _) =>
            i.kind == SearchKind.team &&
            i.current &&
            teamProfileOf(i.name) != null &&
            teamProfileOf(i.name) == teamProfileOf(name));

  @override
  Widget build(BuildContext context) {
    final store = FavoritesStore.instance;
    return FutureBuilder<F1History>(
      future: F1History.load(),
      builder: (context, snap) {
        final history = snap.data;
        final item = history == null
            ? null
            : kSearchItems.where((i) => match(i, history)).firstOrNull;
        if (item == null) return const SizedBox(width: 44);
        return ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final on = store.contains(item.key);
            return Semantics(
              container: true,
              button: true,
              toggled: on,
              label: tx('Favorilere ekle', 'Add to favourites'),
              excludeSemantics: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                onPressed: () {
                  Haptics.lightImpact();
                  store.toggle(item.key);
                },
                child: Icon(on ? CupertinoIcons.star_fill : CupertinoIcons.star,
                    size: 23, color: accentOf(context)),
              ),
            );
          },
        );
      },
    );
  }
}
