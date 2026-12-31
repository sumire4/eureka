import 'package:flutter/cupertino.dart';

import '../core/theme/accent.dart';
import '../core/theme/app_surface.dart';

/// iOS "inset grouped" bölümü: başlık, kart ve isteğe bağlı alt açıklama.
class IosGlassSection extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> children;

  const IosGlassSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
  });

  static const double _radius = 22;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.only(left: 14.0, bottom: 6.0),
              child: Text(
                header!,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: secondary,
                ),
              ),
            ),
          DecoratedBox(
            decoration: cardDecoration(context, radius: _radius),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_radius),
              child: Column(
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0)
                      Container(
                        height: 0.5,
                        margin: const EdgeInsets.only(left: 54),
                        color: CupertinoColors.separator.resolveFrom(context),
                      ),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Text(
                footer!,
                style: TextStyle(fontSize: 12.5, height: 1.35, color: secondary),
              ),
            ),
        ],
      ),
    );
  }
}

class IosGlassTile extends StatelessWidget {
  final IconData icon;

  /// Boşsa vurgu rengi.
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const IosGlassTile({
    super.key,
    required this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = CupertinoDynamicColor.resolve(iconColor ?? accentOf(context), context);
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 11.0),
      leading: Container(
        padding: const EdgeInsets.all(6.0),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(9.0),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16.0,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.3,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12.5,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            )
          : null,
      trailing: trailing ??
          (onTap != null ? const CupertinoListTileChevron() : null),
      onTap: onTap,
    );
  }
}
