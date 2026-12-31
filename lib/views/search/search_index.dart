import 'dart:ui' show Color;
import '../../core/lang.dart';

import '../../core/fold.dart';
import '../../data/f1_circuits.dart';
import '../../data/f1_grid.dart';
import '../../data/legends.dart';

enum SearchKind {
  driver('Pilotlar'),
  team('Takımlar'),
  circuit('Pistler');

  final String _title;
  const SearchKind(this._title);
  String get title => tl(_title);
}

class SearchItem {
  final SearchKind kind;
  /// Kayıtlarda ve verilerde kullanılan ad; ekranda [label] gösterilir.
  final String name, subtitle;
  final Color color;

  /// Güncel kadroda veya takvimde.
  final bool current;
  final F1Circuit? circuit;
  final List<String> _name, _more;

  SearchItem._(this.kind, this.name, this.subtitle, this.color,
      {required this.current, this.circuit, List<String> more = const []})
      : _name = [..._words(name), if (isEnglish) ..._words(tl(name))],
        _more = [for (final m in more) ..._words(m)];

  static List<String> _words(String s) =>
      fold(s).split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toList();

  String get label => tl(name);

  /// Dar yerlerde pilotun soyadı yeterli.
  String get shortLabel =>
      kind == SearchKind.driver ? name.split(' ').last : label;

  /// Kayıtlar için sabit anahtar.
  String get key => '${kind.name}:$name';

  /// Küçük olan daha iyi eşleşme; eşleşmiyorsa null.
  int? score(List<String> query) {
    var worst = 0;
    for (final q in query) {
      final s = _name.contains(q)
          ? 0
          : _name.any((w) => w.startsWith(q))
              ? 1
              : _more.any((w) => w.startsWith(q))
                  ? 2
                  : null;
      if (s == null) return null;
      if (s > worst) worst = s;
    }
    return worst;
  }
}

final _items = <AppLanguage, List<SearchItem>>{};

/// Aranabilen her şey; güncel olanlar başta.
List<SearchItem> get kSearchItems => _items[appLanguage] ??= _build();

List<SearchItem> _build() => [
  for (final t in kF1Teams)
    for (final d in t.drivers)
      SearchItem._(SearchKind.driver, d, t.name, t.color,
          current: true, more: [t.name]),
  for (final d in kLegacyDrivers)
    SearchItem._(SearchKind.driver, d.name, d.subtitle, teamColor(d.team),
        current: false,
        more: [d.team, ...?kLegends[d.name]?.nicknames]),
  for (final t in kF1Teams)
    SearchItem._(SearchKind.team, t.name, t.drivers.join(', '), t.color,
        current: true, more: t.drivers),
  for (final t in kLegacyTeams)
    SearchItem._(SearchKind.team, t.name, t.years!, t.color, current: false),
  for (final c in kCircuits)
    SearchItem._(SearchKind.circuit, c.name, tl(c.country), const Color(0xFF8E8E93),
        current: c.isCurrent, circuit: c, more: [c.country, tl(c.country), ...c.keys]),
];

/// Sonuçlar türe göre gruplanır; en iyi eşleşmenin grubu en üstte.
List<(SearchKind, List<SearchItem>)> searchF1(String query, [SearchKind? only]) {
  final words = SearchItem._words(query);
  if (words.isEmpty) return const [];
  final groups = <(int, SearchKind, List<SearchItem>)>[];
  for (final kind in SearchKind.values) {
    if (only != null && kind != only) continue;
    final hits = <(int, int, SearchItem)>[];
    for (var i = 0; i < kSearchItems.length; i++) {
      final item = kSearchItems[i];
      if (item.kind != kind) continue;
      final s = item.score(words);
      if (s != null) hits.add((s, i, item));
    }
    if (hits.isEmpty) continue;
    hits.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    groups.add((hits.first.$1, kind, [for (final h in hits) h.$3]));
  }
  groups.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2.index - b.$2.index);
  return [for (final g in groups) (g.$2, g.$3)];
}
