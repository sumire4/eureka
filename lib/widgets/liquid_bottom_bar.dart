import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/haptics.dart';
import '../core/theme/accent.dart';
import 'glass_blur.dart';
import '../core/lang.dart';

class LiquidBottomBarItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const LiquidBottomBarItem({
    required this.icon,
    required this.activeIcon,
    this.label = '',
  });
}

class LiquidPillBottomBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<LiquidBottomBarItem> items;
  final bool isCompact; // Aşağı kaydırınca küçülme bayrağı

  /// Doluysa sağda aynı boyda, ayrı bir yuvarlak arama düğmesi çıkar.
  final VoidCallback? onSearch;
  final bool searchSelected;

  // Standart ve Kompakt Ölçüler
  static const double _barHeightNormal = 62.0;
  static const double _barHeightCompact = 52.0;
  static const double _iconSize = 22.0;
  static const double _fontSize = 10.0;

  const LiquidPillBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.isCompact = false,
    this.onSearch,
    this.searchSelected = false,
  });

  @override
  State<LiquidPillBottomBar> createState() => _LiquidPillBottomBarState();
}

class _LiquidPillBottomBarState extends State<LiquidPillBottomBar> {
  int? _hoveredIndex;

  void _updateIndexFromPosition(Offset localPosition, double itemWidth) {
    const double horizontalMargin = 4.0;
    final double dx = localPosition.dx - horizontalMargin;

    if (dx >= 0 && itemWidth > 0) {
      final int newIndex = (dx / itemWidth)
          .floor()
          .clamp(0, widget.items.length - 1);

      if (newIndex != _hoveredIndex) {
        setState(() => _hoveredIndex = newIndex);
        Haptics.selectionClick();
        widget.onTap(newIndex);
      }
    }
  }

