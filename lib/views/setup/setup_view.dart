import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;

import '../../core/haptics.dart';
import '../../core/lang.dart';
import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../data/f1_grid.dart';
import '../../services/favorites_store.dart';
import '../../services/feed_store.dart';
import '../../services/profile_store.dart';
import '../../widgets/language_flag.dart';
import '../search/item_opener.dart';
import '../search/search_index.dart';
import '../search/search_view.dart';

/// İlk açılışta ve çıkış yapınca görünen kurulum: dil, ad, favori takım,
/// pilot, pist ve karşılama.
class SetupView extends StatefulWidget {
  const SetupView({super.key});

  @override
  State<SetupView> createState() => _SetupViewState();
}

class _SetupViewState extends State<SetupView> with ItemOpener {
  static const _last = 5;
  static const _slide = Duration(milliseconds: 420);

  final _store = ProfileStore.instance;
  final _pages = PageController();
  late final _name = TextEditingController(text: _store.name)
    ..addListener(() => setState(() {}));
  final _picked = <SearchKind, String>{};
  int _step = 0;
  bool _saving = false;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _ready => switch (_step) {
        1 => _name.text.trim().isNotEmpty,
        2 => _picked[SearchKind.team] != null,
        3 => _picked[SearchKind.driver] != null,
        4 => _picked[SearchKind.circuit] != null,
        _ => true,
      };

  void _go(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
    _pages.animateToPage(step, duration: _slide, curve: Curves.easeInOutCubic);
  }

  void _next() {
    if (!_ready || _saving) return;
    Haptics.lightImpact();
    _step == _last ? _finish() : _go(_step + 1);
  }

