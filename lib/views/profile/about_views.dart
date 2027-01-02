import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/liquid_glass_list.dart';
import '../../core/lang.dart';

Future<void> openLink(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

Widget _page(String title, String back, List<Widget> children) =>
    CupertinoPageScaffold(
      navigationBar:
          CupertinoNavigationBar(middle: Text(title), previousPageTitle: back),
      child: ListView(
        physics: const BouncingScrollPhysics(),
        children: [const SizedBox(height: 12), ...children, const SizedBox(height: 48)],
      ),
    );

/// Verilerin nereden geldiği ve gizlilik özeti.
class DataSourcesView extends StatelessWidget {
  const DataSourcesView({super.key});

  static List<(String, String, String)> get _sources => [
    ('OpenF1', tx('Seanslar, telemetri, lastik ve pit verileri',
        'Sessions, telemetry, tyre and pit data'), 'https://openf1.org'),
    (tx('F1 canlı zamanlama', 'F1 live timing'), tx('Seans sürerken tur ve sıralama',
        'Lap and order during a session'), 'https://github.com/JustAman62/undercut-f1'),
    ('Jolpica F1', tx('Puan durumu ve yarış sonuçları', 'Standings and race results'), 'https://github.com/jolpica/jolpica-f1'),
    ('Wikimedia Commons', tx('Eski pilotların fotoğrafları', 'Photos of former drivers'), 'https://commons.wikimedia.org'),
    ('Open-Meteo', tx('Hava durumu (CC BY 4.0)', 'Weather (CC BY 4.0)'), 'https://open-meteo.com'),
    ('Motorsport.com', tx('Formula 1 haberleri', 'Formula 1 news'), 'https://tr.motorsport.com/f1/'),
  ];

  @override
  Widget build(BuildContext context) =>
      _page(tx('Veri ve Gizlilik', 'Data & Privacy'), tx('Hesap', 'Account'), [
        IosGlassSection(
          header: tx('Veri Kaynakları', 'Data Sources'),
          footer: tx('Eureka bağımsız bir projedir; Formula 1, FIA veya takımlarla '
              'resmî bir bağı yoktur.',
              'Eureka is an independent project with no official ties to Formula 1, the FIA or the teams.'),
          children: [
            for (final (name, what, url) in _sources)
              IosGlassTile(
                title: name,
                subtitle: what,
                onTap: () => openLink(url),
              ),
          ],
        ),
        IosGlassSection(
          header: tx('Gizlilik', 'Privacy'),
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                tx('Profiliniz, ayarlarınız, kaydettiğiniz haberler ve son '
                'aramalarınız bu cihazda '
                'tutulur; geliştiriciye gönderilmez. Uygulamada reklam veya '
                'izleyici yoktur.\n\n'
                'Konumunuz, izin verirseniz, bulunduğunuz ili ve pistlere '
                'uzaklığı cihazda hesaplamak için kullanılır. Hava durumu için '
                'Open-Meteo\'ya yaklaşık 1 km\'ye yuvarlanmış konum gönderilir.\n\n'
                'Haberler ve site simgeleri, seçtiğiniz akışların sitelerinden '
                'doğrudan indirilir.\n\n'
                'Bildirimler yarış takvimine göre telefonda kurulur; bildirim '
                'sunucusu yoktur.\n\n'
                'Gemini\'yi açarsanız haber metni ve yarış verileri, kendi '
                'anahtarınızla Google\'a gönderilir.',
                'Your profile, settings, saved news and recent searches stay on this device and are not sent to the developer. The app has no ads or trackers.\n\nIf you allow it, your location is used on the device to find your city and the distance to circuits. For the weather, a location rounded to about 1 km is sent to Open-Meteo.\n\nNews and site icons are downloaded directly from the sites of the feeds you choose.\n\nNotifications are scheduled on the phone from the race calendar; there is no notification server.\n\nIf you turn on Gemini, news text and race data are sent to Google with your own key.'),
                style: TextStyle(fontSize: 14.5, height: 1.4),
              ),
            ),
          ],
        ),
      ]);
}

/// Kullanılan açık kaynak paketlerin lisansları.
class LicensesView extends StatefulWidget {
  const LicensesView({super.key});

  @override
  State<LicensesView> createState() => _LicensesViewState();
}

class _LicensesViewState extends State<LicensesView> {
  late final Future<List<MapEntry<String, List<String>>>> _licenses = _load();

  static Future<List<MapEntry<String, List<String>>>> _load() async {
    final map = <String, List<String>>{};
    await for (final entry in LicenseRegistry.licenses) {
      final text = entry.paragraphs.map((p) => p.text).join('\n\n');
      for (final p in entry.packages) {
        (map[p] ??= []).add(text);
      }
    }
    return map.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
  }

  @override
  Widget build(BuildContext context) {
    final separator = CupertinoColors.separator.resolveFrom(context);
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
          middle: Text(tx('Açık Kaynak Lisansları', 'Open Source Licences')), previousPageTitle: tx('İleri Seviye', 'Advanced')),
      child: FutureBuilder(
        future: _licenses,
        builder: (context, snap) {
          final list = snap.data;
          if (list == null) {
            return const Center(child: CupertinoActivityIndicator(radius: 14));
          }
          return ListView.separated(
            physics: const BouncingScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, _) => Container(
                height: 0.5,
                margin: const EdgeInsets.only(left: 20),
                color: separator),
            itemBuilder: (context, i) => CupertinoListTile(
              title: Text(list[i].key),
              trailing: const CupertinoListTileChevron(),
              onTap: () => Navigator.of(context).push(CupertinoPageRoute(
                builder: (_) => _LicenseText(list[i].key, list[i].value),
              )),
            ),
          );
        },
      ),
    );
  }
}

class _LicenseText extends StatelessWidget {
  final String name;
  final List<String> texts;
  const _LicenseText(this.name, this.texts);

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
            middle: Text(name), previousPageTitle: tx('Lisanslar', 'Licences')),
        child: ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
          itemCount: texts.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.only(bottom: 28),
            child: Text(texts[i],
                style: const TextStyle(fontSize: 13, height: 1.4)),
          ),
        ),
      );
}
