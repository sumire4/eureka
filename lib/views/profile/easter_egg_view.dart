import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../../core/lang.dart';

/// Ayarlar'daki build numarasına art arda dokununca açılan gizli ekran.
/// [asset] videosunu oynatır; dosya boşsa sürprizin yakında geleceğini söyler.
class EasterEggView extends StatefulWidget {
  const EasterEggView({super.key});

  static const asset = 'assets/easter_egg/video.mp4';

  static Future<void> open(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const EasterEggView(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ));

  @override
  State<EasterEggView> createState() => _EasterEggViewState();
}

class _EasterEggViewState extends State<EasterEggView> {
  VideoPlayerController? _video;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    VideoPlayerController? video;
    try {
      video = VideoPlayerController.asset(EasterEggView.asset);
      await video.initialize();
      if (!mounted) {
        await video.dispose();
        return;
      }
      video.addListener(_closeAtEnd);
      setState(() => _video = video);
      await video.play();
    } catch (_) {
      if (_video == null) await video?.dispose();
      if (mounted) setState(() => _missing = true);
    }
  }

  void _closeAtEnd() {
    if (_video?.value.isCompleted ?? false) {
      _video!.removeListener(_closeAtEnd);
      _close();
    }
  }

  void _close() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: CupertinoColors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (video != null && !_missing)
              AspectRatio(
                  aspectRatio: video.value.aspectRatio,
                  child: VideoPlayer(video))
            else if (_missing)
              DefaultTextStyle(
                style: TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🏁', style: TextStyle(fontSize: 64)),
                    SizedBox(height: 12),
                    Text(tx('Buldun! Sürpriz yakında burada.',
                        'You found it! The surprise is coming soon.')),
                  ],
                ),
              )
            else
              const CupertinoActivityIndicator(color: CupertinoColors.white),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: CupertinoButton(
                  onPressed: _close,
                  child: Icon(CupertinoIcons.xmark_circle_fill,
                      semanticLabel: tx('Kapat', 'Close'),
                      size: 32,
                      color: Color(0xB3FFFFFF)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ayarlar'ın en altındaki sürüm yazısı. Kısa aralıklarla 7 dokunuş gizli
/// ekranı açar.
class BuildNumberLabel extends StatefulWidget {
  final String version, build;
  const BuildNumberLabel(
      {super.key, required this.version, required this.build});

  static const taps = 7;

  @override
  State<BuildNumberLabel> createState() => _BuildNumberLabelState();
}

class _BuildNumberLabelState extends State<BuildNumberLabel> {
  int _count = 0;
  DateTime _last = DateTime(0);

  void _tap() {
    final now = DateTime.now();
    if (now.difference(_last) > const Duration(seconds: 1)) _count = 0;
    _last = now;
    if (++_count < BuildNumberLabel.taps) return;
    _count = 0;
    EasterEggView.open(context);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
          child: Text(
            'Eureka ${widget.version}\nBuild ${widget.build}',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: CupertinoColors.secondaryLabel.resolveFrom(context)),
          ),
        ),
      ),
    );
  }
}
