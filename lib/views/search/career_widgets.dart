import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../data/history.dart';
import '../../data/legends.dart';
import '../standings/detail_widgets.dart';
import '../standings/season_widgets.dart';
import '../../core/lang.dart';

Color _secondary(BuildContext c) =>
    CupertinoColors.secondaryLabel.resolveFrom(c);

/// Başlıklı sabit kart (verisi hazır bölümler için).
class CardSection extends StatelessWidget {
  final String title;
  final String? footer;
  final Widget child;
  const CardSection(
      {super.key, required this.title, required this.child, this.footer});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 14, bottom: 6),
              child: Text(title,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _secondary(context))),
            ),
            Container(
              width: double.infinity,
              decoration: cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: Text(footer!,
                    style: TextStyle(
                        fontSize: 12, height: 1.35, color: _secondary(context))),
              ),
          ],
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line();
  @override
  Widget build(BuildContext context) => Container(
      height: 0.5,
      margin: const EdgeInsets.only(left: 16),
      color: CupertinoColors.separator.resolveFrom(context));
}

/// Solda dar bir değer (yıl, sıra), ortada metin, sağda sonuç.
class HistoryRow extends StatelessWidget {
  final String lead, title;
  final String? subtitle, trailing;
  final Color? leadColor;
  const HistoryRow(this.lead, this.title,
      {super.key, this.subtitle, this.trailing, this.leadColor});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            SizedBox(
              width: 50,
              child: Text(lead,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: leadColor ?? _secondary(context),
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, height: 1.3)),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: TextStyle(
                            fontSize: 13, color: _secondary(context))),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              Text(trailing!,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ],
          ],
        ),
      );
}

/// Uzun geçmişlerde ilk satırları gösterir, gerisi dokununca açılır.
class ExpandableRows extends StatefulWidget {
  final List<Widget> rows;
  final int initial;
  const ExpandableRows(this.rows, {super.key, this.initial = 5});

  @override
  State<ExpandableRows> createState() => _ExpandableRowsState();
}

class _ExpandableRowsState extends State<ExpandableRows> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    // Bir iki satır için düğme koymaya değmez.
    final all = _open || widget.rows.length <= widget.initial + 1;
    final rows = all ? widget.rows : widget.rows.take(widget.initial).toList();
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const _Line(),
            rows[i],
          ],
          if (!all) ...[
            const _Line(),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 12),
              minimumSize: const Size(double.infinity, 44),
              onPressed: () => setState(() => _open = true),
              child: Text(tx('Tümünü göster (${widget.rows.length})',
                  'Show all (${widget.rows.length})'),
                  style: TextStyle(fontSize: 15, color: accentOf(context))),
            ),
          ],
        ],
      ),
    );
  }
}

const _gold = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFB8860B), darkColor: Color(0xFFE6B93D));

Widget _seasonRow(BuildContext context, CareerSeason s, {bool driver = true}) {
  final champion = s.position == 1;
  final detail =
      tx('${pointsTr(s.points)} puan${s.wins > 0 ? ' · ${s.wins} galibiyet' : ''}',
          '${pointsTr(s.points)} pts${s.wins > 0 ? ' · ${s.wins} ${s.wins == 1 ? 'win' : 'wins'}' : ''}');
  return HistoryRow(
    '${s.year}',
    driver ? s.team : detail,
    subtitle: driver ? detail : null,
    leadColor: champion ? _gold.resolveFrom(context) : null,
    trailing: champion
        ? tx('Şampiyon', 'Champion')
        : s.position == 0
            ? '—'
            : placeText(s.position),
  );
}

/// Efsane tanıtımı: kısa metin ve dönüm noktaları.
List<Widget> legendSections(Legend legend) => [
      CardSection(
        title: tx('Hakkında', 'About'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(tl(legend.about),
              style: const TextStyle(fontSize: 15, height: 1.45)),
        ),
      ),
      CardSection(
        title: tx('Dönüm Noktaları', 'Milestones'),
        child: ExpandableRows(
            [for (final (year, text) in legend.moments) HistoryRow(year, tl(text))],
            initial: 8),
      ),
    ];

