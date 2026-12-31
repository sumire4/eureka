import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/haptics.dart';
import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../data/legends.dart';
import '../../data/team_profiles.dart';
import '../../widgets/app_image.dart';
import '../profile/profile_view.dart' show legibleColor;
import 'item_opener.dart';
import 'search_index.dart';
import '../../core/lang.dart';

class SearchView extends StatefulWidget {
  final FocusNode? focusNode;
  const SearchView({super.key, this.focusNode});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> with ItemOpener {
  static const _recentKey = 'search.recent';
  static const _recentMax = 6;

  final _text = TextEditingController();
  List<SearchItem> _recent = const [];
  SearchKind? _filter;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    _loadRecent();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final keys = (await SharedPreferences.getInstance())
            .getStringList(_recentKey) ??
        const [];
    if (!mounted) return;
    setState(() => _recent = [
          for (final k in keys)
            ...kSearchItems.where((i) => i.key == k).take(1),
        ]);
  }

  Future<void> _saveRecent(List<SearchItem> items) async {
    setState(() => _recent = items);
    await (await SharedPreferences.getInstance())
        .setStringList(_recentKey, [for (final i in items) i.key]);
  }

  Future<void> _open(SearchItem item) async {
    if (!await openItem(item, tx('Arama', 'Search'))) return;
    // Liste, sayfa üstünü kapattıktan sonra yer değiştirsin.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await _saveRecent([
      item,
      ..._recent.where((r) => r.key != item.key),
    ].take(_recentMax).toList());
    await retryStandings();
  }

  @override
  Widget build(BuildContext context) {
    final query = _text.text.trim();
    return CupertinoPageScaffold(
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics:
            const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: Text(tx('Arama', 'Search')),
            border: null,
            bottomMode: NavigationBarBottomMode.always,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(50),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: CupertinoSearchTextField(
                  controller: _text,
                  focusNode: widget.focusNode,
                  placeholder: tx('Pilot, takım veya pist', 'Driver, team or circuit'),
                  autocorrect: false,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: _filters()),
          if (query.isNotEmpty)
            ..._results(query)
          else if (_filter == null)
            ..._discover()
          else
            ..._browse(_filter!),
          // Yüzen alt bar için boşluk
          const SliverPadding(padding: EdgeInsets.only(bottom: 110)),
        ],
      ),
    );
  }

  Widget _filters() {
    Widget chip(String label, SearchKind? kind) {
      final selected = _filter == kind;
      final accent = accentOf(context);
      return Semantics(
        selected: selected,
        child: CupertinoButton(
          padding: const EdgeInsets.only(right: 8),
          minimumSize: const Size(0, 44),
          onPressed: () {
            Haptics.selectionClick();
            setState(() => _filter = kind);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.14)
                  : CupertinoColors.tertiarySystemFill.resolveFrom(context),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? accent
                        : CupertinoColors.label.resolveFrom(context))),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 2, 8, 0),
      child: Row(children: [
        chip(tx('Tümü', 'All'), null),
        for (final k in SearchKind.values) chip(k.title, k),
      ]),
    );
  }

  // ── Arama sonuçları ──

  List<Widget> _results(String query) {
    final groups = searchF1(query, _filter);
    if (groups.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 72, 32, 0),
            child: Column(children: [
              Icon(CupertinoIcons.search,
                  size: 40,
                  color: CupertinoColors.systemGrey3.resolveFrom(context)),
              const SizedBox(height: 12),
              Text(tx('“$query” için sonuç yok', 'No results for “$query”'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(tx('Yazımı kontrol et veya başka bir ad dene.',
                  'Check the spelling or try another name.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14,
                      color:
                          CupertinoColors.secondaryLabel.resolveFrom(context))),
            ]),
          ),
        ),
      ];
    }
    return [for (final (kind, items) in groups) ..._list(kind.title, items)];
  }

  List<Widget> _browse(SearchKind kind) {
    final all = kSearchItems.where((i) => i.kind == kind);
    return [
      ..._list(tx('Güncel', 'Current'), all.where((i) => i.current).toList()),
      ..._list(kind == SearchKind.circuit ? tx('Klasikler', 'Classics') : tx('Eski', 'Former'),
          all.where((i) => !i.current).toList()),
    ];
  }

  Widget _heading(String title, {VoidCallback? onClear}) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Row(children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4)),
          ),
          if (onClear != null)
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 28),
              onPressed: onClear,
              child: Text(tx('Temizle', 'Clear'),
                  style: TextStyle(fontSize: 14, color: accentOf(context))),
            ),
        ]),
      );

  /// Tek kart gibi görünen, satırları tembel kurulan liste.
  List<Widget> _list(String title, List<SearchItem> items,
          {VoidCallback? onClear}) =>
      [
        SliverToBoxAdapter(child: _heading(title, onClear: onClear)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: DecoratedSliver(
            decoration: cardDecoration(context),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => SearchRow(
                item: items[i],
                photo: photoOf(items[i]),
                divider: i > 0,
                onTap: () => _open(items[i]),
              ),
            ),
          ),
        ),
      ];

  // ── Boş arama: keşfet ──

  List<Widget> _discover() {
    List<SearchItem> of(SearchKind k) =>
        kSearchItems.where((i) => i.kind == k && i.current).toList();
    final legends = [
      for (final name in kLegends.keys)
        kSearchItems.firstWhere(
            (i) => i.kind == SearchKind.driver && i.name == name),
    ];
    return [
      if (_recent.isNotEmpty)
        ..._list(tx('Son Bakılanlar', 'Recently Viewed'), _recent,
            onClear: () => _saveRecent(const [])),
      _strip(tx('Pilotlar', 'Drivers'), of(SearchKind.driver)),
      _strip(tx('Takımlar', 'Teams'), of(SearchKind.team)),
      _strip(tx('Efsaneler', 'Legends'), legends),
      _strip(tx('Pistler', 'Circuits'), of(SearchKind.circuit)),
    ];
  }

  Widget _strip(String title, List<SearchItem> items) {
    // Yazı büyüyünce şerit de uzar.
    final text = MediaQuery.textScalerOf(context).scale(12) * 1.25 * 2;
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(title),
          SizedBox(
            height: 60 + 6 + text,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemExtent: 82,
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                // Pilotlarda soyadı yeterli.
                final label = item.shortLabel;
                return CupertinoButton(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.topCenter,
                  onPressed: () => _open(item),
                  child: Column(children: [
                    SearchAvatar(item: item, photo: photoOf(item), size: 60),
                    const SizedBox(height: 6),
                    Text(label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.2,
                            fontWeight: FontWeight.w500,
                            color: CupertinoColors.label.resolveFrom(context))),
                  ]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Fotoğraflı, iki satırlı kayıt satırı.
class SearchRow extends StatelessWidget {
  final SearchItem item;
  final String? photo;
  final bool divider;
  final VoidCallback onTap;
  const SearchRow(
      {super.key,
      required this.item,
      required this.photo,
      required this.divider,
      required this.onTap});

  @override
  Widget build(BuildContext context) => CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: Column(children: [
          if (divider)
            Container(
                height: 0.5,
                margin: const EdgeInsets.only(left: 66),
                color: CupertinoColors.separator.resolveFrom(context)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(children: [
              SearchAvatar(item: item, photo: photo, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                            color: CupertinoColors.label.resolveFrom(context))),
                    Text(item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            color: CupertinoColors.secondaryLabel
                                .resolveFrom(context))),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const CupertinoListTileChevron(),
            ]),
          ),
        ]),
      );
}