  Future<void> _finish() async {
    _saving = true;
    await FavoritesStore.instance.startWith([
      for (final k in [SearchKind.driver, SearchKind.team, SearchKind.circuit])
        '${k.name}:${_picked[k]}',
    ]);
    // İngilizce kuran, haberleri de İngilizce görsün; Ayarlar'dan değişir.
    if (isEnglish && FeedStore.instance.homeUrl == kDefaultFeed.url) {
      await FeedStore.instance.setHome(kEnglishFeed.url);
    }
    await _store.completeSetup(
      name: _name.text,
      team: _picked[SearchKind.team]!,
      driver: _picked[SearchKind.driver]!,
      circuit: _picked[SearchKind.circuit]!,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _go(_step - 1);
      },
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemBackground,
        child: SafeArea(
          child: Column(children: [
            _topBar(),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                // Sonraki adımın fotoğraf ve haritaları önceden yüklensin.
                allowImplicitScrolling: true,
                children: [
                  _hello(),
                  _namePage(),
                  _PickPage(
                    icon: CupertinoIcons.flag_fill,
                    title: tx('Favori Takımınız', 'Your Favourite Team'),
                    text: tx('Avatarınızın rengi takımınıza göre belirlenir.',
                        'Your avatar takes the colour of your team.'),
                    kind: SearchKind.team,
                    selected: _picked[SearchKind.team],
                    photo: photoOf,
                    onPick: _pick,
                  ),
                  _PickPage(
                    icon: Icons.sports_motorsports,
                    title: tx('Favori Pilotunuz', 'Your Favourite Driver'),
                    text: tx('Eski pilotları da arayabilirsiniz.',
                        'You can search for former drivers too.'),
                    kind: SearchKind.driver,
                    firstTeam: _picked[SearchKind.team],
                    selected: _picked[SearchKind.driver],
                    photo: photoOf,
                    onPick: _pick,
                  ),
                  _PickPage(
                    icon: CupertinoIcons.map_fill,
                    title: tx('Favori Pistiniz', 'Your Favourite Circuit'),
                    text: tx('Güncel ve klasik pistler arasından seçin.',
                        'Choose from current and classic circuits.'),
                    kind: SearchKind.circuit,
                    selected: _picked[SearchKind.circuit],
                    photo: photoOf,
                    onPick: _pick,
                  ),
                  _welcome(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  color: accentOf(context),
                  disabledColor:
                      CupertinoColors.tertiarySystemFill.resolveFrom(context),
                  borderRadius: BorderRadius.circular(16),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  onPressed: _ready ? _next : null,
                  child: Text(
                    _step == 0
                        ? tx('Başla', 'Get Started')
                        : _step == _last
                            ? tx('Eureka\'yı Kullanmaya Başla', 'Start Using Eureka')
                            : tx('Devam', 'Continue'),
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: _ready
                            ? CupertinoColors.white
                            : CupertinoColors.tertiaryLabel
                                .resolveFrom(context)),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _pick(SearchKind kind, String name) {
    Haptics.selectionClick();
    setState(() => _picked[kind] = name);
  }

  /// Geri düğmesi ve adım noktaları.
  Widget _topBar() => SizedBox(
        height: 48,
        child: Stack(children: [
          if (_step > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                onPressed: () => _go(_step - 1),
                child: Icon(CupertinoIcons.back,
                    size: 28,
                    semanticLabel: tx('Geri', 'Back'),
                    color: accentOf(context)),
              ),
            ),
          if (_step > 0 && _step < _last)
            Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 1; i < _last; i++)
                  AnimatedContainer(
                    duration: _slide,
                    curve: Curves.easeInOutCubic,
                    width: i == _step ? 22 : 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i <= _step
                          ? accentOf(context)
                          : CupertinoColors.systemGrey4.resolveFrom(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ]),
            ),
        ]),
      );

  Widget _hello() => _Centered(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Image.asset('logo/eureka.png', width: 112, height: 112),
        ),
        const SizedBox(height: 28),
        Text(tx('Merhaba', 'Hello'),
            style: const TextStyle(
                fontSize: 46,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.4)),
        const SizedBox(height: 8),
        _Subtitle(tx('Formula 1 haberleri, puan durumu ve yarış analizleri tek yerde.',
            'Formula 1 news, standings and race analysis in one place.')),
        const SizedBox(height: 36),
        DecoratedBox(
          decoration: _fieldDecoration(context),
          child: Column(children: [
            for (final (i, l) in AppLanguage.values.indexed) ...[
              if (i > 0)
                Container(
                    height: 0.5,
                    margin: const EdgeInsets.only(left: 62),
                    color: CupertinoColors.separator.resolveFrom(context)),
              CupertinoListTile(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                leadingSize: 30,
                leading: LanguageFlag(l, height: 20),
                title: Text(l.label),
                trailing: l == _store.language
                    ? Icon(CupertinoIcons.checkmark_alt,
                        size: 22, color: accentOf(context))
                    : const SizedBox(width: 22),
                onTap: () {
                  Haptics.selectionClick();
                  setState(() => _store.setLanguage(l));
                },
              ),
            ],
          ]),
        ),
      ]);

  Widget _namePage() => _Centered(children: [
        _Header(
          icon: CupertinoIcons.person_crop_circle_fill,
          title: tx('Adınız Nedir?', 'What\'s Your Name?'),
          text: tx('Yalnızca bu cihazda saklanır.', 'It is kept only on this device.'),
        ),
        const SizedBox(height: 28),
        CupertinoTextField(
          controller: _name,
          placeholder: tx('Adınız', 'Your name'),
          maxLength: 32,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _next(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: _fieldDecoration(context),
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: CupertinoColors.label.resolveFrom(context)),
        ),
      ]);

  Widget _welcome() {
    final color = teamColor(_picked[SearchKind.team] ?? '');
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final features = [
      (CupertinoIcons.news_solid, tx('Haberler', 'News'),
          tx('Seçtiğiniz kaynaktan güncel haberler', 'The latest from the source you choose')),
      (CupertinoIcons.chart_bar_alt_fill, tx('Sıralamalar', 'Standings'),
          tx('Pilot ve takımların yarış yarış sezonu', 'Every driver and team, race by race')),
      (CupertinoIcons.sparkles, tx('Yarış Analizi', 'Race Analysis'),
          tx('Tempo, lastik ve strateji verileri', 'Pace, tyre and strategy data')),
      (CupertinoIcons.star_fill, tx('Favoriler', 'Favourites'),
          tx('Yıldızladıklarınız Hesap sayfasında', 'Everything you star, on your Account page')),
    ];
    return _Centered(children: [
      _PopIn(
        play: _step == _last,
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accentOf(context).withValues(alpha: 0.14),
          ),
          child: Icon(CupertinoIcons.checkmark_seal_fill,
              size: 54, color: accentOf(context)),
        ),
      ),
      const SizedBox(height: 20),
      Text(tx('Hoş Geldiniz', 'Welcome'),
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 36, fontWeight: FontWeight.w700, letterSpacing: -1.1)),
      const SizedBox(height: 4),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                    width: 0.5,
                    color: CupertinoColors.separator.resolveFrom(context)))),
        const SizedBox(width: 7),
        Flexible(
          child: Text(_name.text.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w500, color: secondary)),
        ),
      ]),
      const SizedBox(height: 30),
      for (final (icon, title, text) in features)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            SizedBox(
                width: 44, child: Icon(icon, size: 29, color: accentOf(context))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  Text(text,
                      style: TextStyle(
                          fontSize: 14, height: 1.3, color: secondary)),
                ],
              ),
            ),
          ]),
        ),
    ]);
  }
}

BoxDecoration _fieldDecoration(BuildContext context) => BoxDecoration(
      color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
      borderRadius: BorderRadius.circular(16),
    );

