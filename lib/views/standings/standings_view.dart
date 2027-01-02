import 'package:flutter/cupertino.dart';
import '../../data/team_profiles.dart';
import '../../core/theme/accent.dart';
import '../../services/standings_service.dart';
import '../../widgets/app_image.dart';
import 'driver_detail_view.dart';
import 'constructor_detail_view.dart';
import '../../core/lang.dart';

class StandingsView extends StatefulWidget {
  const StandingsView({super.key});

  @override
  State<StandingsView> createState() => _StandingsViewState();
}

class _StandingsViewState extends State<StandingsView> {
  int _selectedSegment = 0;
  final StandingsService _standingsService = StandingsService();

  late Future<List<DriverStanding>> _driversFuture;
  late Future<List<ConstructorStanding>> _constructorsFuture;

  @override
  void initState() {
    super.initState();
    _loadStandings();
  }

  void _loadStandings() {
    _driversFuture = _standingsService.fetchDriverStandings();
    _constructorsFuture = _standingsService.fetchConstructorStandings();
  }

  /// Yeni veri gelene kadar eski liste ekranda kalır.
  Future<void> _refresh() async {
    final drivers = _standingsService.fetchDriverStandings();
    final constructors = _standingsService.fetchConstructorStandings();
    final results = await Future.wait([drivers, constructors]);
    if (!mounted || results.any((r) => r.isEmpty)) return;
    setState(() {
      _driversFuture = drivers;
      _constructorsFuture = constructors;
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: Text(tx('Sıralamalar', 'Standings')),
            border: null,
          ),
          CupertinoSliverRefreshControl(
            onRefresh: _refresh,
          ),

          // 1. ÜST KISMA TAŞINAN LİQUİD GLASS SEGMENT KONTROLÜ
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _selectedSegment,
                  children: {
                    0: _segment(0, CupertinoIcons.person_fill, tx('Pilotlar', 'Drivers')),
                    1: _segment(1, CupertinoIcons.flag_fill, tx('Takımlar', 'Teams')),
                  },
                  onValueChanged: (val) {
                    if (val != null) setState(() => _selectedSegment = val);
                  },
                ),
              ),
            ),
          ),

          // 2. LİSTE İÇERİĞİ
          if (_selectedSegment == 0)
            _buildDriverStandingsSliver()
          else
            _buildConstructorStandingsSliver(),

          // 3. YÜZEN LİQUİD PİLL BOTTOM BAR İÇİN ALT BOŞLUK
          const SliverPadding(
            padding: EdgeInsets.only(bottom: 110),
          ),
        ],
      ),
    );
  }

  Widget _segment(int index, IconData icon, String label) {
    final color = (_selectedSegment == index
            ? CupertinoColors.label.resolveFrom(context)
            : CupertinoColors.secondaryLabel)
        .resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }

  // Pilotlar Listesi Slivers
  Widget _buildDriverStandingsSliver() {
    return FutureBuilder<List<DriverStanding>>(
      future: _driversFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData && snapshot.connectionState != ConnectionState.done) {
          return const SliverFillRemaining(
            child: Center(child: CupertinoActivityIndicator(radius: 14)),
          );
        }
        if (snapshot.hasError) {
          return SliverFillRemaining(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  tx('Sıralama verisi alınamadı.\nLütfen internet bağlantınızı kontrol edin.',
                      'Could not load the standings.\nPlease check your internet connection.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: CupertinoColors.destructiveRed.resolveFrom(context)),
                ),
              ),
            ),
          );
        }
        final drivers = snapshot.data ?? [];
        if (drivers.isEmpty) {
          return SliverFillRemaining(
            child: Center(child: Text(tx('Pilot sıralaması bulunamadı.', 'Driver standings not found.'))),
          );
        }

        return SliverToBoxAdapter(
          child: CupertinoListSection.insetGrouped(
            header: Text(
              tx('GÜNCEL PİLOTLAR ŞAMPİYONASI', 'DRIVERS\' CHAMPIONSHIP'),
              style: TextStyle(letterSpacing: 0.3),
            ),
            children: drivers.map((d) {
              return _buildDriverTile(d);
            }).toList(),
          ),
        );
      },
    );
  }

  // Takımlar Listesi Slivers
  Widget _buildConstructorStandingsSliver() {
    return FutureBuilder<List<ConstructorStanding>>(
      future: _constructorsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData && snapshot.connectionState != ConnectionState.done) {
          return const SliverFillRemaining(
            child: Center(child: CupertinoActivityIndicator(radius: 14)),
          );
        }
        if (snapshot.hasError) {
          return SliverFillRemaining(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  tx('Markalar sıralaması alınamadı.\nLütfen internet bağlantınızı kontrol edin.',
                      'Could not load the constructor standings.\nPlease check your internet connection.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: CupertinoColors.destructiveRed.resolveFrom(context)),
                ),
              ),
            ),
          );
        }
        final constructors = snapshot.data ?? [];
        if (constructors.isEmpty) {
          return SliverFillRemaining(
            child: Center(child: Text(tx('Markalar sıralaması bulunamadı.', 'Constructor standings not found.'))),
          );
        }

        return SliverToBoxAdapter(
          child: CupertinoListSection.insetGrouped(
            header: Text(
              tx('GÜNCEL MARKALAR ŞAMPİYONASI', 'CONSTRUCTORS\' CHAMPIONSHIP'),
              style: TextStyle(letterSpacing: 0.3),
            ),
            children: constructors.map((c) {
              return _buildConstructorTile(c);
            }).toList(),
          ),
        );
      },
    );
  }

  // Pilot Satırı: Sıralama no + Yuvarlak OpenF1 Fotoğrafı + İsim
  Widget _buildDriverTile(DriverStanding d) {
    final isTopThree = d.position == '1' || d.position == '2' || d.position == '3';

    Color posColor;
    if (d.position == '1') {
      posColor = accentOf(context);
    } else if (d.position == '2') {
      posColor = const Color(0xFFD4AF37);
    } else if (d.position == '3') {
      posColor = const Color(0xFF8A95A5);
    } else {
      posColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    }

    return CupertinoListTile(
      leadingSize: 62,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sıralama Numarası
          SizedBox(
            width: 22,
            child: Text(
              d.position,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isTopThree ? FontWeight.w800 : FontWeight.w600,
                color: posColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Yuvarlak OpenF1 Fotoğrafı
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CupertinoColors.systemGrey6.resolveFrom(context),
            ),
            clipBehavior: Clip.antiAlias,
            child: d.headshotUrl != null && d.headshotUrl!.isNotEmpty
                ? AppImage(
              d.headshotUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                CupertinoIcons.person_fill,
                size: 18,
                color: CupertinoColors.systemGrey3.resolveFrom(context),
              ),
            )
                : Icon(
              CupertinoIcons.person_fill,
              size: 18,
              color: CupertinoColors.systemGrey3.resolveFrom(context),
            ),
          ),
        ],
      ),
      title: Text(
        d.fullName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      subtitle: Text(
        d.constructorName,
        style: const TextStyle(fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${d.points} PTS',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(width: 4),
          const CupertinoListTileChevron(),
        ],
      ),
      onTap: () {
        Navigator.of(context).push(
          CupertinoPageRoute(
            builder: (context) => DriverDetailView(driver: d),
          ),
        );
      },
    );
  }

  // Takım Satırı: Sıra no + Gerçek Takım Logosu + İsim + Puan
  Widget _buildConstructorTile(ConstructorStanding c) {
    final isTopThree = c.position == '1' || c.position == '2' || c.position == '3';
    final profile = teamProfileOf(c.name);

    Color posColor;
    if (c.position == '1') {
      posColor = accentOf(context);
    } else if (c.position == '2') {
      posColor = const Color(0xFFD4AF37);
    } else if (c.position == '3') {
      posColor = const Color(0xFF8A95A5);
    } else {
      posColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    }

    return CupertinoListTile(
      leadingSize: 62,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            child: Text(
              c.position,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isTopThree ? FontWeight.w800 : FontWeight.w600,
                color: posColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 32,
            height: 32,
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: CupertinoColors.white,
            ),
            child: AppImage(
              profile?.logo ?? '',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                CupertinoIcons.flag_fill,
                size: 14,
                color: profile?.color ?? accentOf(context),
              ),
            ),
          ),
        ],
      ),
      title: Text(
        c.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      subtitle: Text(
        tx('${c.wins} Galibiyet', '${c.wins} ${c.wins == '1' ? 'Win' : 'Wins'}'),
        style: const TextStyle(fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${c.points} PTS',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(width: 4),
          const CupertinoListTileChevron(),
        ],
      ),
      onTap: () {
        Navigator.of(context).push(
          CupertinoPageRoute(
            builder: (context) => ConstructorDetailView(constructor: c),
          ),
        );
      },
    );
  }
}