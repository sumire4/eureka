import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/liquid_glass_list.dart';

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

  static const _sources = [
    ('OpenF1', 'Seanslar, telemetri, lastik ve pit verileri', 'https://openf1.org'),
    ('Jolpica F1', 'Puan durumu ve yarış sonuçları', 'https://github.com/jolpica/jolpica-f1'),
    ('Open-Meteo', 'Hava durumu (CC BY 4.0)', 'https://open-meteo.com'),
    ('Motorsport.com', 'Formula 1 haberleri', 'https://tr.motorsport.com/f1/'),
  ];

  @override
  Widget build(BuildContext context) =>
      _page('Veri ve Gizlilik', 'Ayarlar', [
        IosGlassSection(
          header: 'Veri Kaynakları',
          footer: 'Eureka bağımsız bir projedir; Formula 1, FIA veya takımlarla '
              'resmî bir bağı yoktur.',
          children: [
            for (final (name, what, url) in _sources)
              IosGlassTile(
                icon: CupertinoIcons.link,
                iconColor: CupertinoColors.systemBlue,
                title: name,
                subtitle: what,
                onTap: () => openLink(url),
              ),
          ],
        ),
        const IosGlassSection(
          header: 'Gizlilik',
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Profiliniz, ayarlarınız ve kaydettiğiniz haberler bu cihazda '
                'tutulur; geliştiriciye gönderilmez. Uygulamada reklam veya '
                'izleyici yoktur.\n\n'
                'Konumunuz, izin verirseniz, bulunduğunuz ili ve pistlere '
                'uzaklığı cihazda hesaplamak için kullanılır. Hava durumu için '
                'Open-Meteo\'ya yaklaşık 1 km\'ye yuvarlanmış konum gönderilir.\n\n'
                'Gemini\'yi açarsanız haber metni ve yarış verileri, kendi '
                'anahtarınızla Google\'a gönderilir.',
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
      navigationBar: const CupertinoNavigationBar(
          middle: Text('Açık Kaynak Lisansları'), previousPageTitle: 'Ayarlar'),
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
            middle: Text(name), previousPageTitle: 'Lisanslar'),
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
