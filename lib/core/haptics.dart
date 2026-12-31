import 'package:flutter/services.dart';

import '../services/profile_store.dart';

/// Titreşimler; Ayarlar'dan kapatılabilir.
abstract final class Haptics {
  static bool get _on => ProfileStore.instance.haptics;

  static void selectionClick() {
    if (_on) HapticFeedback.selectionClick();
  }

  static void lightImpact() {
    if (_on) HapticFeedback.lightImpact();
  }

  static void mediumImpact() {
    if (_on) HapticFeedback.mediumImpact();
  }

  static void heavyImpact() {
    if (_on) HapticFeedback.heavyImpact();
  }
}
