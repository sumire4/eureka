import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:eureka/views/news/circuit_coordinates.dart';

import '../../core/theme/accent.dart';
import '../../core/theme/app_surface.dart';
import '../../core/lang.dart';

class CircuitNavigationCard extends StatefulWidget {
  final String circuitName;
  final String countryName;
  final String meetingName;
  final double? lat;
  final double? lng;

  const CircuitNavigationCard({
    super.key,
    required this.circuitName,
    required this.countryName,
    required this.meetingName,   // yeni
    this.lat,
    this.lng,
  });

  @override
  State<CircuitNavigationCard> createState() => _CircuitNavigationCardState();
}

class _CircuitNavigationCardState extends State<CircuitNavigationCard> {

  bool _loading = false;
  double? _distanceMeters;
  String? _error;
  bool _needsSettings = false;

  /// Pist koordinatı: modelden gelir, yoksa isimden geocode edilir.
  Future<({double lat, double lng})?> _resolveDestination() async {
    if (widget.lat != null && widget.lng != null) {
      return (lat: widget.lat!, lng: widget.lng!);
    }
    return CircuitCoordinates.find(widget.circuitName, widget.meetingName);
  }

  Future<void> _measureDistance() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _needsSettings = false;
    });

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw tx('Konum servisleri kapalı. Ayarlardan açabilirsiniz.',
            'Location services are off. You can turn them on in Settings.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw tx('Konum izni verilmedi.', 'Location permission was not granted.');
      }
      if (permission == LocationPermission.deniedForever) {
        _needsSettings = true;
        throw tx('Konum izni kapalı. Ayarlardan izin verebilirsiniz.',
            'Location permission is off. You can allow it in Settings.');
      }

      final dest = await _resolveDestination();
      if (dest == null) throw tx('Pist konumu bulunamadı.', 'Circuit location not found.');

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final meters = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        dest.lat,
        dest.lng,
      );

      if (!mounted) return;
      setState(() => _distanceMeters = meters);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is String ? e : tx('Konum alınamadı, tekrar deneyin.',
          'Could not get your location. Try again.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openMaps() async {
    final dest = await _resolveDestination();
    if (!mounted) return;
    if (dest == null) {
      setState(() => _error = tx('Pist konumu bulunamadı.', 'Circuit location not found.'));
      return;
    }

    final apple = Uri.https('maps.apple.com', '/', {
      'daddr': '${dest.lat},${dest.lng}',
      'q': widget.circuitName,
      'dirflg': 'd',
    });
    final google = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${dest.lat},${dest.lng}',
    });

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(widget.circuitName),
        message: Text(tx('Yol tarifi için bir harita uygulaması seçin',
            'Choose a maps app for directions')),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(apple, mode: LaunchMode.externalApplication);
            },
            child: Text(tx('Apple Haritalar', 'Apple Maps')),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(google, mode: LaunchMode.externalApplication);
            },
            child: const Text('Google Maps'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: Text(tx('Vazgeç', 'Cancel')),
        ),
      ),
    );
  }

  String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    final km = (meters / 1000).round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < km.length; i++) {
      if (i > 0 && (km.length - i) % 3 == 0) buf.write(tx('.', ','));
      buf.write(km[i]);
    }
    return '$buf km';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.location_solid, size: 16, color: accentOf(context)),
              SizedBox(width: 6),
              Text(
                tx('PİSTE ULAŞIM', 'GETTING THERE'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Uzaklık sonucu alanı
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _buildDistanceArea(context),
          ),

          const SizedBox(height: 14),

          // Uzaklığı ölç
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 13),
              color: CupertinoColors.systemGrey5.resolveFrom(context),
              borderRadius: BorderRadius.circular(12),
              onPressed: _loading ? null : _measureDistance,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_loading)
                    const CupertinoActivityIndicator()
                  else
                    Icon(CupertinoIcons.scope, size: 18, color: accentOf(context)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _distanceMeters == null ? tx('Uzaklığımı Ölç', 'Measure Distance') : tx('Yeniden Ölç', 'Measure Again'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Haritalarda aç
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 13),
              color: accentOf(context),
              borderRadius: BorderRadius.circular(12),
              onPressed: _openMaps,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.location_north_fill,
                      size: 17, color: CupertinoColors.white),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      tx('Haritalarda Yol Tarifi Al', 'Get Directions in Maps'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDistanceArea(BuildContext context) {
    if (_error != null) {
      return Row(
        key: const ValueKey('error'),
        children: [
          Icon(CupertinoIcons.exclamationmark_circle_fill,
              size: 18, color: CupertinoColors.systemOrange.resolveFrom(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: TextStyle(
                  fontSize: 13, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
            ),
          ),
          if (_needsSettings)
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: Geolocator.openAppSettings, minimumSize: Size(0, 0),
              child: Text(tx('Ayarlar', 'Settings'), style: TextStyle(fontSize: 13)),
            ),
        ],
      );
    }

    if (_distanceMeters != null) {
      return Row(
        key: const ValueKey('result'),
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            _formatDistance(_distanceMeters!),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: EdgeInsets.only(bottom: 5),
            child: Text(
              tx('kuş uçuşu', 'as the crow flies'),
              style: TextStyle(
                fontSize: 13,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
        ],
      );
    }

    return Text(
      tx('Bulunduğun konumdan piste olan mesafeyi görmek için ölç butonuna dokun.',
          'Tap measure to see how far you are from the circuit.'),
      key: ValueKey('idle'),
      style: TextStyle(fontSize: 13, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
    );
  }
}