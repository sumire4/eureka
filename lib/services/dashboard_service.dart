import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../data/f1_circuits.dart';
import '../data/tr_cities.dart';
import '../core/lang.dart';
import 'live_timing.dart';

class WeatherData {
  final double temperature;

  /// WMO hava durumu kodu (Open-Meteo).
  final int code;
  final bool isDay;
  final String cityName;

  WeatherData({
    required this.temperature,
    required this.code,
    required this.isDay,
    required this.cityName,
  });

  /// "4°C" veya "39°F"
  String label(bool fahrenheit) => fahrenheit
      ? '${(temperature * 9 / 5 + 32).round()}°F'
      : '${temperature.round()}°C';

  IconData get icon => switch (code) {
        0 || 1 => isDay ? CupertinoIcons.sun_max_fill : CupertinoIcons.moon_fill,
        2 => isDay ? CupertinoIcons.cloud_sun_fill : CupertinoIcons.cloud_moon_fill,
        45 || 48 => CupertinoIcons.cloud_fog_fill,
        >= 51 && <= 67 || >= 80 && <= 82 => CupertinoIcons.cloud_rain_fill,
        >= 71 && <= 77 || 85 || 86 => CupertinoIcons.snow,
        >= 95 => CupertinoIcons.cloud_bolt_rain_fill,
        _ => CupertinoIcons.cloud_fill,
      };
}

class NextRaceInfo {
  final int meetingKey;
  final String circuitName;
  final String meetingName;
  final String countryName;

  /// Hafta sonunun ilk seansı.
  final DateTime start;
  final F1Circuit? circuit;

  NextRaceInfo({
    required this.meetingKey,
    required this.circuitName,
    required this.meetingName,
    required this.countryName,
    required this.start,
  }) : circuit = F1Circuit.find(circuitName, meetingName);

  String get countdownText {
    final diff = start.difference(DateTime.now());
    if (diff.isNegative) return tx('Bu hafta sonu', 'This weekend');
    if (diff.inDays > 0) return tx('${diff.inDays} gün ${diff.inHours % 24} sa',
        '${diff.inDays} d ${diff.inHours % 24} h');
    if (diff.inHours > 0) return tx('${diff.inHours} sa ${diff.inMinutes % 60} dk',
        '${diff.inHours} h ${diff.inMinutes % 60} min');
    return tx('${diff.inMinutes} dakika', '${diff.inMinutes} min');
  }
}

class DashboardService {
  /// Süren veya sıradaki yarış hafta sonu; takvim alınamazsa null.
  /// Sezon bittiyse gelecek yılın takvimine bakar.
  static Future<NextRaceInfo?> fetchNextRace() async {
    final now = DateTime.now();
    for (final year in [now.year, now.year + 1]) {
      try {
        final res = await http
            .get(Uri.parse('https://api.openf1.org/v1/meetings?year=$year'))
            .timeout(const Duration(seconds: 8));
        if (res.statusCode != 200) continue;
        final meetings = json.decode(utf8.decode(res.bodyBytes)) as List;
        if (year == now.year) LiveTiming.instance.watch(weekendsOf(meetings));
        final race = pickNextRace(meetings, now);
        if (race != null) return race;
      } catch (e) {
        debugPrint('fetchNextRace hatası: $e');
      }
    }
    return null;
  }

  /// İptal edilmeyen hafta sonlarının başı ve sonu.
  @visibleForTesting
  static List<(DateTime, DateTime)> weekendsOf(List meetings) => [
        for (final m in meetings.whereType<Map>())
          if (m['is_cancelled'] != true)
            if ((
              DateTime.tryParse('${m['date_start']}'),
              DateTime.tryParse('${m['date_end']}')
            )
                case (final start?, final end?))
              (start, end),
      ];

  /// Testleri ve iptal edilen yarışları atlar.
  @visibleForTesting
  static NextRaceInfo? pickNextRace(List meetings, DateTime now) {
    NextRaceInfo? next;
    for (final m in meetings.whereType<Map>()) {
      final start = DateTime.tryParse('${m['date_start']}');
      final end = DateTime.tryParse('${m['date_end']}') ?? start;
      final name = '${m['meeting_name'] ?? 'Grand Prix'}';
      if (start == null ||
          !end!.isAfter(now) ||
          m['is_cancelled'] == true ||
          name.toLowerCase().contains('testing')) {
        continue;
      }
      if (next == null || start.isBefore(next.start)) {
        next = NextRaceInfo(
          meetingKey: (m['meeting_key'] as num?)?.toInt() ?? 0,
          circuitName: '${m['circuit_short_name'] ?? m['location'] ?? ''}',
          meetingName: name,
          countryName: '${m['country_name'] ?? ''}',
          start: start.toLocal(),
        );
      }
    }
    return next;
  }

