import 'package:flutter/cupertino.dart';

import '../services/feed_store.dart';
import 'app_image.dart';

/// Akışın site simgesi; yüklenemezse sitenin baş harfi.
class FeedIcon extends StatelessWidget {
  final NewsFeed feed;
  final double size;
  const FeedIcon(this.feed, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final color = Color(feed.color);
    final letter = Center(
      child: Text(
        feed.title.substring(0, 1).toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * 0.5,
          fontWeight: FontWeight.w800,
          color: color.computeLuminance() > 0.6
              ? CupertinoColors.black
              : CupertinoColors.white,
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.23),
        border: Border.all(
            width: 0.6, color: CupertinoColors.separator.resolveFrom(context)),
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.23),
      ),
      child: feed.icon == null
          ? letter
          : AppImage(feed.icon!,
              width: size,
              height: size,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => letter),
    );
  }
}
