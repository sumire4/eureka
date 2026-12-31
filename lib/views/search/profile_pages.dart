import 'package:flutter/cupertino.dart';

import '../../core/theme/app_surface.dart';
import '../../data/f1_circuits.dart';
import '../../data/f1_grid.dart';
import '../../data/history.dart';
import '../../data/legends.dart';
import '../../widgets/app_image.dart';
import '../news/circuit_coordinates.dart';
import '../news/circuit_navigation_card.dart';
import '../profile/profile_view.dart' show legibleColor;
import '../standings/detail_widgets.dart';
import '../standings/driver_detail_view.dart' show nations;
import '../standings/season_widgets.dart';
import 'career_widgets.dart';
import '../../core/lang.dart';
import '../../widgets/favorite_button.dart';
import 'search_index.dart';

/// Türkçe ülke adı → bayrak kodu (pist kartları).
const _countryCodes = {
  'Avustralya': 'au', 'Çin': 'cn', 'Japonya': 'jp', 'Bahreyn': 'bh',
  'Suudi Arabistan': 'sa', 'ABD': 'us', 'Kanada': 'ca', 'Monako': 'mc',
  'İspanya': 'es', 'Portekiz': 'pt', 'Avusturya': 'at',
  'Birleşik Krallık': 'gb', 'Belçika': 'be', 'Macaristan': 'hu',
  'Hollanda': 'nl', 'İtalya': 'it', 'Azerbaycan': 'az', 'Türkiye': 'tr',
  'Malezya': 'my', 'Singapur': 'sg', 'Meksika': 'mx', 'Brezilya': 'br',
  'Katar': 'qa', 'Abu Dabi': 'ae', 'Almanya': 'de', 'Fransa': 'fr',
  'Hindistan': 'in', 'Güney Kore': 'kr', 'Rusya': 'ru', 'Güney Afrika': 'za',
  'Arjantin': 'ar', 'İsveç': 'se',
};

class CountryFlag extends StatelessWidget {
  final String? code;
  const CountryFlag(this.code, {super.key});
  CountryFlag.of(String country, {super.key}) : code = _countryCodes[country];

  @override
  Widget build(BuildContext context) => code == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: AppImage('https://flagcdn.com/w40/$code.png',
                width: 21, height: 14, fit: BoxFit.cover),
          ),
        );
}

class _Page extends StatelessWidget {
  final String title;
  final SearchKind kind;
  final String? backTitle;
  final List<Widget> Function(BuildContext, F1History) sections;
  const _Page(this.kind, this.title, this.backTitle, this.sections);

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text(tl(title), maxLines: 1, overflow: TextOverflow.ellipsis),
          previousPageTitle: backTitle ?? tx('Arama', 'Search'),
          trailing: FavoriteButton(kind, title),
        ),
        child: SafeArea(
          bottom: false,
          child: FutureBuilder<F1History>(
            future: F1History.load(),
            builder: (context, snap) => snap.data == null
                ? const Center(child: CupertinoActivityIndicator(radius: 14))
                : ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(top: 12, bottom: 48),
                    children: sections(context, snap.data!),
                  ),
          ),
        ),
      );
}

/// Eski pilot profili. Efsanelerde tanıtım metni de bulunur.
class LegacyDriverView extends StatelessWidget {
  final String name;
  final String? backTitle;
  const LegacyDriverView(this.name, {super.key, this.backTitle});

  @override
  Widget build(BuildContext context) {
    final driver = kLegacyDrivers.where((d) => d.name == name).firstOrNull;
    final team = driver?.team ?? teamOfDriver(name) ?? '';
    final color = legibleColor(context, teamColor(team));
    final legend = kLegends[name];
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return _Page(SearchKind.driver, name, backTitle, (context, all) {
      final h = all.drivers[name];
      final nation = nations[h?.nationality];
      final born = h?.born;
      final placeholder = Icon(CupertinoIcons.person_fill,
          size: 46, color: CupertinoColors.systemGrey3.resolveFrom(context));
      return [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(context),
          child: Row(children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.18),
                border: Border.all(color: color, width: 2.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: h?.photo == null
                  ? placeholder
                  : AppImage(h!.photo!,
                      width: 84,
                      height: 84,
                      fit: BoxFit.cover,
                      alignment: photoAlignment(name),
                      errorBuilder: (_, _, _) => placeholder),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 21,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5)),
                  const SizedBox(height: 3),
                  Text(team,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: color)),
                  const SizedBox(height: 7),
                  Row(children: [
                    CountryFlag(nation?.$1),
                    if (driver != null)
                      Flexible(
                        child: Text('${driver.from}–${driver.to}',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: secondary)),
                      ),
                  ]),
                ],
              ),
            ),
          ]),
        ),
        if (legend != null) ...legendSections(legend),
        if (h != null) ...[
          ...careerSections(context, h, all, active: driver == null),
          InfoCard(title: tx('Pilot', 'Driver'), rows: [
            if (nation != null) (tx('Ülke', 'Country'), nation.$2),
            if (born != null)
              (
                tx('Doğum tarihi', 'Date of birth'),
                fullDate(born)
              ),
            if (h.number != null) (tx('Yarış numarası', 'Race number'), h.number!),
          ]),
          if (h.wiki != null) WikiLink(h.wiki!),
        ],
      ];
    });
  }
}