  /// Cihazdan konum izni ister ve anlık koordinatları döner
  static Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Konum servisleri cihazda açık mı?
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (_) {
      // Anlık konum gelmezse (kapalı alan gibi) telefonun bildiği son konum.
      return Geolocator.getLastKnownPosition().catchError((_) => null);
    }
  }

  static String getCountryFlagUrl(String country) {
    final lower = country.toLowerCase().trim();

    // F1 Takvimindeki tüm ülkelerin ISO 3166-1 alpha-2 kod eşleştirmesi
    const Map<String, String> countryCodeMap = {
      // Bahreyn
      'bahrain': 'bh',
      'bahreyn': 'bh',
      'sakhir': 'bh',

      // Suudi Arabistan
      'saudi arabia': 'sa',
      'saudi': 'sa',
      'suudi arabistan': 'sa',
      'jeddah': 'sa',
      'cidde': 'sa',

      // Avustralya
      'australia': 'au',
      'avustralya': 'au',
      'melbourne': 'au',
      'albert park': 'au',

      // Japonya
      'japan': 'jp',
      'japonya': 'jp',
      'suzuka': 'jp',

      // Çin
      'china': 'cn',
      'çin': 'cn',
      'shanghai': 'cn',

      // Miami / Austin / Las Vegas (ABD)
      'united states': 'us',
      'usa': 'us',
      'amerika': 'us',
      'miami': 'us',
      'austin': 'us',
      'cota': 'us',
      'las vegas': 'us',

      // İtalya (İmola & Monza)
      'italy': 'it',
      'italya': 'it',
      'imola': 'it',
      'monza': 'it',
      'emilia romagna': 'it',

      // Monako
      'monaco': 'mc',
      'monako': 'mc',
      'monte carlo': 'mc',

      // Kanada
      'canada': 'ca',
      'kanada': 'ca',
      'montreal': 'ca',
      'gilles villeneuve': 'ca',

      // İspanya
      'spain': 'es',
      'ispanya': 'es',
      'barcelona': 'es',
      'catalunya': 'es',
      'madrid': 'es',

      // Avusturya
      'austria': 'at',
      'avusturya': 'at',
      'spielberg': 'at',
      'red bull ring': 'at',

      // Birleşik Krallık
      'great britain': 'gb',
      'united kingdom': 'gb',
      'uk': 'gb',
      'ingiltere': 'gb',
      'silverstone': 'gb',

      // Macaristan
      'hungary': 'hu',
      'macaristan': 'hu',
      'budapest': 'hu',
      'hungaroring': 'hu',

      // Belçika
      'belgium': 'be',
      'belçika': 'be',
      'spa': 'be',
      'francorchamps': 'be',

      // Hollanda
      'netherlands': 'nl',
      'hollanda': 'nl',
      'zandvoort': 'nl',

      // Azerbaycan
      'azerbaijan': 'az',
      'azerbaycan': 'az',
      'baku': 'az',
      'bakü': 'az',

      // Singapur
      'singapore': 'sg',
      'singapur': 'sg',
      'marina bay': 'sg',

      // Meksika
      'mexico': 'mx',
      'meksika': 'mx',
      'mexico city': 'mx',
      'hermanos rodriguez': 'mx',

      // Brezilya
      'brazil': 'br',
      'brezilya': 'br',
      'sao paulo': 'br',
      'interlagos': 'br',

      // Portekiz, Türkiye, Malezya
      'portugal': 'pt',
      'turkey': 'tr',
      'türkiye': 'tr',
      'malaysia': 'my',

      // Katar
      'qatar': 'qa',
      'katar': 'qa',
      'lusail': 'qa',

      // Abu Dabi (BAE)
      'abu dhabi': 'ae',
      'uae': 'ae',
      'bae': 'ae',
      'united arab emirates': 'ae',
      'yas marina': 'ae',
    };

    // Doğrudan veya anahtar kelime eşleşmesi kontrolü
    for (final entry in countryCodeMap.entries) {
      if (lower.contains(entry.key)) {
        return 'https://flagcdn.com/w160/${entry.value}.png';
      }
    }

    // Eşleşme bulunamazsa varsayılan olarak F1 damalı bayrağı simgesi fallback'i
    return 'https://flagcdn.com/w160/un.png';
  }

  /// Konumu alıp Open-Meteo'dan (anahtar istemez) anlık hava durumunu çeker;
  /// alınamazsa null.
  static Future<WeatherData?> fetchCurrentWeather() async {
    // Önce cihaz konumunu almaya çalış
    final position = await _determinePosition();

    // Konum alındıysa cihaz koordinatları, alınamadıysa varsayılan koordinat
    final double lat = position?.latitude ?? 38.68;
    final double lon = position?.longitude ?? 39.22;

    try {
      // Hava durumu için ~1 km yeterli; tam konum gönderilmez.
      final url = 'https://api.open-meteo.com/v1/forecast'
          '?latitude=${lat.toStringAsFixed(2)}&longitude=${lon.toStringAsFixed(2)}'
          '&current=temperature_2m,weather_code,is_day';
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final current = json.decode(res.body)['current'];
        return WeatherData(
          temperature: (current['temperature_2m'] as num).toDouble(),
          code: (current['weather_code'] as num).toInt(),
          isDay: current['is_day'] != 0,
          cityName: nearestTrCity(lat, lon) ?? tx('Konumunuz', 'Your location'),
        );
      }
    } catch (_) {}

    return null;
  }

  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour < 12) return tx('Günaydın', 'Good morning');
    if (hour >= 12 && hour < 18) return tx('İyi günler', 'Good afternoon');
    if (hour >= 18 && hour < 23) return tx('İyi akşamlar', 'Good evening');
    return tx('İyi geceler', 'Good night');
  }

}