import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import '../core/lang.dart';
import '../models/news_model.dart';
import 'feed_store.dart';
import 'saved_news_store.dart';

/// Kullanıcıya gösterilecek akış hatası.
class FeedException implements Exception {
  final String message;
  const FeedException(this.message);
  @override
  String toString() => message;
}

class RssService {
  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
    'Accept': 'application/rss+xml, application/xml, text/xml, */*',
  };

  /// Son başarılı akış; uygulama açılır açılmaz gösterilir.
  Future<List<NewsItem>> cachedNews() async {
    final raw =
        (await SharedPreferences.getInstance()).getString(FeedStore.newsCacheKey);
    if (raw == null) return [];
    try {
      return SavedNewsStore.parseList(json.decode(raw));
    } catch (_) {
      return [];
    }
  }

  /// Ana ekranın haberleri.
  Future<List<NewsItem>> fetchNews() async {
    final url = FeedStore.instance.homeUrl;
    final items = await fetchFeed(url);
    // Bu arada akış değiştiyse eskisi kaydedilmez.
    if (items.isNotEmpty && url == FeedStore.instance.homeUrl) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(FeedStore.newsCacheKey,
          json.encode([for (final i in items) i.toJson()]));
    }
    return items;
  }

  static Future<String> _get(String url) async {
    final res = await http
        .get(Uri.parse(url), headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    return decodeBody(res.bodyBytes);
  }

  /// XML ayrıştırma arayüzü dondurmasın diye ayrı isolate'te yapılır.
  static Future<List<NewsItem>> fetchFeed(String url) async =>
      compute(parseFeed, await _get(url));

  /// Kullanıcının yazdığı adresi dener ve çalışan akış adresini döndürür.
  /// Site adresi yazıldıysa sayfanın kendi duyurduğu akış bulunur.
  static Future<String> findFeed(String input) async {
    final text = input.trim();
    final url = text.contains('://') ? text : 'https://$text';
    if (!isWebUrl(url) || !Uri.parse(url).host.contains('.')) {
      throw FeedException(tx('Geçerli bir adres girin.', 'Enter a valid address.'));
    }
    final String body;
    try {
      body = await _get(url);
    } catch (_) {
      throw FeedException(tx('Adrese ulaşılamadı. Adresi ve internet bağlantınızı kontrol edin.',
          'Could not reach the address. Check it and your internet connection.'));
    }
    if (await _hasNews(body)) return url;
    final linked = feedLinkIn(body, url);
    try {
      if (linked != null && await _hasNews(await _get(linked))) return linked;
    } catch (_) {}
    throw FeedException(tx('Bu adreste bir RSS akışı bulunamadı.',
        'No RSS feed was found at this address.'));
  }

  static Future<bool> _hasNews(String body) async {
    try {
      return (await compute(parseFeed, body)).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// `<link rel="alternate" type="application/rss+xml" href="…">`
  @visibleForTesting
  static String? feedLinkIn(String html, String pageUrl) {
    for (final m in RegExp(r'<link\b[^>]*>', caseSensitive: false).allMatches(html)) {
      final tag = m[0]!;
      if (!RegExp(r'application/(rss|atom)\+xml', caseSensitive: false).hasMatch(tag)) {
        continue;
      }
      final href = RegExp('href\\s*=\\s*["\']([^"\']+)', caseSensitive: false)
          .firstMatch(tag)?[1];
      if (href == null) continue;
      final full = Uri.tryParse(href.replaceAll('&amp;', '&'));
      if (full == null) continue;
      final resolved = '${Uri.parse(pageUrl).resolveUri(full)}';
      if (isWebUrl(resolved)) return resolved;
    }
    return null;
  }

  /// UTF-8 olmayan eski Türkçe siteler windows-1254 kullanır.
  @visibleForTesting
  static String decodeBody(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      final head = latin1.decode(bytes.take(200).toList()).toLowerCase();
      final text = latin1.decode(bytes);
      if (!head.contains('1254') && !head.contains('8859-9')) return text;
      const turkish = {'Ð': 'Ğ', 'Ý': 'İ', 'Þ': 'Ş', 'ð': 'ğ', 'ý': 'ı', 'þ': 'ş'};
      return text.replaceAllMapped(RegExp('[ÐÝÞðýþ]'), (m) => turkish[m[0]]!);
    }
  }

  /// RSS (`item`) ve Atom (`entry`) akışlarını okur; web adresi olmayan
  /// kayıtlar atlanır.
  static List<NewsItem> parseFeed(String xml) {
    final doc = XmlDocument.parse(xml.trimLeft());
    final items = doc.findAllElements('item');
    return [
      for (final node in items.isNotEmpty ? items : doc.findAllElements('entry'))
        ?_parseItem(node),
    ];
  }

  static NewsItem? _parseItem(XmlElement node) {
    String text(List<String> tags) {
      for (final t in tags) {
        final s = node.findElements(t).firstOrNull?.innerText.trim() ?? '';
        if (s.isNotEmpty) return s;
      }
      return '';
    }

    final links = node.findElements('link');
    final link = links
            .where((l) => (l.getAttribute('rel') ?? 'alternate') == 'alternate')
            .map((l) => (l.getAttribute('href') ?? l.innerText).trim())
            .firstOrNull ??
        '';
    final title = cleanHtml(text(['title']));
    if (!isWebUrl(link) || title.isEmpty) return null;

    // content:encoded varsa tam metni al, yoksa kısa açıklamaya düş
    final html = text(['content:encoded', 'description', 'content', 'summary']);
    final date = text(['pubDate', 'published', 'updated', 'dc:date']);
    return NewsItem(
      title: title,
      description: cleanHtml(html),
      link: link,
      pubDate: _formatDate(date),
      published: parseDate(date),
      imageUrl: _image(node, html),
    );
  }

  static String? _image(XmlElement node, String html) {
    final media = node.findAllElements('media:content').where((e) =>
        !(e.getAttribute('type') ?? 'image').startsWith('video') &&
        !(e.getAttribute('medium') ?? 'image').startsWith('video'));
    int width(XmlElement e) => int.tryParse(e.getAttribute('width') ?? '') ?? 0;
    final largest = media.isEmpty
        ? null
        : media.reduce((a, b) => width(b) > width(a) ? b : a);
    final candidates = [
      for (final e in node.findElements('enclosure'))
        if ((e.getAttribute('type') ?? 'image').startsWith('image'))
          e.getAttribute('url'),
      largest?.getAttribute('url'),
      node.findAllElements('media:thumbnail').firstOrNull?.getAttribute('url'),
      RegExp('<img[^>]+src=["\']([^"\']+)').firstMatch(html)?[1],
    ];
    return candidates
        .map((u) => u?.trim().replaceAll('&amp;', '&'))
        .where((u) => u != null && isWebUrl(u))
        .firstOrNull;
  }

  /// HTML etiketlerini temizler; <br> satır sonu olur, "devamı" linki atılır.
  static String cleanHtml(String html) => html
      .replaceAll(RegExp(r"<a class='more'.*?</a>", dotAll: true), '')
      .replaceAll(RegExp(r'<(script|style)\b.*?</\1>', dotAll: true, caseSensitive: false), '')
      .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'), (m) {
        final code = int.tryParse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16);
        return code == null || code == 0 || code > 0x10FFFF
            ? ''
            : String.fromCharCode(code);
      })
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\n\s*\n\s*'), '\n\n')
      .trim();

  static const _months = {
    'Jan': 'Oca', 'Feb': 'Şub', 'Mar': 'Mar', 'Apr': 'Nis', 'May': 'May',
    'Jun': 'Haz', 'Jul': 'Tem', 'Aug': 'Ağu', 'Sep': 'Eyl', 'Oct': 'Eki',
    'Nov': 'Kas', 'Dec': 'Ara',
  };

  /// Akış tarihini UTC'ye çevirir; okunamazsa null.
  @visibleForTesting
  static DateTime? parseDate(String raw) {
    final m = RegExp(r'(\d{1,2}) ([A-Za-z]{3})[a-z]* (\d{4}),? (\d{1,2}):(\d\d)(?::(\d\d))?\s*([+-]\d\d):?(\d\d)?')
            .firstMatch(raw) ??
        RegExp(r'(\d{1,2}) ([A-Za-z]{3})[a-z]* (\d{4}),? (\d{1,2}):(\d\d)(?::(\d\d))?')
            .firstMatch(raw);
    if (m == null) return DateTime.tryParse(raw)?.toUtc();
    final month = _months.keys.toList().indexOf(m[2]!) + 1;
    if (month == 0) return null;
    final time = DateTime.utc(int.parse(m[3]!), month, int.parse(m[1]!),
        int.parse(m[4]!), int.parse(m[5]!), int.parse(m[6] ?? '0'));
    if (m.groupCount < 7) return time;
    final hours = int.parse(m[7]!), minutes = int.parse(m[8] ?? '0');
    return time.subtract(
        Duration(hours: hours, minutes: m[7]!.startsWith('-') ? -minutes : minutes));
  }

  /// "Sat, 10 Oct 2026 13:00:00 +0000" veya "2026-10-10T13:00:00Z"
  /// → "10 Eki 2026"
  static String _formatDate(String raw) {
    final p = raw.split(RegExp(r'\s+'));
    if (p.length >= 4) {
      return '${int.tryParse(p[1]) ?? p[1]} ${_months[p[2]] ?? p[2]} ${p[3]}';
    }
    final iso = DateTime.tryParse(raw)?.toLocal();
    return iso == null
        ? raw
        : '${iso.day} ${_months.values.elementAt(iso.month - 1)} ${iso.year}';
  }
}
