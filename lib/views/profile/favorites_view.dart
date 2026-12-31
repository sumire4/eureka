import 'package:flutter/cupertino.dart';

import '../../core/fold.dart';
import '../../data/f1_circuits.dart';
import '../../data/f1_grid.dart';
import '../../services/profile_store.dart';
import '../../widgets/liquid_glass_list.dart';
import 'profile_view.dart' show ValueTrailing;
import '../../core/lang.dart';
import '../../services/favorites_store.dart';
import '../search/search_index.dart';

/// Favori pilot, takım ve pist satırları (profil düzenleme ekranında).
/// Seçimler anında kaydedilir.
class FavoritesSection extends StatelessWidget {
  const FavoritesSection({super.key});

  Future<void> _pick(
    BuildContext context, {
    required String title,
    required String selected,
    required List<_Group> groups,
    required ValueChanged<String> onPicked,
  }) async {
    final picked = await Navigator.of(context).push<String>(
      CupertinoPageRoute(
        builder: (_) =>
            _PickerView(title: title, selected: selected, groups: groups),
      ),
    );
    if (picked != null) onPicked(picked);
  }

  /// Seçilen kayıt yıldızlılar arasına da girer.
  static void _save(
      SearchKind kind, String name, Future<void> Function(String) set) {
    set(name);
    FavoritesStore.instance.addAll(['${kind.name}:$name']);
  }

  static List<_Group> _driverGroups(String favoriteTeam) {
    // Favori takımın pilotları en üstte gösterilir.
    final teams = [
      ...kF1Teams.where((t) => t.name == favoriteTeam),
      ...kF1Teams.where((t) => t.name != favoriteTeam),
    ];
    _Group era(String title, bool Function(int from) test) => _Group(title, [
      for (final d in kLegacyDrivers)
        if (test(d.from)) _Item(d.name, d.subtitle, teamColor(d.team)),
    ]);

    return [
      _Group(tx('Güncel Pilotlar', 'Current Drivers'), [
        for (final t in teams)
          for (final d in t.drivers) _Item(d, t.name, t.color),
      ]),
      era(tx("2010 ve Sonrası", '2010 and Later'), (y) => y >= 2010),
      era(tx("1990'lar ve 2000'ler", '1990s and 2000s'), (y) => y >= 1990 && y < 2010),
      era(tx("1970'ler ve 1980'ler", '1970s and 1980s'), (y) => y >= 1970 && y < 1990),
      era(tx("1950'ler ve 1960'lar", '1950s and 1960s'), (y) => y < 1970),
    ];
  }

  static List<_Group> _teamGroups() => [
    _Group(tx('Güncel Takımlar', 'Current Teams'), [
      for (final t in kF1Teams) _Item(t.name, t.drivers.join(' · '), t.color),
    ]),
    _Group(tx('Eski Takımlar', 'Former Teams'), [
      for (final t in kLegacyTeams) _Item(t.name, t.years!, t.color),
    ]),
  ];

  static List<_Group> _circuitGroups() {
    _Item item(F1Circuit c) => _Item(
      c.name,
      tx('${c.country} · İlk GP ${c.firstGp}',
          '${tl(c.country)} · First GP ${c.firstGp}'),
      const Color(0xFFE10600),
    );
    return [
      _Group(tx('Güncel Pistler', 'Current Circuits'), [
        for (final c in kCircuits.where((c) => c.isCurrent)) item(c),
      ]),
      _Group(tx('Klasik Pistler', 'Classic Circuits'), [
        for (final c in kCircuits.where((c) => !c.isCurrent)) item(c),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final store = ProfileStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => IosGlassSection(
        header: tx('Favoriler', 'Favourites'),
        footer: tx('Avatarının rengi favori takımına göre belirlenir.',
            'Your avatar colour follows your favourite team.'),
        children: [
          IosGlassTile(
            title: tx('Pilot', 'Driver'),
            trailing: ValueTrailing(store.favoriteDriver),
            onTap: () => _pick(
              context,
              title: tx('Favori Pilot', 'Favourite Driver'),
              selected: store.favoriteDriver,
              groups: _driverGroups(store.favoriteTeam),
              onPicked: (v) => _save(SearchKind.driver, v, store.setDriver),
            ),
          ),
          IosGlassTile(
            title: tx('Takım', 'Team'),
            trailing: ValueTrailing(store.favoriteTeam),
            onTap: () => _pick(
              context,
              title: tx('Favori Takım', 'Favourite Team'),
              selected: store.favoriteTeam,
              groups: _teamGroups(),
              onPicked: (v) => _save(SearchKind.team, v, store.setTeam),
            ),
          ),
          IosGlassTile(
            title: tx('Pist', 'Circuit'),
            trailing: ValueTrailing(tl(store.favoriteCircuit)),
            onTap: () => _pick(
              context,
              title: tx('Favori Pist', 'Favourite Circuit'),
              selected: store.favoriteCircuit,
              groups: _circuitGroups(),
              onPicked: (v) => _save(SearchKind.circuit, v, store.setCircuit),
            ),
          ),
        ],
      ),
    );
  }
}

class _Item {
  final String name;
  final String subtitle;
  final Color color;
  const _Item(this.name, this.subtitle, this.color);
}

class _Group {
  final String title;
  final List<_Item> items;
  const _Group(this.title, this.items);
}

/// Aranabilir, onay işaretli iOS seçim listesi.
class _PickerView extends StatefulWidget {
  final String title;
  final String selected;
  final List<_Group> groups;
  const _PickerView({
    required this.title,
    required this.selected,
    required this.groups,
  });

  @override
  State<_PickerView> createState() => _PickerViewState();
}

class _PickerViewState extends State<_PickerView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = fold(_query.trim());
    final groups = [
      for (final g in widget.groups)
        _Group(g.title, [
          for (final i in g.items)
            if (q.isEmpty || fold('${i.name} ${i.subtitle}').contains(q)) i,
        ]),
    ].where((g) => g.items.isNotEmpty).toList();

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.title),
        previousPageTitle: tx('Geri', 'Back'),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: CupertinoSearchTextField(
                placeholder: tx('Ara', 'Search'),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: groups.isEmpty
                  ? Center(
                      child: Text(
                        tx('Sonuç bulunamadı', 'No results'),
                        style: TextStyle(
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.only(bottom: 40),
                      children: [
                        for (final g in groups)
                          IosGlassSection(
                            header: g.title,
                            children: [
                              for (final i in g.items)
                                _CheckRow(
                                  item: i,
                                  checked: i.name == widget.selected,
                                  onTap: () =>
                                      Navigator.of(context).pop(i.name),
                                ),
                            ],
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final _Item item;
  final bool checked;
  final VoidCallback onTap;

  const _CheckRow({
    required this.item,
    required this.checked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      leadingSize: 14,
      leadingToTitle: 24,
      leading: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: item.color,
          shape: BoxShape.circle,
          border: Border.all(
            color: CupertinoColors.separator.resolveFrom(context),
            width: 0.5,
          ),
        ),
      ),
      title: Text(tl(item.name)),
      subtitle: Text(
        item.subtitle,
        style: TextStyle(
          fontSize: 13,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
      trailing: checked
          ? Icon(
              CupertinoIcons.checkmark_alt,
              color: CupertinoTheme.of(context).primaryColor,
              size: 22,
            )
          : null,
      onTap: onTap,
    );
  }
}
