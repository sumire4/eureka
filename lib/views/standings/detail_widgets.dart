import 'package:flutter/cupertino.dart';

import '../../core/theme/app_surface.dart';
import '../../data/team_profiles.dart';
import '../../widgets/app_image.dart';
import 'car_detail_view.dart';
import '../../core/lang.dart';

/// Şampiyona sırası, puan ve galibiyet şeridi.
class StandingMetrics extends StatelessWidget {
  final String position, points, wins;
  const StandingMetrics(
      {super.key,
      required this.position,
      required this.points,
      required this.wins});

  @override
  Widget build(BuildContext context) {
    Widget cell(String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: cardDecoration(context, radius: 18),
            child: Column(
              children: [
                FittedBox(
                  child: Text(value,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6)),
                ),
                const SizedBox(height: 2),
                Text(label,
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: 12,
                        color:
                            CupertinoColors.secondaryLabel.resolveFrom(context))),
              ],
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          cell(placeText(position), tx('Şampiyona', 'Championship')),
          const SizedBox(width: 10),
          cell(points, tx('Puan', 'Points')),
          const SizedBox(width: 10),
          cell(wins, tx('Galibiyet', 'Wins')),
        ],
      ),
    );
  }
}

/// Araç kartı; dokununca telemetri ekranı açılır.
class TeamCarCard extends StatelessWidget {
  final TeamProfile team;
  final String teamName;
  final Color color;

  /// Telemetrisi gösterilecek pilot; null ise telemetri bölümü gizlenir.
  final String? driverNumber;

  const TeamCarCard({
    super.key,
    required this.team,
    required this.teamName,
    required this.color,
    required this.driverNumber,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => Navigator.of(context).push(CupertinoPageRoute(
          builder: (_) => CarDetailView(
            team: team,
            teamName: teamName,
            teamColor: color,
            driverNumber: driverNumber,
          ),
        )),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(context),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(team.car,
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color:
                                    CupertinoColors.label.resolveFrom(context))),
                        Text(team.powerUnit,
                            style: TextStyle(fontSize: 13, color: secondary)),
                      ],
                    ),
                  ),
                  const CupertinoListTileChevron(),
                ],
              ),
              const SizedBox(height: 12),
              AppImage(
                team.carImage,
                height: 84,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => SizedBox(
                  height: 84,
                  child: Icon(CupertinoIcons.car_detailed,
                      size: 48,
                      color: CupertinoColors.systemGrey3.resolveFrom(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Etiket solda, değer sağda bilgi satırları.
class InfoCard extends StatelessWidget {
  final String title;
  final List<(String, String)> rows;
  const InfoCard({super.key, required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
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
                    color: secondary)),
          ),
          Container(
            decoration: cardDecoration(context),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    Container(
                        height: 0.5,
                        margin: const EdgeInsets.only(left: 16),
                        color: CupertinoColors.separator.resolveFrom(context)),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    child: Row(
                      children: [
                        Flexible(
                            child: Text(tl(rows[i].$1),
                                style: const TextStyle(fontSize: 15))),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(tl(rows[i].$2),
                              textAlign: TextAlign.right,
                              style: TextStyle(fontSize: 15, color: secondary)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
