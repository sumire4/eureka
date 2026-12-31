import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gemini özelliklerinin açık/kapalı durumu ve kullanıcının kendi anahtarı.
///
/// Varsayılan kapalıdır. Anahtar yalnızca cihazın güvenli deposunda
/// (Keychain / Keystore) durur; yedek dosyasına asla yazılmaz.
class AiSettings extends ChangeNotifier {
  AiSettings._();
  static final AiSettings instance = AiSettings._();

  static const _kEnabled = 'settings.aiEnabled';
  static const _kApiKey = 'gemini_api_key';
  static const _storage = FlutterSecureStorage();

  bool _enabled = false;
  String _apiKey = '';

  String get apiKey => _apiKey;
  bool get hasKey => _apiKey.isNotEmpty;

  /// Gemini arayüzü yalnızca bu true iken görünür ve istek atar.
  bool get active => _enabled && hasKey;

  /// "••••1a2b"
  String get maskedKey => _apiKey.length < 8
      ? '••••'
      : '••••${_apiKey.substring(_apiKey.length - 4)}';

  Future<void> load() async {
    _enabled =
        (await SharedPreferences.getInstance()).getBool(_kEnabled) ?? false;
    try {
      _apiKey = await _storage.read(key: _kApiKey) ?? '';
    } catch (e) {
      debugPrint('Güvenli depo okunamadı: $e');
      _apiKey = '';
    }
    notifyListeners();
  }

  Future<void> setEnabled(bool v) async {
    _enabled = v;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_kEnabled, v);
  }

  /// Doğrulanmış anahtarı saklar ve özelliği açar.
  Future<void> saveKey(String key) async {
    await _storage.write(key: _kApiKey, value: key);
    _apiKey = key;
    await setEnabled(true);
  }

  Future<void> removeKey() async {
    await _storage.delete(key: _kApiKey);
    _apiKey = '';
    await setEnabled(false);
  }
}
