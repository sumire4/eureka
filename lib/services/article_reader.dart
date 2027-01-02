import 'dart:async';
import 'dart:convert';

import 'package:webview_flutter/webview_flutter.dart';

import '../core/edition.dart';

/// Haberin bir paragrafı ya da ara başlığı.
typedef ArticleBlock = ({bool heading, String text});

/// Haberin tam metnini kaynağın kendi sayfasından okur (tarayıcılardaki
/// "Okuyucu" modu gibi). RSS akışı yalnızca giriş kısmını verir.
///
/// Sayfa görünmeyen bir tarayıcıda açılır, metin hazır olur olmaz durdurulur.
/// Metin diske yazılmaz; yalnızca uygulama açıkken bellekte tutulur.
abstract final class ArticleReader {
  static final _cache = <String, List<ArticleBlock>>{};

  static List<ArticleBlock>? cached(String url) => _cache[url];

  static Future<List<ArticleBlock>?> load(String url) async {
    if (isPlayEdition) return null;
    final hit = _cache[url];
    if (hit != null) return hit;
    if (WebViewPlatform.instance == null) return null;

    var failed = false;
    final web = WebViewController();
    try {
      await web.setJavaScriptMode(JavaScriptMode.unrestricted);
      await web.setNavigationDelegate(NavigationDelegate(
        onWebResourceError: (e) => failed |= e.isForMainFrame ?? false,
      ));
      await web.loadRequest(Uri.parse(url));

      final clock = Stopwatch()..start();
      while (!failed && clock.elapsed < const Duration(seconds: 20)) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        final blocks = parse(await web.runJavaScriptReturningResult(_script));
        if (blocks.isNotEmpty) return _cache[url] = blocks;
      }
    } catch (_) {
      // Tam metin alınamazsa akıştaki özet gösterilir.
    } finally {
      unawaited(web.loadRequest(Uri.parse('about:blank')).catchError((_) {}));
    }
    return null;
  }

  /// Android sonucu bir kez daha JSON'a sarar; iOS düz metin verir.
  static List<ArticleBlock> parse(Object? raw) {
    try {
      var value = raw;
      for (var i = 0; i < 2 && value is String; i++) {
        value = json.decode(value);
      }
      return [
        for (final b in value as List)
          if ((b['t'] as String).trim().isNotEmpty)
            (heading: b['h'] == true, text: (b['t'] as String).trim()),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Yayıncının arama motorları için verdiği haber metni (`articleBody`)
  /// esas alınır; sayfadaki paragraflar onunla eşleştirilir. Böylece menü,
  /// ilgili haberler ve reklamlar elenir. Yoksa en çok metin taşıyan bölüm
  /// alınır.
  static const _script = r'''
(function () {
  if (document.readyState === 'loading') return '[]';
  var key = function (s) { return s.toLowerCase().replace(/[^\p{L}\p{N}]/gu, ''); };
  var body = '';
  document.querySelectorAll('script[type="application/ld+json"]').forEach(function (s) {
    try {
      var walk = function (o) {
        if (!o || typeof o !== 'object') return;
        if (typeof o.articleBody === 'string' && o.articleBody.length > body.length) body = o.articleBody;
        Object.keys(o).forEach(function (k) { walk(o[k]); });
      };
      walk(JSON.parse(s.textContent));
    } catch (e) {}
  });
  var box = document.createElement('div');
  box.innerHTML = body.replace(/<script[\s\S]*?<\/script>/gi, '').replace(/<\/p>|<br\s*\/?>/gi, '\n');
  body = box.textContent;

  var nodes = Array.prototype.slice.call(document.querySelectorAll('p,h2,h3,h4,li,blockquote'))
    .filter(function (n) { return !n.querySelector('p,li') && !n.closest('nav,footer,aside,header'); })
    .map(function (n) { return { p: n.parentElement, h: /^H/.test(n.tagName), t: n.textContent.replace(/\s+/g, ' ').trim() }; })
    .filter(function (n) { return n.t; });
  var out = [], seen = {};
  var add = function (n) { var k = key(n.t); if (k && !seen[k]) { seen[k] = 1; out.push({ h: n.h, t: n.t }); } };
  var size = function () { return out.reduce(function (a, b) { return a + key(b.t).length; }, 0); };

  if (body.trim().length > 200) {
    var full = key(body);
    var parents = nodes.filter(function (n) { return n.t.length >= 40 && full.indexOf(key(n.t)) >= 0; })
      .map(function (n) { return n.p; });
    nodes.forEach(function (n) {
      if (parents.indexOf(n.p) >= 0 && full.indexOf(key(n.t)) >= 0) add(n);
    });
    if (size() < full.length * 0.8) {
      if (document.readyState !== 'complete' && size() > 0) return '[]';
      out = body.split(/\n+/).map(function (t) { return { h: false, t: t.trim() }; });
    }
    return JSON.stringify(out);
  }

  if (document.readyState !== 'complete') return '[]';
  var best = null, bestSize = 0;
  nodes.forEach(function (n) {
    if (n.h || n.t.length < 60) return;
    n.p.__len = (n.p.__len || 0) + n.t.length;
    if (n.p.__len > bestSize) { bestSize = n.p.__len; best = n.p; }
  });
  if (bestSize < 400) return '[]';
  nodes.forEach(function (n) { if (n.p === best) add(n); });
  return JSON.stringify(out);
})()
''';
}
