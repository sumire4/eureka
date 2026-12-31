import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import '../models/news_model.dart';
import 'saved_news_store.dart';

class RssService {
  static const String f1FeedUrl = 'https://tr.motorsport.com/rss/f1/news/';
  static const _cacheKey = 'cache.news';

  /// Son başarılı akış; uygulama açılır açılmaz gösterilir.
  Future<List<NewsItem>> cachedNews() async {
    final raw = (await SharedPreferences.getInstance()).getString(_cacheKey);
    if (raw == null) return [];
    try {
      return SavedNewsStore.parseList(json.decode(raw));
    } catch (_) {
      return [];
    }
  }

  Future<List<NewsItem>> fetchNews() async {
    final response = await http
        .get(Uri.parse(f1FeedUrl))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Haberler alınamadı: HTTP ${response.statusCode}');
    }
    // XML ayrıştırma arayüzü dondurmasın diye ayrı isolate'te yapılır.
    final items = await compute(parseFeed, utf8.decode(response.bodyBytes));
    if (items.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _cacheKey, json.encode([for (final i in items) i.toJson()]));
    }
    return items;
  }

  static List<NewsItem> parseFeed(String xml) {
    String text(XmlElement node, String tag) =>
        node.findElements(tag).firstOrNull?.innerText ?? '';

    return XmlDocument.parse(xml).findAllElements('item').map((node) {
      // content:encoded varsa tam metni al, yoksa standart description'a düş
      final full = text(node, 'content:encoded');
      return NewsItem(
        title: text(node, 'title').trim(),
        description: cleanHtml(full.isNotEmpty ? full : text(node, 'description')),
        link: text(node, 'link').trim(),
        pubDate: _formatDate(text(node, 'pubDate')),
        imageUrl: node.findElements('enclosure').firstOrNull?.getAttribute('url') ??
            node.findElements('media:content').firstOrNull?.getAttribute('url'),
      );
    }).toList();
  }

  /// HTML etiketlerini temizler; <br> satır sonu olur, "devamı" linki atılır.
  static String cleanHtml(String html) => html
      .replaceAll(RegExp(r"<a class='more'.*?</a>", dotAll: true), '')
      .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  /// "Sat, 10 Oct 2026 13:00:00 +0000" → "10 Eki 2026"
  static String _formatDate(String raw) {
    const months = {
      'Jan': 'Oca', 'Feb': 'Şub', 'Mar': 'Mar', 'Apr': 'Nis', 'May': 'May',
      'Jun': 'Haz', 'Jul': 'Tem', 'Aug': 'Ağu', 'Sep': 'Eyl', 'Oct': 'Eki',
      'Nov': 'Kas', 'Dec': 'Ara',
    };
    final p = raw.split(' ');
    return p.length >= 4 ? '${p[1]} ${months[p[2]] ?? p[2]} ${p[3]}' : raw;
  }
}
