import 'package:flutter/cupertino.dart';

import '../../core/theme/app_surface.dart';
import '../../data/team_profiles.dart';
import '../../services/season_stats.dart';
import '../../widgets/app_image.dart';
import '../ai/race_analysis_data.dart' show OpenF1;
import 'detail_widgets.dart';
import 'season_widgets.dart';
import '../../core/lang.dart';

/// Aracın künyesi, 2026 kuralları ve son yarıştaki en hızlı anı.
class CarDetailView extends StatefulWidget {
  final TeamProfile team;
  final String teamName;
  final Color teamColor;
  final String? driverNumber;

  const CarDetailView({
    super.key,
    required this.team,
    required this.teamName,
    required this.teamColor,
    required this.driverNumber,
  });

  @override
  State<CarDetailView> createState() => _CarDetailViewState();
}

class _CarDetailViewState extends State<CarDetailView> {
  late final Future<List<(String, String)>?> _telemetry =
      _load().then((v) => v, onError: (_) => null);

  Future<List<(String, String)>?> _load() async {
    final number = widget.driverNumber ?? '';
    if (number.isEmpty) return null;
    final season = await SeasonStats.instance.season();
    int value(Map row, String key) => (row[key] as num?)?.toInt() ?? 0;

    // Yalnızca yüksek hız örnekleri: tüm yarışın verisi 5 MB'ı aşıyor.
    for (final min in [320, 290]) {
      final rows = await OpenF1.instance.get('car_data', {
        'session_key': '${season.raceKeys.last}',
        'driver_number': number,
        'speed>': '$min',
      });
      if (rows.isEmpty) continue;
      final top = rows
          .reduce((a, b) => value(b, 'speed') > value(a, 'speed') ? b : a);
      return [
        ('${value(top, 'speed')}', tx('Hız (km/sa)', 'Speed (km/h)')),
        ('${value(top, 'rpm')}', tx('Motor devri', 'Engine rpm')),
        ('${value(top, 'n_gear')}', tx('Vites', 'Gear')),
      ];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final team = widget.team;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(team.car),
        previousPageTitle: tx('Geri', 'Back'),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: 12, bottom: 48),
          children: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              decoration: cardDecoration(context),
              child: Column(
                children: [
                  Text(team.car,
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6)),
                  Text(widget.teamName,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: widget.teamColor)),
                  const SizedBox(height: 18),
                  AppImage(
                    team.carImage,
                    height: 96,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => SizedBox(
                      height: 96,
                      child: Icon(CupertinoIcons.car_detailed,
                          size: 60,
                          color:
                              CupertinoColors.systemGrey3.resolveFrom(context)),
                    ),
                  ),
                ],
              ),
            ),
            SeasonSection(
              title: tx('Son Yarıştaki En Hızlı Anı', 'Fastest Moment of the Last Race'),
              future: _telemetry,
              loadingHeight: 78,
              builder: (_, stats) => StatGrid(stats),
            ),
            InfoCard(title: tx('Araç', 'Car'), rows: [
              (tx('Şasi', 'Chassis'), team.car),
              (tx('Güç ünitesi', 'Power unit'), team.powerUnit),
            ]),
            InfoCard(title: tx('2026 Teknik Kuralları', '2026 Technical Rules'), rows: [
              (tx('Motor', 'Engine'), tx('1.6 litre V6 turbo hibrit', '1.6-litre V6 turbo hybrid')),
              (tx('Elektrik gücü', 'Electric power'), '350 kW (MGU-K)'),
              (tx('Vites', 'Gear'), tx('8 ileri, 1 geri', '8 forward, 1 reverse')),
              (tx('En az ağırlık', 'Minimum weight'), tx('724 kg + lastikler', '724 kg + tyres')),
              (tx('Aerodinamik', 'Aerodynamics'), tx('Hareketli ön ve arka kanat', 'Movable front and rear wings')),
              (tx('Yakıt', 'Fuel'), tx('%100 sürdürülebilir', '100% sustainable')),
            ]),
          ],
        ),
      ),
    );
  }
}