/// Sığarsa ortalar, sığmazsa (büyük yazı, klavye) kayar.
class _Centered extends StatelessWidget {
  final List<Widget> children;
  const _Centered({required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [...children, const SizedBox(height: 24)],
            ),
          ),
        ),
      );
}

class _Subtitle extends StatelessWidget {
  final String text;
  const _Subtitle(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: TextAlign.center,
      style: TextStyle(
          fontSize: 16,
          height: 1.35,
          color: CupertinoColors.secondaryLabel.resolveFrom(context)));
}

class _Header extends StatelessWidget {
  final IconData icon;
  final String title, text;
  const _Header({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) => Column(children: [
        Icon(icon, size: 62, color: accentOf(context)),
        const SizedBox(height: 14),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.9)),
        const SizedBox(height: 6),
        _Subtitle(text),
      ]);
}

/// Sayfa görününce simge yaylanarak belirir.
class _PopIn extends StatelessWidget {
  final bool play;
  final Widget child;
  const _PopIn({required this.play, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: play ? 1 : 0.4,
        duration: const Duration(milliseconds: 700),
        curve: const Interval(0.35, 1, curve: Curves.easeOutBack),
        child: child,
      );
}

/// Aranabilir seçim ızgarası; boş aramada güncel olanlar görünür.
class _PickPage extends StatefulWidget {
  final IconData icon;
  final String title, text;
  final SearchKind kind;

  /// Bu takımın pilotları başta gösterilir.
  final String? firstTeam;
  final String? selected;
  final String? Function(SearchItem) photo;
  final void Function(SearchKind, String) onPick;
  const _PickPage({
    required this.icon,
    required this.title,
    required this.text,
    required this.kind,
    required this.selected,
    required this.photo,
    required this.onPick,
    this.firstTeam,
  });

  @override
  State<_PickPage> createState() => _PickPageState();
}

class _PickPageState extends State<_PickPage>
    with AutomaticKeepAliveClientMixin {
  String _query = '';

  @override
  bool get wantKeepAlive => true;

  List<SearchItem> _items() {
    if (_query.trim().isNotEmpty) {
      return searchF1(_query, widget.kind).firstOrNull?.$2 ?? const [];
    }
    final current =
        kSearchItems.where((i) => i.kind == widget.kind && i.current).toList();
    final team = widget.firstTeam;
    final items = team == null || widget.kind != SearchKind.driver
        ? current
        : [
            ...current.where((i) => i.subtitle == team),
            ...current.where((i) => i.subtitle != team),
          ];
    // Aramayla seçilen eski kayıt, arama silinince kaybolmasın.
    final picked = widget.selected;
    return [
      if (picked != null && !items.any((i) => i.name == picked))
        ...kSearchItems
            .where((i) => i.kind == widget.kind && i.name == picked)
            .take(1),
      ...items,
    ];
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final items = _items();
    final scale = MediaQuery.textScalerOf(context);
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
            child: Column(children: [
              _Header(icon: widget.icon, title: widget.title, text: widget.text),
              const SizedBox(height: 18),
              CupertinoSearchTextField(
                placeholder: tx('Ara', 'Search'),
                autocorrect: false,
                borderRadius: BorderRadius.circular(12),
                onChanged: (v) => setState(() => _query = v),
              ),
            ]),
          ),
        ),
        if (items.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 32),
              child: _Subtitle(tx('Sonuç bulunamadı', 'No results')),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 60 + 34 + scale.scale(13) * 1.25 * 2,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) => _PickCard(
                item: items[i],
                photo: widget.photo(items[i]),
                selected: items[i].name == widget.selected,
                onTap: () => widget.onPick(widget.kind, items[i].name),
              ),
            ),
          ),
      ],
    );
  }
}

class _PickCard extends StatelessWidget {
  final SearchItem item;
  final String? photo;
  final bool selected;
  final VoidCallback onTap;
  const _PickCard(
      {required this.item,
      required this.photo,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = accentOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            height: double.infinity,
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
            decoration: cardDecoration(context, radius: 18).copyWith(
              color: selected
                  ? accent.withValues(alpha: 0.10)
                  : CupertinoColors.secondarySystemBackground
                      .resolveFrom(context),
              boxShadow: const [],
              border: Border.all(
                  width: 2, color: selected ? accent : const Color(0x00000000)),
            ),
            child: Column(children: [
              SearchAvatar(item: item, photo: photo, size: 60),
              Expanded(
                child: Center(
                  child: Text(item.label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: CupertinoColors.label.resolveFrom(context))),
                ),
              ),
            ]),
          ),
          if (selected)
            Positioned(
              right: 7,
              top: 7,
              child: Icon(CupertinoIcons.checkmark_circle_fill,
                  size: 21, color: accent),
            ),
        ]),
      ),
    );
  }
}
