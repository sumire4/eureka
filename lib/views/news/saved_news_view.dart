import 'package:flutter/cupertino.dart';

import '../../services/saved_news_store.dart';
import '../../widgets/app_image.dart';
import '../../widgets/liquid_glass_list.dart';
import 'news_detail_view.dart';
import '../../core/lang.dart';

/// Profildeki "Kaydedilen Haberler" ekranı.
class SavedNewsView extends StatelessWidget {
  const SavedNewsView({super.key});

  @override
  Widget build(BuildContext context) {
    final store = SavedNewsStore.instance;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(tx('Kaydedilen Haberler', 'Saved News')),
        previousPageTitle: tx('Hesap', 'Account'),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final items = store.items;
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Text(
                    tx('Haberlerdeki yer imi simgesine dokunduğunuzda haber burada görünür.',
                        'Tap the bookmark icon on a story and it will appear here.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: secondary, height: 1.4),
                  ),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.only(top: 12, bottom: 40),
              children: [
                IosGlassSection(
                  children: [
                    for (final (i, item) in items.indexed)
                      CupertinoListTile(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        leadingSize: 48,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: item.imageUrl == null
                              ? Icon(CupertinoIcons.news, color: secondary)
                              : AppImage(
                                  item.imageUrl!,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      Icon(CupertinoIcons.news, color: secondary),
                                ),
                        ),
                        title: Text(
                          item.title,
                          maxLines: 2,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(newsDate(item.pubDate)),
                        trailing: CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => store.toggle(item),
                          child: const Icon(CupertinoIcons.bookmark_fill,
                              size: 19, color: Color(0xFFE10600)),
                        ),
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) =>
                                NewsDetailView(allNews: items, initialIndex: i),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