/// Eski takım profili (güncel takımda sıralama yüklenemezse de kullanılır).
class LegacyTeamView extends StatelessWidget {
  final String name;
  final String? backTitle;
  const LegacyTeamView(this.name, {super.key, this.backTitle});

  @override
  Widget build(BuildContext context) {
    final team =
        kF1Teams.followedBy(kLegacyTeams).firstWhere((t) => t.name == name);
    final color = legibleColor(context, team.color);
    return _Page(SearchKind.team, name, backTitle, (context, all) {
      final h = all.teams[name];
      return [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(context),
          child: Row(children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.18),
                border: Border.all(color: color, width: 2.5),
              ),
              child: Icon(CupertinoIcons.flag_fill, color: color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5)),
                  if (team.years != null) ...[
                    const SizedBox(height: 3),
                    Text(team.years!,
                        style: TextStyle(
                            fontSize: 14,
                            color: CupertinoColors.secondaryLabel
                                .resolveFrom(context))),
                  ],
                ],
              ),
            ),
          ]),
        ),
        if (h != null)
          ...teamHistorySections(context, h, all, active: team.years == null),
      ];
    });
  }
}

/// Pist profili: harita, ölçüler, son kazananlar ve en başarılılar.
class CircuitView extends StatelessWidget {
  final F1Circuit circuit;
  final String? backTitle;
  const CircuitView(this.circuit, {super.key, this.backTitle});

  @override
  Widget build(BuildContext context) {
    final c = circuit;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return _Page(SearchKind.circuit, c.name, backTitle, (context, all) {
      final h = all.circuits[c.name];
      final key = c.keys.firstOrNull ?? c.name;
      return [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tl(c.name),
                  style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5)),
              const SizedBox(height: 5),
              Row(children: [
                CountryFlag.of(c.country),
                Flexible(
                  child: Text(tl(c.country),
                      style: TextStyle(fontSize: 14, color: secondary)),
                ),
              ]),
              if (c.mapUrl != null) ...[
                const SizedBox(height: 14),
                // Harita çizgileri koyu olduğu için zemin iki modda da açık.
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    color: const Color(0xFFF2F2F7),
                    padding: const EdgeInsets.all(12),
                    child: AppImage(c.mapUrl!,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                            child: Icon(CupertinoIcons.map,
                                size: 44, color: Color(0xFFC7C7CC)))),
                  ),
                ),
              ],
            ],
          ),
        ),
        CardSection(
          title: tx('Pist', 'Circuit'),
          child: StatGrid([
            if (c.lengthKm != null) ...[
              ('${decimalText(c.lengthKm!.toStringAsFixed(3))} km', tx('Uzunluk', 'Length')),
              ('${c.laps}', tx('Tur', 'Laps')),
              ('~${c.distanceKm!.round()} km', tx('Yarış mesafesi', 'Race distance')),
            ],
            ('${h?.first ?? c.firstGp}', tx('İlk Grand Prix', 'First Grand Prix')),
            if (h != null) ...[
              ('${h.races}', tx('Yapılan yarış', 'Races held')),
              ('${h.last}', tx('Son yarış', 'Last race')),
            ],
          ]),
        ),
        if (h != null) ...[
          CardSection(
            title: tx('Son Kazananlar', 'Recent Winners'),
            child: ExpandableRows([
              for (final (year, driver, team) in h.winners)
                HistoryRow('$year', driver, subtitle: team),
            ]),
          ),
          CardSection(
              title: tx('En Çok Kazanan Pilotlar', 'Most Successful Drivers'),
              child: WinnerRanking(h.topDrivers)),
          CardSection(
              title: tx('En Çok Kazanan Takımlar', 'Most Successful Teams'),
              child: WinnerRanking(h.topTeams)),
        ],
        if (CircuitCoordinates.find(key, '') != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: CircuitNavigationCard(
                circuitName: key, countryName: c.country, meetingName: ''),
          ),
      ];
    });
  }
}