/// Kariyer toplamları, ilkler ve sezon sezon sonuçlar.
List<Widget> careerSections(
    BuildContext context, DriverHistory h, F1History all,
    {required bool active}) {
  final titles = h.titles.toList();
  final rate = h.races == 0 ? 0.0 : h.wins * 100 / h.races;
  return [
    CardSection(
      title: tx('Kariyer', 'Career'),
      footer: tx('${active ? '${all.until} sezonu sonu itibarıyla. ' : ''}'
          'Pole, yarışa ilk sıradan başlama sayısıdır.',
          '${active ? 'As of the end of the ${all.until} season. ' : ''}Poles counts races started from first place.'),
      child: StatGrid([
        ('${h.races}', tx('Yarış', 'Races')),
        ('${h.wins}', tx('Galibiyet', 'Wins')),
        ('${h.podiums}', tx('Podyum', 'Podiums')),
        ('${h.poles}', tx('Pole', 'Poles')),
        ('${titles.length}', tx('Şampiyonluk', 'Titles')),
        (tx(percentText(decimalTr(rate)), '${decimalTr(rate)}%'), tx('Kazanma\noranı', 'Win\nrate')),
      ]),
    ),
    InfoCard(title: tx('İlkler ve Enler', 'Firsts and Bests'), rows: [
      if (h.firstRace != null) (tx('İlk yarış', 'First race'), h.firstRace!),
      if (h.firstWin != null) (tx('İlk galibiyet', 'First win'), h.firstWin!),
      if (h.wins > 1) (tx('Son galibiyet', 'Last win'), h.lastWin!),
      if (!active && h.lastRace != null) (tx('Son yarış', 'Last race'), h.lastRace!),
      if (h.bestTrack != null && h.bestTrack!.$2 > 1)
        (tx('En iyi pisti', 'Best circuit'), tx('${h.bestTrack!.$1} · ${h.bestTrack!.$2} galibiyet',
            '${tl(h.bestTrack!.$1)} · ${h.bestTrack!.$2} wins')),
      if (titles.isNotEmpty) (tx('Şampiyonluk', 'Titles'), titles.join(', ')),
    ]),
    if (h.seasons.isNotEmpty)
      CardSection(
        title: tx('Sezon Sezon', 'Season by Season'),
        child: ExpandableRows(
            [for (final s in h.seasons.reversed) _seasonRow(context, s)]),
      ),
  ];
}

/// Takımın tüm zamanlar bölümü.
List<Widget> teamHistorySections(
        BuildContext context, TeamHistory h, F1History all,
        {required bool active}) =>
    [
      CardSection(
        title: tx('Tarihçe', 'History'),
        footer: tx('${active ? '${all.until} sezonu sonu itibarıyla. ' : ''}'
            'Takımın bu adla yarıştığı dönemi kapsar. Pole, yarışa ilk '
            'sıradan başlama sayısıdır.',
            '${active ? 'As of the end of the ${all.until} season. ' : ''}Covers the period the team raced under this name. Poles counts races started from first place.'),
        child: StatGrid([
          ('${h.races}', tx('Yarış', 'Races')),
          ('${h.wins}', tx('Galibiyet', 'Wins')),
          ('${h.podiums}', tx('Podyum', 'Podiums')),
          ('${h.poles}', tx('Pole', 'Poles')),
          ('${h.titles.length}', tx('Takımlar\nşampiyonluğu', 'Constructors\'\ntitles')),
          ('${h.champions.length}', tx('Pilotlar\nşampiyonluğu', 'Drivers\'\ntitles')),
        ]),
      ),
      if (h.firstWin != null)
        InfoCard(title: tx('Galibiyetler', 'Wins'), rows: [
          (tx('İlk galibiyet', 'First win'), h.firstWin!),
          if (h.wins > 1) (tx('Son galibiyet', 'Last win'), h.lastWin!),
        ]),
      if (h.topDrivers.isNotEmpty)
        CardSection(
            title: tx('En Çok Kazanan Pilotları', 'Most Successful Drivers'),
            child: WinnerRanking(h.topDrivers)),
      if (h.champions.isNotEmpty)
        CardSection(
          title: tx('Dünya Şampiyonları', 'World Champions'),
          child: ExpandableRows([
            for (final (year, name) in h.champions.reversed)
              HistoryRow('$year', name),
          ]),
        ),
      if (h.seasons.isNotEmpty)
        CardSection(
          title: tx('Sezon Sezon', 'Season by Season'),
          child: ExpandableRows([
            for (final s in h.seasons.reversed)
              _seasonRow(context, s, driver: false),
          ]),
        ),
    ];

/// Sıra, ad ve galibiyet sayısı.
class WinnerRanking extends StatelessWidget {
  final List<(String, int)> items;
  const WinnerRanking(this.items, {super.key});

  @override
  Widget build(BuildContext context) => ExpandableRows([
        for (var i = 0; i < items.length; i++)
          HistoryRow('${i + 1}.', items[i].$1,
              trailing: tx('${items[i].$2} galibiyet',
                  '${items[i].$2} ${items[i].$2 == 1 ? 'win' : 'wins'}')),
      ]);
}

/// Fotoğraf ve ayrıntı için kaynak bağlantısı (Commons atfı burada).
class WikiLink extends StatelessWidget {
  final String url;
  const WikiLink(this.url, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: CupertinoButton(
          onPressed: () =>
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          child: Text(tx('Fotoğraf ve ayrıntılar: Wikipedia', 'Photo and details: Wikipedia'),
              style: TextStyle(fontSize: 14, color: accentOf(context))),
        ),
      );
}

/// Yerleşik geçmiş yüklenince bölümleri çizer; kayıt yoksa yer kaplamaz.
class HistorySections extends StatelessWidget {
  final List<Widget> Function(BuildContext, F1History) builder;
  const HistorySections(this.builder, {super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<F1History>(
        future: F1History.load(),
        builder: (context, snap) => snap.data == null
            ? const SizedBox.shrink()
            : Column(children: builder(context, snap.data!)),
      );
}
