// Video player (feature: video). Stub: template/stubs/video.dart.
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

const bool videoAvailable = true;

class AppVideo extends StatefulWidget {
  const AppVideo({super.key, required this.url, required this.aspect, this.autoplay = false, this.loop = false, this.muted = false, this.controls = true});
  final String url;
  final double aspect;
  final bool autoplay, loop, muted, controls;
  @override
  State<AppVideo> createState() => _AppVideoState();
}

class _AppVideoState extends State<AppVideo> {
  VideoPlayerController? c;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(AppVideo old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) { c?.dispose(); c = null; failed = false; _open(); }
    else { c?.setLooping(widget.loop); c?.setVolume(widget.muted ? 0 : 1); }
  }

  void _open() {
    final uri = Uri.tryParse(widget.url);
    if (uri == null || !uri.hasScheme) { setState(() => failed = true); return; }
    final ctrl = VideoPlayerController.networkUrl(uri);
    c = ctrl;
    ctrl.initialize().then((_) {
      if (!mounted || c != ctrl) return;
      ctrl..setLooping(widget.loop)..setVolume(widget.muted ? 0 : 1);
      if (widget.autoplay) ctrl.play();
      setState(() {});
    }).catchError((_) { if (mounted) setState(() => failed = true); });
    ctrl.addListener(() { if (mounted) setState(() {}); });
  }

  @override
  void dispose() { c?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final ctrl = c;
    final ready = ctrl != null && ctrl.value.isInitialized;
    return AspectRatio(
      aspectRatio: widget.aspect,
      child: Container(
        color: Colors.black,
        child: failed
            ? const Center(child: Text("Couldn't play this video", style: TextStyle(color: Colors.white70)))
            : !ready
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : Stack(fit: StackFit.expand, children: [
                    FittedBox(fit: BoxFit.contain, child: SizedBox(width: ctrl.value.size.width, height: ctrl.value.size.height, child: VideoPlayer(ctrl))),
                    if (widget.controls) ...[
                      Center(
                        child: AnimatedOpacity(
                          opacity: ctrl.value.isPlaying ? 0 : 1,
                          duration: const Duration(milliseconds: 200),
                          child: IconButton.filled(
                            iconSize: 36,
                            style: IconButton.styleFrom(backgroundColor: Colors.black54),
                            tooltip: ctrl.value.isPlaying ? 'Pause' : 'Play',
                            onPressed: () => ctrl.value.isPlaying ? ctrl.pause() : ctrl.play(),
                            icon: Icon(ctrl.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white),
                          ),
                        ),
                      ),
                      Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: () => ctrl.value.isPlaying ? ctrl.pause() : ctrl.play())),
                      Positioned(left: 0, right: 0, bottom: 0, child: VideoProgressIndicator(ctrl, allowScrubbing: true, padding: const EdgeInsets.all(8))),
                    ],
                  ]),
      ),
    );
  }
}
