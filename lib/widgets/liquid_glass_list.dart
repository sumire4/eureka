import 'package:flutter/cupertino.dart';

import '../core/theme/accent.dart';
import '../core/theme/app_surface.dart';

/// iOS "inset grouped" bölümü: başlık, kart ve isteğe bağlı alt açıklama.
class IosGlassSection extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> children;

  /// Ayırıcı çizginin sol boşluğu; simgeli satırlarda yazıyla hizalanır.
  final double dividerInset;

  const IosGlassSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
    this.dividerInset = 16,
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
                      ListDivider(inset: dividerInset),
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

class ListDivider extends StatelessWidget {
  final double inset;
  const ListDivider({super.key, this.inset = 16});

  @override
  Widget build(BuildContext context) => Container(
        height: 0.5,
        margin: EdgeInsets.only(left: inset),
        color: CupertinoColors.separator.resolveFrom(context),
      );
}

/// Satır başındaki içi boş, vurgu renginde simge.
class SettingsIcon extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double glyphSize;
  const SettingsIcon(this.icon,
      {super.key, this.color, this.glyphSize = 21});

  static const double size = 26;

  /// Simgeli satırda yazının başladığı yer.
  static const double textInset = 18 + size + 12;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        child: Icon(icon, size: glyphSize, color: color ?? accentOf(context)),
      );
}

class IosGlassTile extends StatelessWidget {
  final IconData? icon;
  final double iconSize;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const IosGlassTile({
    super.key,
    this.icon,
    this.iconSize = 21,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 11.0),
      leadingSize: SettingsIcon.size,
      leadingToTitle: 12,
      leading: icon == null ? null : SettingsIcon(icon!, glyphSize: iconSize),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 17.0,
          letterSpacing: -0.4,
          color: CupertinoColors.label.resolveFrom(context),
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
