import 'package:flutter/cupertino.dart';

import '../core/haptics.dart';
import '../core/lang.dart';
import 'liquid_glass_list.dart';

/// Basılı tuttukça soldan sağa açık kırmızı dolan satır; dolunca [onDone] çalışır,
/// erken bırakılırsa geri boşalır.
class HoldToConfirmTile extends StatefulWidget {
  final IconData? icon;
  final String title;
  final VoidCallback onDone;

  /// Ekran okuyucuda basılı tutma yerine kullanılır.
  final VoidCallback onAccessibleTap;
  const HoldToConfirmTile(
      {super.key,
      this.icon,
      required this.title,
      required this.onDone,
      required this.onAccessibleTap});

  static const holdTime = Duration(milliseconds: 1600);

  @override
  State<HoldToConfirmTile> createState() => _HoldToConfirmTileState();
}

class _HoldToConfirmTileState extends State<HoldToConfirmTile>
    with SingleTickerProviderStateMixin {
  late final _fill = AnimationController(
      vsync: this,
      duration: HoldToConfirmTile.holdTime,
      reverseDuration: const Duration(milliseconds: 260))
    ..addListener(_tick);
  int _step = 0;
  bool _done = false;

  /// Doldukça hafif titreşim, sonunda güçlü.
  void _tick() {
    final step = (_fill.value * 5).floor();
    if (_fill.status == AnimationStatus.forward && step > _step && step < 5) {
      Haptics.selectionClick();
    }
    _step = step;
    if (_fill.isCompleted && !_done) {
      _done = true;
      Haptics.heavyImpact();
      widget.onDone();
    }
  }

  void _cancel() {
    if (!_done) _fill.reverse();
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  Widget _row(BuildContext context, Color title, Color hint) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(children: [
          if (widget.icon case final icon?) ...[
            SettingsIcon(icon, color: title),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 17, letterSpacing: -0.4, color: title)),
          ),
          Text(tx('Basılı tutun', 'Hold'),
              style: TextStyle(fontSize: 14, color: hint)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final red = CupertinoColors.destructiveRed.resolveFrom(context);
    return Semantics(
      button: true,
      label: widget.title,
      onTap: widget.onAccessibleTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _fill.forward(),
        onTapUp: (_) => _cancel(),
        onTapCancel: _cancel,
        child: Stack(children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _fill,
              builder: (_, child) =>
                  ClipRect(clipper: _LeftClip(_fill.value), child: child),
              child: ColoredBox(color: red.withValues(alpha: 0.24)),
            ),
          ),
          _row(context, red,
              CupertinoColors.secondaryLabel.resolveFrom(context)),
        ]),
      ),
    );
  }
}

class _LeftClip extends CustomClipper<Rect> {
  final double value;
  const _LeftClip(this.value);
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * value, size.height);
  @override
  bool shouldReclip(_LeftClip old) => old.value != value;
}
