import 'package:flutter/cupertino.dart';

import '../../data/f1_circuits.dart';
import '../../data/f1_grid.dart';
import '../../services/profile_store.dart';
import '../../widgets/liquid_glass_list.dart';
import 'profile_view.dart' show ValueTrailing, legibleColor;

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
      _Group('Güncel Pilotlar', [
        for (final t in teams)
          for (final d in t.drivers) _Item(d, t.name, t.color),
      ]),
      era("2010 ve Sonrası", (y) => y >= 2010),
      era("1990'lar ve 2000'ler", (y) => y >= 1990 && y < 2010),
      era("1970'ler ve 1980'ler", (y) => y >= 1970 && y < 1990),
      era("1950'ler ve 1960'lar", (y) => y < 1970),
    ];
  }

  static List<_Group> _teamGroups() => [
    _Group('Güncel Takımlar', [
      for (final t in kF1Teams) _Item(t.name, t.drivers.join(' · '), t.color),
    ]),
    _Group('Eski Takımlar', [
      for (final t in kLegacyTeams) _Item(t.name, t.years!, t.color),
    ]),
  ];

  static List<_Group> _circuitGroups() {
    _Item item(F1Circuit c) => _Item(
      c.name,
      '${c.country} · İlk GP ${c.firstGp}',
      const Color(0xFFE10600),
    );
    return [
      _Group('Güncel Pistler', [
        for (final c in kCircuits.where((c) => c.isCurrent)) item(c),
      ]),
      _Group('Klasik Pistler', [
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
        header: 'Favoriler',
        footer: 'Avatarının rengi favori takımına göre belirlenir.',
        children: [
          IosGlassTile(
            icon: CupertinoIcons.person_fill,
            iconColor: legibleColor(
              context,
              teamColor(teamOfDriver(store.favoriteDriver) ?? ''),
            ),
            title: 'Pilot',
            trailing: ValueTrailing(store.favoriteDriver),
            onTap: () => _pick(
              context,
              title: 'Favori Pilot',
              selected: store.favoriteDriver,
              groups: _driverGroups(store.favoriteTeam),
              onPicked: store.setDriver,
            ),
          ),
          IosGlassTile(
            icon: CupertinoIcons.flag_fill,
            iconColor: legibleColor(context, teamColor(store.favoriteTeam)),
            title: 'Takım',
            trailing: ValueTrailing(store.favoriteTeam),
            onTap: () => _pick(
              context,
              title: 'Favori Takım',
              selected: store.favoriteTeam,
              groups: _teamGroups(),
              onPicked: store.setTeam,
            ),
          ),
          IosGlassTile(
            icon: CupertinoIcons.map_pin_ellipse,
            title: 'Pist',
            trailing: ValueTrailing(store.favoriteCircuit),
            onTap: () => _pick(
              context,
              title: 'Favori Pist',
              selected: store.favoriteCircuit,
              groups: _circuitGroups(),
              onPicked: store.setCircuit,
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

/// Türkçe ve aksanlı harfleri yok sayarak arama yapar ("hakkinen" → Häkkinen).
String _fold(String s) {
  const map = {
    'ı': 'i',
    'ğ': 'g',
    'ü': 'u',
    'ş': 's',
    'ö': 'o',
    'ç': 'c',
    'ä': 'a',
    'é': 'e',
    'á': 'a',
    'ã': 'a',
    'í': 'i',
  };
  final lower = s.replaceAll('İ', 'i').replaceAll('I', 'i').toLowerCase();
  return lower.split('').map((c) => map[c] ?? c).join();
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
    final q = _fold(_query.trim());
    final groups = [
      for (final g in widget.groups)
        _Group(g.title, [
          for (final i in g.items)
            if (q.isEmpty || _fold('${i.name} ${i.subtitle}').contains(q)) i,
        ]),
    ].where((g) => g.items.isNotEmpty).toList();

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.title),
        previousPageTitle: 'Geri',
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: CupertinoSearchTextField(
                placeholder: 'Ara',
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: groups.isEmpty
                  ? Center(
                      child: Text(
                        'Sonuç bulunamadı',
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
      title: Text(item.name),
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
