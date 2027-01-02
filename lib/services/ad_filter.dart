import '../core/edition.dart';

/// Uygulama içi tarayıcıda reklamları ayıklar.
///
/// webview_flutter ağ isteklerini kesmeye izin vermediği için bu, sayfanın
/// içinde çalışır: reklam ağlarının betik ve çerçevelerini eklenirken
/// engeller, reklam kutularını gizler. Bu yüzden her reklamı yakalayamaz.
abstract final class AdFilter {
  static const _hosts = [
    'doubleclick.net', 'googlesyndication.com', 'googleadservices.com',
    'googletagservices.com', 'adservice.google', 'amazon-adsystem.com',
    'criteo.', 'taboola.com', 'outbrain.com', 'teads.tv', 'pubmatic.com',
    'rubiconproject.com', 'adnxs.com', 'smartadserver.com', 'seedtag.com',
    'connatix.com', 'primis.tech', 'vidazoo.com', 'casalemedia.com',
    'openx.net', 'adform.net', 'mgid.com', 'yieldlove', 'bidswitch.net',
    '3lift.com', 'sharethrough.com', 'media.net', 'adsrvr.org', 'gumgum.com',
    'inmobi.com', 'ex.co', 'playwire.com', 'freestar', 'admatic', 'admost',
    'gemius', 'popads.net', 'propellerads', 'onetag-sys.com', 'adskeeper',
  ];

  static bool isAd(String url) {
    if (isPlayEdition) return false;
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return host.isNotEmpty && _hosts.any(host.contains);
  }

  static final script = '''
(function () {
  if (window.__eurekaAds || !document.documentElement) return;
  window.__eurekaAds = true;
  var hosts = ${_hosts.map((h) => "'$h'").toList()};
  var bad = function (u) {
    try { var h = new URL(u, location.href).hostname; return hosts.some(function (x) { return h.indexOf(x) >= 0; }); }
    catch (e) { return false; }
  };
  var isAd = function (n) {
    return n && n.nodeType === 1 && /^(SCRIPT|IFRAME|IMG|LINK)\$/.test(n.tagName) && bad(n.src || n.href || '');
  };
  ['appendChild', 'insertBefore'].forEach(function (m) {
    var old = Node.prototype[m];
    Node.prototype[m] = function (n) { return isAd(n) ? n : old.apply(this, arguments); };
  });
  var css = document.createElement('style');
  css.textContent = [
    'ins.adsbygoogle', '[id^="google_ads"]', '[id^="div-gpt-ad"]', '[id*="gpt-ad"]',
    '[data-google-query-id]', '[data-ad-slot]', '[data-ad-unit]', '[data-ad]',
    '[class^="ad-"]', '[class*=" ad-"]', '[class^="ads-"]', '[class*=" ads-"]',
    '[class*="advert"]', '[class*="ad_wrapper"]', '[class*="ad-container"]', '[class*="banner-ad"]',
    '[id^="ad-"]', '[id^="ad_"]', '[id*="taboola"]', '[class*="taboola"]', '[id*="outbrain"]',
    '.OUTBRAIN', '[class*="sticky-ad"]', '[class*="ad-sticky"]', 'amp-ad',
    'iframe[src*="ads"]'
  ].join(',') + '{display:none!important;height:0!important;min-height:0!important}';
  document.documentElement.appendChild(css);
  var sweep = function () {
    document.querySelectorAll('iframe,script[src],img').forEach(function (n) { if (isAd(n)) n.remove(); });
  };
  // Reklamı gelmeyen, yalnızca "Reklam" yazan boş kutular da kapanır.
  var label = /^["']?(reklam|advertisement|advertising|ad)["']?\$/i;
  var collapse = function () {
    document.querySelectorAll('div,aside,section').forEach(function (n) {
      if (n.offsetHeight < 40 || n.querySelector('img,video,p,a,button,input')) return;
      var t = n.textContent.trim();
      var hit = t ? label.test(t)
        : ['::before', '::after'].some(function (p) { return label.test(getComputedStyle(n, p).content); });
      if (!hit) return;
      while (n.parentElement && n.parentElement !== document.body &&
             n.parentElement.children.length === 1 && n.parentElement.textContent.trim() === t) n = n.parentElement;
      n.style.setProperty('display', 'none', 'important');
    });
  };
  var timer = null;
  var clean = function () {
    sweep();
    if (!timer) timer = setTimeout(function () { timer = null; collapse(); }, 300);
  };
  clean();
  addEventListener('load', clean);
  new MutationObserver(clean).observe(document.documentElement, { childList: true, subtree: true });
})();
''';
}
