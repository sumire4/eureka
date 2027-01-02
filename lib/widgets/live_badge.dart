import 'package:flutter/cupertino.dart';

import '../core/lang.dart';
import '../services/live_timing.dart';

/// Yanıp sönen noktalı "CANLI" simgesi; yanında varsa bayrak durumu.
class LiveBadge extends StatefulWidget {
  final TrackFlag flag;
  const LiveBadge({super.key, this.flag = TrackFlag.clear});

  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<LiveBadge>
    with SingleTickerProviderStateMixin {
  late final _pulse =
      AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  static const _text = TextStyle(
      fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.4);

  Widget _pill(Color color, List<Widget> children) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      );

  @override
  Widget build(BuildContext context) {
    const yellow = Color(0xFFFFCC00), black = CupertinoColors.black;
    final (label, color) = switch (widget.flag) {
      TrackFlag.clear => (null, yellow),
      TrackFlag.yellow => (tx('SARI', 'YELLOW'), yellow),
      TrackFlag.safetyCar => ('SC', yellow),
      TrackFlag.virtualSafetyCar => ('VSC', yellow),
      TrackFlag.red => (tx('DURDU', 'STOPPED'), const Color(0xFFD1D1D6)),
    };
    return FittedBox(
      child: Row(
        children: [
          _pill(const Color(0xFFE10600), [
            FadeTransition(
              opacity: Tween(begin: 1.0, end: 0.25).animate(_pulse),
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                    color: CupertinoColors.white, shape: BoxShape.circle),
              ),
            ),
            const SizedBox(width: 5),
            Text(tx('CANLI', 'LIVE'),
                style: _text.copyWith(color: CupertinoColors.white)),
          ]),
          if (label != null) ...[
            const SizedBox(width: 5),
            _pill(color, [Text(label, style: _text.copyWith(color: black))]),
          ],
        ],
      ),
    );
  }
}
