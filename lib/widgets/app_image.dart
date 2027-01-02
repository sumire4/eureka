import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';

import '../core/edition.dart';

/// Ağ görseli: diske önbelleklenir ve ekranda göründüğü boyutta çözülür.
/// Tam boy görselleri belleğe açmadığı için listeler takılmadan kayar.
class AppImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Alignment alignment;
  final ImageErrorWidgetBuilder? errorBuilder;

  const AppImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit,
    this.alignment = Alignment.center,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    // Resmî F1 logoları, araç ve pilot görselleri Play sürümünde gösterilmez.
    if (isPlayEdition && url.contains('formula1.com')) {
      return errorBuilder?.call(context, 'F1 görseli', null) ??
          SizedBox(width: width, height: height);
    }

    final screen = MediaQuery.sizeOf(context).width;
    final w = width == null || width!.isInfinite ? null : width;
    // Yalnızca yükseklik biliniyorsa 16:9 varsay; ekrandan geniş çözme.
    final target = math.min(
        screen, w == null && height == null ? screen : math.max(w ?? 0, (height ?? 0) * 16 / 9));

    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      memCacheWidth: (target * MediaQuery.devicePixelRatioOf(context)).round(),
      fadeInDuration: const Duration(milliseconds: 180),
      fadeOutDuration: const Duration(milliseconds: 100),
      errorListener: (_) {},
      errorWidget: (context, _, error) =>
          errorBuilder?.call(context, error, null) ?? const SizedBox.shrink(),
    );
  }
}
