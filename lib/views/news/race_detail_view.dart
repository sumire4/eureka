import 'package:flutter/cupertino.dart';

import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../services/dashboard_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/notification_toggle.dart';
import '../ai/race_analysis_data.dart';
import 'package:eureka/views/news/circuit_navigation_card.dart';
import '../../core/lang.dart';

class RaceDetailView extends StatefulWidget {
  final NextRaceInfo race;

  const RaceDetailView({super.key, required this.race});

  @override
  State<RaceDetailView> createState() => _RaceDetailViewState();
}

class _RaceDetailViewState extends State<RaceDetailView> {
  NextRaceInfo get race => widget.race;

  late final Future<List<SessionInfo>> _sessions = _loadSessions();

  Future<List<SessionInfo>> _loadSessions() async {
    final rows = await OpenF1.instance
        .get('sessions', {'meeting_key': '${race.meetingKey}'});
    return rows.map(SessionInfo.fromJson).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  static String _when(DateTime utc) {
    final d = utc.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day} ${shortMonths[d.month - 1]} ${shortDays[d.weekday - 1]} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final circuit = race.circuit;
    final accent = accentOf(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final flagUrl = DashboardService.getCountryFlagUrl(race.countryName);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          race.meetingName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        previousPageTitle: tx('Geri', 'Back'),
        trailing: const RaceReminderButton(),
      ),
      child: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // 1. ÜST KART: En Üstte Kalan Süre, Altında Bayrak Fotoğrafı ve Ülke/Yarış Başlığı
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cardDecoration(context, radius: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // EN ÜSTTE KALAN SÜRE BİLGİSİ
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            CupertinoIcons.timer,
                            size: 14,
                            color: accent,
                          ),
                          SizedBox(width: 5),
                          Text(
                            tx('HAFTA SONUNA KALAN', 'WEEKEND STARTS IN'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: CupertinoColors.secondaryLabel.resolveFrom(context),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          race.countdownText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: accent,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // KALAN SÜRENİN ALTINDA GERÇEK BAYRAK FOTOĞRAFI & ÜLKE DETAYLARI
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Gerçek Ülke Bayrağı Fotoğrafı (Border & Yuvarlatılmış Köşeler)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: CupertinoColors.systemGrey4.resolveFrom(context),
                              width: 0.6,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: AppImage(
                            flagUrl,
                            width: 54,
                            height: 36,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 54,
                              height: 36,
                              color: CupertinoColors.systemGrey5.resolveFrom(context),
                              child: Icon(
                                CupertinoIcons.flag_fill,
                                size: 18,
                                color: CupertinoColors.systemGrey.resolveFrom(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Ülke İsmi ve Yarış Başlıkları
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tl(circuit?.country ?? race.countryName),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: accent,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              race.meetingName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              race.circuitName,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: CupertinoColors.secondaryLabel.resolveFrom(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. PİST HARİTASI (bu pist için görsel varsa)
            if (circuit?.mapUrl != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: cardDecoration(context, radius: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx('Pist Haritası', 'Track Map'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Harita çizgileri koyu olduğu için zemin iki modda da açık.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        color: const Color(0xFFF2F2F7),
                        padding: const EdgeInsets.all(12),
                        child: AppImage(
                          circuit!.mapUrl!,
                          height: 210,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              CupertinoIcons.map_pin_ellipse,
                              size: 48,
                              color: Color(0xFFC7C7CC),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 3. PİST BİLGİLERİ
            if (circuit != null && circuit.isCurrent) ...[
              Row(
                children: [
                  Expanded(
                    child: _buildMetricBox(
                      context,
                      label: tx('PİST UZUNLUĞU', 'TRACK LENGTH'),
                      val: '${circuit.lengthKm!.toStringAsFixed(3)} km',
                      icon: CupertinoIcons.arrow_left_right,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricBox(
                      context,
                      label: tx('TUR SAYISI', 'LAPS'),
                      val: tx('${circuit.laps} Tur', '${circuit.laps} Laps'),
                      icon: CupertinoIcons.repeat,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricBox(
                      context,
                      label: tx('YARIŞ MESAFESİ', 'RACE DISTANCE'),
                      val: '~${circuit.distanceKm!.round()} km',
                      icon: CupertinoIcons.flag,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricBox(
                      context,
                      label: tx('İLK GRAND PRIX', 'FIRST GRAND PRIX'),
                      val: '${circuit.firstGp}',
                      icon: CupertinoIcons.calendar,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // 4. HAFTA SONU SEANS TAKVİMİ (OpenF1, yerel saatle)
            FutureBuilder<List<SessionInfo>>(
              future: _sessions,
              builder: (context, snap) {
                final sessions = snap.data ?? const <SessionInfo>[];
                final waiting = snap.connectionState != ConnectionState.done;
                return CupertinoListSection.insetGrouped(
                  margin: EdgeInsets.zero,
                  header: Text(tx('Hafta Sonu Programı', 'Weekend Schedule')),
                  children: [
                    if (sessions.isEmpty)
                      CupertinoListTile(
                        title: waiting
                            ? const CupertinoActivityIndicator()
                            : Text(tx('Program henüz yayınlanmadı.', 'The schedule has not been published yet.'),
                                style:
                                    TextStyle(fontSize: 14, color: secondary)),
                      ),
                    for (final s in sessions)
                      CupertinoListTile(
                        title: Text(
                          sessionNameTr(s.name),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: s.name == 'Race'
                                ? accent
                                : null,
                          ),
                        ),
                        trailing: Text(
                          _when(s.start),
                          style: TextStyle(fontSize: 13, color: secondary),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            CircuitNavigationCard(
              circuitName: race.circuitName,
              countryName: race.countryName,
              meetingName: race.meetingName,
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricBox(
      BuildContext context, {
        required String label,
        required String val,
        required IconData icon,
        String? subtitle,
      }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(context, radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            val,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: CupertinoColors.tertiaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}