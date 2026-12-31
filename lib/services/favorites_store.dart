import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_store.dart';

/// Yıldızlanan pilot, takım ve pistler. Kayıtlar arama dizininin anahtarıyla
/// tutulur ("driver:Charles Leclerc"); cihazda kalıcıdır.
class FavoritesStore extends ChangeNotifier {
  FavoritesStore._();
  static final FavoritesStore instance = FavoritesStore._();
  static const _key = 'favorites.items';

  List<String> _keys = [];

  /// En son eklenen en üstte.
  List<String> get keys => List.unmodifiable(_keys);

  /// Hiç kayıt yoksa profildeki favori pilot, takım ve pistle başlar.
  /// ProfileStore yüklendikten sonra çağrılmalı.
  Future<void> load() async {
    final p = ProfileStore.instance;
    _keys = (await SharedPreferences.getInstance()).getStringList(_key)?.toList() ??
        [
          'driver:${p.favoriteDriver}',
          'team:${p.favoriteTeam}',
          'circuit:${p.favoriteCircuit}',
        ];
    notifyListeners();
  }

  bool contains(String key) => _keys.contains(key);

  Future<void> toggle(String key) {
    if (!_keys.remove(key)) _keys.insert(0, key);
    return _persist();
  }

  /// Var olanları silmeden ekler.
  Future<void> addAll(Iterable<String> keys) {
    _keys = {..._keys, ...keys}.toList();
    return _persist();
  }

  /// Kurulumda seçilenler. Daha önce yıldızlananlar varsa korunur, yoksa
  /// liste yalnızca bunlardan oluşur.
  Future<void> startWith(List<String> keys) async {
    final p = await SharedPreferences.getInstance();
    _keys = {...keys, if (p.containsKey(_key)) ..._keys}.toList();
    await _persist();
  }

  Future<void> clear() async {
    _keys = [];
    notifyListeners();
    await (await SharedPreferences.getInstance()).remove(_key);
  }

  Future<void> _persist() async {
    notifyListeners();
    await (await SharedPreferences.getInstance()).setStringList(_key, _keys);
  }
}