  Widget _searchButton(Color activeFill, Color inactive) {
    final selected = widget.searchSelected;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: tx('Arama', 'Search'),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.lightImpact();
          widget.onSearch!();
        },
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? activeFill : activeFill.withValues(alpha: 0),
            ),
            child: Icon(
              CupertinoIcons.search,
              size: 24,
              color: selected ? accentOf(context) : inactive,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    // Arama açıkken kapsülde seçili sekme yoktur.
    final searching = widget.searchSelected && _hoveredIndex == null;
    final activeIndex = _hoveredIndex ?? widget.currentIndex;

    final currentBarHeight = widget.isCompact
        ? LiquidPillBottomBar._barHeightCompact
        : LiquidPillBottomBar._barHeightNormal;

    // Yükseklikten büyük yarıçap: animasyon boyunca tam hap biçimi.
    const double barRadius = 40;
    const double pillRadius = 40;

    // Figma iOS 27 Renk ve Gölgeleri
    final glassTopColor = isDark
        ? const Color(0xFF3A3A3E).withValues(alpha: 0.42)
        : const Color(0xFFFFFFFF).withValues(alpha: 0.62);

    final glassBottomColor = isDark
        ? const Color(0xFF1C1C1E).withValues(alpha: 0.60)
        : const Color(0xFFFFFFFF).withValues(alpha: 0.46);

    final activePillColor = isDark
        ? CupertinoColors.white.withValues(alpha: 0.15)
        : CupertinoColors.black.withValues(alpha: 0.07);

    final inactiveLabelColor = isDark
        ? const Color(0xFFEBEBF5).withValues(alpha: 0.72)
        : const Color(0xFF3C3C43);

    final shadowColor = isDark
        ? CupertinoColors.black.withValues(alpha: 0.45)
        : CupertinoColors.black.withValues(alpha: 0.12);

    // Kapsül ve arama düğmesi aynı camdan.
    Widget glass(Widget child) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(barRadius),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: widget.isCompact ? 16 : 28,
                spreadRadius: -4,
                offset: Offset(0, widget.isCompact ? 6 : 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(barRadius),
            child: GlassBlur(
              radius: barRadius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [glassTopColor, glassBottomColor],
                  ),
                ),
                child: child,
              ),
            ),
          ),
        );

    // Büyük yazı boyutunda sabit yükseklikli bar taşmasın.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: RepaintBoundary(
        child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: bottomPadding > 0 ? 4 : 12,
        ),
        child: Center(
          // Kaydırırken hafif küçülme animasyonu (Scale 0.94x)
          child: AnimatedScale(
            scale: widget.isCompact ? 0.94 : 1.0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(maxWidth: widget.onSearch == null ? 360 : 430),
              // Yüksekliğin animasyonla daralması
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                height: currentBarHeight,
                child: Row(children: [
                  Expanded(
                    child: glass(LayoutBuilder(
                          builder: (context, constraints) {
                            const double horizontalMargin = 4.0;
                            final double availableWidth = constraints.maxWidth - (horizontalMargin * 2);
                            final double dynamicItemWidth = availableWidth / widget.items.length;

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (d) => _updateIndexFromPosition(d.localPosition, dynamicItemWidth),
                              onPanUpdate: (d) => _updateIndexFromPosition(d.localPosition, dynamicItemWidth),
                              onPanEnd: (_) => setState(() => _hoveredIndex = null),
                              onPanCancel: () => setState(() => _hoveredIndex = null),
                              child: Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  // 1. Kayan Aktif Hap (Yüksekliği de barla orantılı küçülür)
                                  AnimatedPositioned(
                                    duration: const Duration(milliseconds: 240),
                                    curve: Curves.easeOutCubic,
                                    left: horizontalMargin + (activeIndex * dynamicItemWidth),
                                    // Barla birlikte küçülür, animasyonda kaymaz.
                                    top: 4,
                                    bottom: 4,
                                    width: dynamicItemWidth,
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 240),
                                      decoration: BoxDecoration(
                                        color: searching
                                            ? activePillColor.withValues(alpha: 0)
                                            : activePillColor,
                                        borderRadius: BorderRadius.circular(pillRadius),
                                      ),
                                    ),
                                  ),

                                  // 2. İkonlar ve Metinler
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: horizontalMargin),
                                    child: Row(
                                      children: List.generate(widget.items.length, (index) {
                                        final isSelected =
                                            !searching && index == activeIndex;
                                        final isDragging = _hoveredIndex != null && isSelected;
                                        final item = widget.items[index];
                                        final color = isSelected
                                            ? accentOf(context)
                                            : inactiveLabelColor;

                                        return Expanded(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              Haptics.lightImpact();
                                              widget.onTap(index);
                                            },
                                            child: SizedBox(
                                              height: double.infinity,
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  AnimatedScale(
                                                    scale: isDragging ? 1.15 : (isSelected ? 1.05 : 1.0),
                                                    duration: const Duration(milliseconds: 180),
                                                    curve: Curves.easeOutCubic,
                                                    child: Icon(
                                                      isSelected ? item.activeIcon : item.icon,
                                                      size: LiquidPillBottomBar._iconSize,
                                                      color: color,
                                                    ),
                                                  ),
                                                  // Kaydırma esnasında etiket hafifçe gizlenir, sadece şık ikon kalır
                                                  AnimatedCrossFade(
                                                    duration: const Duration(milliseconds: 180),
                                                    crossFadeState: widget.isCompact
                                                        ? CrossFadeState.showSecond
                                                        : CrossFadeState.showFirst,
                                                    firstChild: Padding(
                                                      padding: const EdgeInsets.only(top: 2.5),
                                                      child: Text(
                                                        item.label,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontFamily: 'SF Pro',
                                                          fontSize: LiquidPillBottomBar._fontSize,
                                                          fontWeight: isSelected
                                                              ? FontWeight.w600
                                                              : FontWeight.w500,
                                                          color: color,
                                                          decoration: TextDecoration.none,
                                                        ),
                                                      ),
                                                    ),
                                                    secondChild: const SizedBox.shrink(),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        )),
                  ),
                  if (widget.onSearch != null) ...[
                    const SizedBox(width: 8),
                    AspectRatio(
                      aspectRatio: 1,
                      child: glass(_searchButton(
                          activePillColor, inactiveLabelColor)),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    )));
  }
}