/// Pilot fotoğrafı, takım logosu veya pist çizimi.
class SearchAvatar extends StatelessWidget {
  final SearchItem item;
  final String? photo;
  final double size;
  const SearchAvatar(
      {super.key, required this.item, required this.photo, required this.size});

  @override
  Widget build(BuildContext context) {
    final color = legibleColor(context, item.color);
    final icon = Icon(
        switch (item.kind) {
          SearchKind.driver => CupertinoIcons.person_fill,
          SearchKind.team => CupertinoIcons.flag_fill,
          SearchKind.circuit => CupertinoIcons.map_fill,
        },
        size: size * 0.45,
        color: color);

    final (url, plate) = switch (item.kind) {
      SearchKind.driver => (photo, false),
      SearchKind.team => (
          item.current ? teamProfileOf(item.name)?.logo : null,
          true
        ),
      SearchKind.circuit => (item.circuit!.mapUrl, true),
    };
    final hasImage = (url ?? '').isNotEmpty;
    return Container(
      width: size,
      height: size,
      padding: plate && hasImage
          ? EdgeInsets.all(size * (item.kind == SearchKind.team ? 0.2 : 0.08))
          : null,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Logo ve haritalar koyu çizgili; açık zemin iki modda da okunur.
        color: plate && hasImage
            ? CupertinoColors.white
            : color.withValues(alpha: 0.16),
        border: plate && hasImage
            ? Border.all(
                width: 0.6, color: CupertinoColors.separator.resolveFrom(context))
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImage
          ? AppImage(url!,
              width: size,
              height: size,
              fit: plate ? BoxFit.contain : BoxFit.cover,
              alignment: plate ? Alignment.center : photoAlignment(item.name),
              errorBuilder: (_, _, _) => icon)
          : icon,
    );
  }
}
