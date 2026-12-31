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

  static const double _radius = 12;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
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
                        margin: const EdgeInsets.only(left: 16),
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
  /// Vurgu renginde, isteğe bağlı simge.
  final IconData? icon;
  final String title;

  /// Boşsa normal metin rengi.
  final Color? titleColor;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const IosGlassTile({
    super.key,
    this.icon,
    required this.title,
    this.titleColor,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 11.0),
      leadingSize: 24,
      leadingToTitle: 12,
      leading:
          icon == null ? null : Icon(icon, size: 22, color: accentOf(context)),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 17.0,
          letterSpacing: -0.4,
          color: CupertinoDynamicColor.resolve(
              titleColor ?? CupertinoColors.label, context),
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
