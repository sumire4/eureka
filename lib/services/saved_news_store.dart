import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/news_model.dart';

/// Yer imine eklenen haberler; cihazda kalıcı saklanır.
class SavedNewsStore extends ChangeNotifier {
  SavedNewsStore._();
  static final SavedNewsStore instance = SavedNewsStore._();
  static const _key = 'news.saved';

  List<NewsItem> _items = [];

  /// En son kaydedilen en üstte.
  List<NewsItem> get items => List.unmodifiable(_items);

  Future<void> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    _items = raw == null ? [] : parseList(_decode(raw));
    notifyListeners();
  }

  static Object? _decode(String raw) {
    try {
      return json.decode(raw);
    } catch (_) {
      return null;
    }
  }

  static List<NewsItem> parseList(Object? list) => list is List
      ? list.map(NewsItem.tryParse).whereType<NewsItem>().toList()
      : [];

  bool contains(String link) => _items.any((e) => e.link == link);

  Future<void> toggle(NewsItem item) {
    if (contains(item.link)) {
      _items.removeWhere((e) => e.link == item.link);
    } else {
      _items.insert(0, item);
    }
    return _persist();
  }

  /// Yedekten gelenleri ekler, mevcut kayıtları silmez.
  Future<void> merge(List<NewsItem> incoming) {
    for (final item in incoming) {
      if (!contains(item.link)) _items.add(item);
    }
    return _persist();
  }

  Future<void> _persist() async {
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setString(_key, json.encode([for (final e in _items) e.toJson()]));
  }
}
