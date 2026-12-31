import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/physics.dart';

/// iOS 26 tarzı yüzen sayfa: ekranın neredeyse tepesine çıkar, kenarlardan
/// hafif içeridedir. Tutamaçtan veya başlıktan aşağı çekilerek, içerik en
/// üstteyken aşağı çekip bırakılarak ya da dışına dokunularak kapanır.
///
/// [nested] açıksa sayfanın kendi gezinme yığını olur; alt sayfalar da içinde
/// açılır.
Future<void> showFloatingSheet(BuildContext context,
        {required WidgetBuilder builder, bool nested = false}) =>
    Navigator.of(context, rootNavigator: true)
        .push(_FloatingSheetRoute(builder, nested));

/// Yüzen sayfayı, içinde hangi alt sayfa açık olursa olsun kapatır.
void closeFloatingSheet(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).pop();

class _FloatingSheetRoute extends PopupRoute<void> {
  final WidgetBuilder builder;
  final bool nested;
  _FloatingSheetRoute(this.builder, this.nested);

  @override
  Color get barrierColor => const Color(0x66000000);

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => 'Kapat';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 450);

  @override
  Simulation createSimulation({required bool forward}) => SpringSimulation(
        SpringDescription.withDurationAndBounce(
            duration: const Duration(milliseconds: 420)),
        controller!.value,
        forward ? 1 : 0,
        0,
        snapToEnd: true,
      );

  void _drag(double fraction) => controller!.value -= fraction;

  void _release(double velocity) {
    if (velocity > 700 || (velocity > -200 && controller!.value < 0.7)) {
      if (isCurrent) navigator?.pop();
    } else {
      controller!.animateWith(createSimulation(forward: true));
    }
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) =>
      CupertinoUserInterfaceLevel(
        data: CupertinoUserInterfaceLevelData.elevated,
        child: _FloatingSheet(route: this),
      );

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation, Widget child) =>
      SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero)
            .animate(animation),
        child: child,
      );
}

class _FloatingSheet extends StatefulWidget {
  final _FloatingSheetRoute route;
  const _FloatingSheet({required this.route});

  @override
  State<_FloatingSheet> createState() => _FloatingSheetState();
}

class _FloatingSheetState extends State<_FloatingSheet> {
  static const _margin = 8.0;

  /// Tutamaç için başlığın üstünde bırakılan boşluk.
  static const _handleSpace = 14.0;

  final _nestedKey = GlobalKey<NavigatorState>();

  /// İçerik en üstteyken bu kadar aşağı çekilip bırakılırsa sayfa kapanır.
  static const _pullToClose = 90.0;
  bool _closing = false;

  bool _onScroll(ScrollUpdateNotification n) {
    if (!_closing &&
        n.metrics.axis == Axis.vertical &&
        n.dragDetails == null && // parmak kalktı
        n.metrics.pixels < -_pullToClose &&
        widget.route.isCurrent) {
      _closing = true;
      closeFloatingSheet(context);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final top = media.padding.top + _margin;
    final height = media.size.height - top - _margin;
    final radius = BorderRadius.circular(38);

    Widget content = Builder(builder: widget.route.builder);
    if (widget.route.nested) {
      content = NavigatorPopHandler(
        onPopWithResult: (_) => _nestedKey.currentState?.maybePop(),
        child: Navigator(
          key: _nestedKey,
          onGenerateRoute: (_) =>
              CupertinoPageRoute(builder: widget.route.builder),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(_margin, top, _margin, _margin),
      child: MediaQuery(
        data: media.copyWith(
          size: Size(media.size.width - 2 * _margin, height),
          padding: const EdgeInsets.only(top: _handleSpace, bottom: 12),
          viewInsets: EdgeInsets.only(
              bottom: math.max(0, media.viewInsets.bottom - _margin)),
        ),
        child: GestureDetector(
          onVerticalDragUpdate: (d) =>
              widget.route._drag(d.primaryDelta! / height),
          onVerticalDragEnd: (d) =>
              widget.route._release(d.primaryVelocity ?? 0),
          onVerticalDragCancel: () => widget.route._release(0),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: radius,
                side: BorderSide(
                  width: 0.8,
                  color: isDark
                      ? const Color(0x33FFFFFF)
                      : const Color(0x14000000),
                ),
              ),
            ),
            child: ClipRSuperellipse(
              borderRadius: radius,
              child: ColoredBox(
                color:
                    CupertinoColors.systemGroupedBackground.resolveFrom(context),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: NotificationListener<ScrollUpdateNotification>(
                        onNotification: _onScroll,
                        child: content,
                      ),
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: IgnorePointer(
                        child: Container(
                          width: 36,
                          height: 5,
                          margin: const EdgeInsets.only(top: 6),
                          decoration: BoxDecoration(
                            color: CupertinoColors.tertiaryLabel
                                .resolveFrom(context),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sayfa başlığındaki yuvarlak cam düğme.
class SheetButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;
  const SheetButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap,
      this.color});

  @override
  Widget build(BuildContext context) => CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
          ),
          child: Icon(icon,
              size: 17,
              semanticLabel: label,
              color:
                  color ?? CupertinoColors.secondaryLabel.resolveFrom(context)),
        ),
      );
}
