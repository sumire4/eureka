import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/haptics.dart';
import '../../core/theme/app_surface.dart';
import '../../services/season_stats.dart';
import '../../core/lang.dart';

Color _secondary(BuildContext c) =>
    CupertinoColors.secondaryLabel.resolveFrom(c);

const _tabular = [FontFeature.tabularFigures()];

/// Bir ondalıklı, Türkçe virgüllü sayı.
String decimalTr(double v) => decimalText(v.toStringAsFixed(1));

/// 442.0 → "442", 12.5 → "12,5"
String pointsTr(double v) => v == v.roundToDouble() ? '${v.round()}' : decimalTr(v);

/// Başlıklı kart. Veri gelene kadar yer tutucu gösterir; veri yoksa bölüm
/// tamamen gizlenir.
class SeasonSection<T> extends StatelessWidget {
  final String title;
  final String? footer;
  final Future<T?> future;
  final double loadingHeight;
  final Widget Function(BuildContext, T) builder;

  const SeasonSection({
    super.key,
    required this.title,
    required this.future,
    required this.builder,
    this.footer,
    this.loadingHeight = 96,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T?>(
      future: future,
      builder: (context, snap) {
        final data = snap.data;
        final loading = snap.connectionState != ConnectionState.done;
        if (data == null && !loading) return const SizedBox.shrink();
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
                        color: _secondary(context))),
              ),
              Container(
                width: double.infinity,
                decoration: cardDecoration(context),
                clipBehavior: Clip.antiAlias,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: data == null
                      ? SizedBox(
                          height: loadingHeight,
                          child:
                              const Center(child: CupertinoActivityIndicator()),
                        )
                      : builder(context, data),
                ),
              ),
              if (footer != null && data != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Text(footer!,
                      style: TextStyle(
                          fontSize: 12, height: 1.35, color: _secondary(context))),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Üçerli sütunlarda sade değer + etiket ızgarası.
class StatGrid extends StatelessWidget {
  final List<(String, String)> stats;
  const StatGrid(this.stats, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: [
          for (var i = 0; i < stats.length; i += 3) ...[
            if (i > 0) const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var j = i; j < i + 3; j++)
                  Expanded(
                    child: j >= stats.length
                        ? const SizedBox.shrink()
                        : Column(
                            children: [
                              Text(stats[j].$1,
                                  maxLines: 1,
                                  style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                      fontFeatures: _tabular)),
                              const SizedBox(height: 2),
                              Text(stats[j].$2,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: TextStyle(
                                      fontSize: 12,
                                      height: 1.2,
                                      color: _secondary(context))),
                            ],
                          ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Jolpica ülke adı → bayrak.
String countryFlag(String country) {
  const codes = {
    'Australia': 'AU', 'Austria': 'AT', 'Azerbaijan': 'AZ', 'Bahrain': 'BH',
    'Belgium': 'BE', 'Brazil': 'BR', 'Canada': 'CA', 'China': 'CN',
    'France': 'FR', 'Germany': 'DE', 'Hungary': 'HU', 'Italy': 'IT',
    'Japan': 'JP', 'Malaysia': 'MY', 'Mexico': 'MX', 'Monaco': 'MC',
    'Netherlands': 'NL', 'Portugal': 'PT', 'Qatar': 'QA',
    'Saudi Arabia': 'SA', 'Singapore': 'SG', 'Spain': 'ES', 'Turkey': 'TR',
    'UAE': 'AE', 'UK': 'GB', 'USA': 'US',
  };
  final code = codes[country];
  if (code == null) return '🏁';
  return String.fromCharCodes(code.codeUnits.map((c) => 0x1F1E6 + c - 0x41));
}

/// Yarış yarış sonuçlar: yatay kaydırılır, dokununca ayrıntısı altta açılır.
/// Takımda her yarış için iki satır (pilot) gösterilir.
class RaceStrip extends StatefulWidget {
  final List<RaceEntry> races;
  final Color color;
  const RaceStrip({super.key, required this.races, required this.color});

  @override
  State<RaceStrip> createState() => _RaceStripState();
}

class _RaceStripState extends State<RaceStrip> {
  late final Map<int, List<RaceEntry>> _rounds = {
    for (final r in widget.races)
      r.round: [for (final e in widget.races) if (e.round == r.round) e]
        ..sort((a, b) => a.code.compareTo(b.code)),
  };
  late int _selected = _rounds.keys.last;

  Widget _badge(BuildContext context, RaceEntry e) {
    final p = e.position;
    final (bg, fg) = switch (p) {
      1 => (const Color(0xFFE3B341), CupertinoColors.black),
      2 => (const Color(0xFFB8C0CC), CupertinoColors.black),
      3 => (const Color(0xFFCD8B56), CupertinoColors.black),
      _ when e.points > 0 => (
          widget.color.withValues(alpha: 0.22),
          CupertinoColors.label.resolveFrom(context)
        ),
      _ => (
          CupertinoColors.tertiarySystemFill.resolveFrom(context),
          _secondary(context)
        ),
    };
    return Container(
      width: 34,
      height: 26,
      margin: const EdgeInsets.only(top: 5),
      alignment: Alignment.center,
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(p == null ? 'DNF' : '$p',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
              fontSize: p == null ? 10.5 : 14,
              fontWeight: FontWeight.w700,
              color: fg,
              fontFeatures: _tabular)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = _rounds[_selected]!;
    final team = _rounds.values.any((r) => r.length > 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Son yarışlar açılışta görünür.
          reverse: true,
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final MapEntry(key: round, value: list) in _rounds.entries)
                Semantics(
                  button: true,
                  selected: round == _selected,
                  label: list.first.name,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.selectionClick();
                      setState(() => _selected = round);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.fromLTRB(5, 5, 5, 6),
                      decoration: BoxDecoration(
                        color: round == _selected
                            ? CupertinoColors.quaternarySystemFill
                                .resolveFrom(context)
                            : const Color(0x00000000),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(countryFlag(list.first.country),
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(fontSize: 17)),
                          for (final e in list) _badge(context, e),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(
            height: 0.5,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: CupertinoColors.separator.resolveFrom(context)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entries.first.name,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
              for (final e in entries)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    [
                      if (team) e.code,
                      e.grid == 0 ? tx('Pitten başladı', 'Started from the pits') : tx('${e.grid}. başladı', 'Started P${e.grid}'),
                      e.out ? tx('bitiremedi', 'did not finish') : tx('${e.position}. bitirdi', 'Finished P${e.position}'),
                      tx('${pointsTr(e.points)} puan', '${pointsTr(e.points)} pts'),
                      if (e.fastestLap) tx('en hızlı tur', 'fastest lap'),
                    ].join(' · '),
                    style: TextStyle(fontSize: 13, color: _secondary(context)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sezon boyunca puan çizgisi; soluk çizgi şampiyona lideri (kendisi
/// liderse çizilmez).
class PointsChart extends StatelessWidget {
  final PointsHistory data;
  final Color color;
  final String name;
  const PointsChart(
      {super.key, required this.data, required this.color, required this.name});

  @override
  Widget build(BuildContext context) {
    final idle = CupertinoColors.systemGrey2.resolveFrom(context);
    Widget legend(Color c, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 14,
                height: 3,
                decoration: BoxDecoration(
                    color: c, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 6),
            Text(text, style: TextStyle(fontSize: 12.5, color: _secondary(context))),
          ],
        );

    return Semantics(
      label: tx('$name sezon puanı: ${pointsTr(data.own.last)}',
          '$name season points: ${pointsTr(data.own.last)}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                legend(color, '$name ${pointsTr(data.own.last)}'),
                if (!data.isLeader)
                  legend(idle, tx('Lider ${pointsTr(data.leader.last)}',
                      'Leader ${pointsTr(data.leader.last)}')),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              width: double.infinity,
              child: CustomPaint(
                painter: _LinePainter(
                  own: data.own,
                  leader: data.isLeader ? const [] : data.leader,
                  color: color,
                  idle: idle,
                  grid: CupertinoColors.separator.resolveFrom(context),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final t in [tx('1. yarış', 'Race 1'), tx('${data.own.length}. yarış', 'Race ${data.own.length}')])
                  Text(t,
                      style: TextStyle(fontSize: 11, color: _secondary(context))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> own, leader;
  final Color color, idle, grid;
  _LinePainter(
      {required this.own,
      required this.leader,
      required this.color,
      required this.idle,
      required this.grid});

  @override
  void paint(Canvas canvas, Size size) {
    final top = math.max(1.0, [...own, ...leader].reduce(math.max));
    Offset at(List<double> v, int i) => Offset(
        size.width * i / (v.length - 1),
        (size.height - 4) * (1 - v[i] / top) + 2);

    final line = Paint()
      ..color = grid
      ..strokeWidth = 0.5;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = (size.height - 4) * f + 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    void draw(List<double> v, Color c, double width) {
      if (v.length < 2) return;
      final path = Path()..moveTo(at(v, 0).dx, at(v, 0).dy);
      for (var i = 1; i < v.length; i++) {
        path.lineTo(at(v, i).dx, at(v, i).dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = c
            ..strokeWidth = width
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }

    draw(leader, idle, 1.5);
    draw(own, color, 2.6);
    final end = at(own, own.length - 1);
    canvas.drawCircle(end.translate(-2, 0), 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.own != own || old.color != color || old.idle != idle;
}

/// Takım arkadaşı karşılaştırması.
class DuelCard extends StatelessWidget {
  final TeammateDuel duel;
  final Color color;
  const DuelCard({super.key, required this.duel, required this.color});

  @override
  Widget build(BuildContext context) {
    final idle = CupertinoColors.systemGrey3.resolveFrom(context);

    Widget row(String label, double a, double b) {
      final total = a + b;
      TextStyle value(bool lead) => TextStyle(
          fontSize: 16,
          fontWeight: lead ? FontWeight.w700 : FontWeight.w500,
          color: lead
              ? CupertinoColors.label.resolveFrom(context)
              : _secondary(context),
          fontFeatures: _tabular);
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(pointsTr(a), style: value(a >= b))),
                Text(label,
                    style: TextStyle(fontSize: 13, color: _secondary(context))),
                Expanded(
                    child: Text(pointsTr(b),
                        textAlign: TextAlign.right, style: value(b >= a))),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                        flex: total == 0 ? 1 : (a * 100).round(),
                        child: ColoredBox(color: total == 0 ? idle : color)),
                    const SizedBox(width: 2),
                    Expanded(
                        flex: total == 0 ? 1 : (b * 100).round(),
                        child: ColoredBox(color: idle)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget name(RaceEntry e, TextAlign align) => Expanded(
          child: Text(e.driverName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: align,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      child: Column(
        children: [
          Row(children: [
            name(duel.a, TextAlign.left),
            const SizedBox(width: 12),
            name(duel.b, TextAlign.right),
          ]),
          row(tx('Yarış', 'Race'), duel.raceA.toDouble(), duel.raceB.toDouble()),
          if (duel.qualiA + duel.qualiB > 0)
            row(tx('Sıralama', 'Qualifying'), duel.qualiA.toDouble(), duel.qualiB.toDouble()),
          row(tx('Yarış puanı', 'Race points'), duel.pointsA, duel.pointsB),
        ],
      ),
    );
  }
}

/// Lastik hamurlarına göre yarış turu dağılımı.
class TyreUsage extends StatelessWidget {
  final Map<String, int> laps;
  const TyreUsage(this.laps, {super.key});

  static Map<String, (String, Color)> get _compounds => {
    'SOFT': (tx('Yumuşak', 'Soft'), const Color(0xFFFF3B30)),
    'MEDIUM': (tx('Orta', 'Medium'), const Color(0xFFFFCC00)),
    'HARD': (tx('Sert', 'Hard'), const Color(0xFFB9B9BF)),
    'INTERMEDIATE': (tx('Geçiş', 'Inter'), const Color(0xFF34C759)),
    'WET': (tx('Yağmur', 'Wet'), const Color(0xFF0A84FF)),
  };

  @override
  Widget build(BuildContext context) {
    final total = laps.values.fold(0, (a, b) => a + b);
    final used = [
      for (final e in _compounds.entries)
        if ((laps[e.key] ?? 0) > 0) (e.value.$1, e.value.$2, laps[e.key]!),
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (_, color, n) in used)
                  Expanded(flex: n, child: ColoredBox(color: color)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final (label, color, n) in used)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                        width: 9,
                        height: 9,
                        decoration:
                            BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('$label ${percentText('${(n * 100 / total).round()}')}',
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Sezon verisi hiç gelmediğinde gösterilen kart.
class SeasonError extends StatelessWidget {
  final VoidCallback onRetry;
  const SeasonError({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        width: double.infinity,
        decoration: cardDecoration(context),
        child: Column(
          children: [
            Text(tx('Sezon verileri alınamadı. İnternet bağlantınızı kontrol edin.',
                'Could not load season data. Check your internet connection.'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: _secondary(context))),
            CupertinoButton(
                onPressed: onRetry, child: Text(tx('Tekrar Dene', 'Try Again'))),
          ],
        ),
      );
}
