import 'package:flutter/cupertino.dart';

/// 2026 sezonu takım ve pilot listesi.
/// Sezon değiştiğinde yalnızca bu dosyayı güncellemek yeterli.
class F1Team {
  final String name;
  final Color color;
  final List<String> drivers;
  const F1Team(this.name, this.color, this.drivers);
}

const List<F1Team> kF1Teams = [
  F1Team('McLaren', Color(0xFFFF8000), ['Lando Norris', 'Oscar Piastri']),
  F1Team('Ferrari', Color(0xFFE10600), ['Charles Leclerc', 'Lewis Hamilton']),
  F1Team('Red Bull Racing', Color(0xFF3671C6), ['Max Verstappen', 'Isack Hadjar']),
  F1Team('Mercedes', Color(0xFF27F4D2), ['George Russell', 'Andrea Kimi Antonelli']),
  F1Team('Aston Martin', Color(0xFF229971), ['Fernando Alonso', 'Lance Stroll']),
  F1Team('Alpine', Color(0xFFFF87BC), ['Pierre Gasly', 'Franco Colapinto']),
  F1Team('Williams', Color(0xFF64C4FF), ['Alexander Albon', 'Carlos Sainz']),
  F1Team('Racing Bulls', Color(0xFF6692FF), ['Liam Lawson', 'Arvid Lindblad']),
  F1Team('Haas', Color(0xFFB6BABD), ['Esteban Ocon', 'Oliver Bearman']),
  F1Team('Audi', Color(0xFFBB0A30), ['Nico Hülkenberg', 'Gabriel Bortoleto']),
  F1Team('Cadillac', Color(0xFF1E1E1E), ['Sergio Pérez', 'Valtteri Bottas']),
];

/// Takım adına göre renk; bulunamazsa uygulama kırmızısı.
Color teamColor(String teamName) {
  for (final t in kF1Teams) {
    if (t.name == teamName) return t.color;
  }
  return const Color(0xFFE10600);
}

/// Pilotun takımı (liste ve rozet gösterimi için).
String? teamOfDriver(String driver) {
  for (final t in kF1Teams) {
    if (t.drivers.contains(driver)) return t.name;
  }
  return null;
}
