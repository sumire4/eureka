import 'package:flutter/cupertino.dart';

import '../../core/theme/app_surface.dart';
import '../../data/team_profiles.dart';
import '../../services/season_stats.dart';
import '../../widgets/app_image.dart';
import '../ai/race_analysis_data.dart' show OpenF1;
import 'detail_widgets.dart';
import 'season_widgets.dart';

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
        ('${value(top, 'speed')}', 'Hız (km/sa)'),
        ('${value(top, 'rpm')}', 'Motor devri'),
        ('${value(top, 'n_gear')}', 'Vites'),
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
        previousPageTitle: 'Geri',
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
              title: 'Son Yarıştaki En Hızlı Anı',
              future: _telemetry,
              loadingHeight: 78,
              builder: (_, stats) => StatGrid(stats),
            ),
            InfoCard(title: 'Araç', rows: [
              ('Şasi', team.car),
              ('Güç ünitesi', team.powerUnit),
            ]),
            const InfoCard(title: '2026 Teknik Kuralları', rows: [
              ('Motor', '1.6 litre V6 turbo hibrit'),
              ('Elektrik gücü', '350 kW (MGU-K)'),
              ('Vites', '8 ileri, 1 geri'),
              ('En az ağırlık', '724 kg + lastikler'),
              ('Aerodinamik', 'Hareketli ön ve arka kanat'),
              ('Yakıt', '%100 sürdürülebilir'),
            ]),
          ],
        ),
      ),
    );
  }
}
