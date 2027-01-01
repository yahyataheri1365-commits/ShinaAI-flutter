// The video editor's engine (feature: videoedit): picking clips, previews and the MP4 export.
// Stub: template/stubs/videoedit.dart.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as pve;
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

const bool videoEditAvailable = true;

/// The shape of every export: upright, as phones are held.
const _canvas = Size(720, 1280);

/// Copies what was picked into the app's own folder, so a project still opens tomorrow.
Future<String> _keep(XFile file) async {
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/clips');
  await dir.create(recursive: true);
  final dot = file.name.lastIndexOf('.');
  final path = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}${dot < 0 ? '' : file.name.substring(dot)}';
  await File(file.path).copy(path);
  return path;
}

Future<List<String>> pickPhotos() async => [for (final f in await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 90)) await _keep(f)];

Future<String?> pickClip() async {
  final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
  return file == null ? null : _keep(file);
}

bool clipExists(String path) => path.isNotEmpty && File(path).existsSync();

/// Deletes the app's own copies of clips that are no longer used.
void dropClips(List<String> paths) {
  for (final path in paths) {
    if (clipExists(path)) File(path).delete().ignore();
  }
}

Future<double> clipSeconds(String path) async => (await pve.ProVideoEditor.instance.getMetadata(pve.EditorVideo.file(File(path)))).duration.inMilliseconds / 1000;

final _thumbs = <String, Future<List<int>?>>{};

/// A small picture of a clip.
Widget clipThumb(String path, bool video, double size) {
  if (!clipExists(path)) return const Icon(Icons.broken_image_outlined, color: Colors.white54);
  if (!video) return Image.file(File(path), width: size, height: size, fit: BoxFit.cover, cacheWidth: 240);
  return FutureBuilder<List<int>?>(
    future: _thumbs.putIfAbsent(path, () async {
      final list = await pve.ProVideoEditor.instance.getThumbnails(pve.ThumbnailConfigs(video: pve.EditorVideo.file(File(path)), outputSize: const Size(160, 160), timestamps: const [Duration.zero]));
      return list.isEmpty ? null : list.first;
    }),
    builder: (context, shot) => shot.data == null
        ? SizedBox(width: size, height: size, child: const Icon(Icons.movie_outlined, color: Colors.white70))
        : Image.memory(Uint8List.fromList(shot.data!), width: size, height: size, fit: BoxFit.cover),
  );
}

/// The picture of a clip, or the clip itself with tap to play between its trim points.
Widget clipView(String path, bool video, {double start = 0, double end = 0}) {
  if (!clipExists(path)) return const Center(child: Text('This file is not on this phone', style: TextStyle(color: Colors.white70, fontSize: 12)));
  if (!video) return Image.file(File(path), fit: BoxFit.contain);
  return _Player(key: ValueKey(path), path: path, start: start, end: end);
}

class _Player extends StatefulWidget {
  const _Player({super.key, required this.path, required this.start, required this.end});
  final String path;
  final double start, end;
  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  late final VideoPlayerController video = VideoPlayerController.file(File(widget.path));

  @override
  void initState() {
    super.initState();
    video.initialize().then((_) {
      if (mounted) setState(() {});
      video.seekTo(Duration(milliseconds: (widget.start * 1000).round()));
    });
    video.addListener(() {
      if (widget.end > 0 && video.value.isPlaying && video.value.position.inMilliseconds >= widget.end * 1000) video.pause();
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(_Player old) {
    super.didUpdateWidget(old);
    if (old.start != widget.start) video.seekTo(Duration(milliseconds: (widget.start * 1000).round()));
  }

  @override
  void dispose() {
    video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!video.value.isInitialized) return const Center(child: CircularProgressIndicator(color: Colors.white));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (video.value.isPlaying) {
          video.pause();
        } else {
          if (widget.end > 0 && video.value.position.inMilliseconds >= widget.end * 1000 - 50) video.seekTo(Duration(milliseconds: (widget.start * 1000).round()));
          video.play();
        }
      },
      child: Stack(alignment: Alignment.center, children: [
        AspectRatio(aspectRatio: video.value.aspectRatio, child: VideoPlayer(video)),
        if (!video.value.isPlaying) const CircleAvatar(radius: 26, backgroundColor: Colors.black54, child: Icon(Icons.play_arrow, size: 32, color: Colors.white)),
      ]),
    );
  }
}

/// The words on the video, drawn once as a see-through picture the size of the frame.
Future<Uint8List> _words(String text, Color color, String place) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = TextPainter(
    text: TextSpan(text: text, style: TextStyle(color: color, fontSize: 56, fontWeight: FontWeight.w800, shadows: const [Shadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 3))])),
    textAlign: TextAlign.center,
    textDirection: RegExp(r'[\u0590-\u08FF]').hasMatch(text) ? TextDirection.rtl : TextDirection.ltr,
  )..layout(minWidth: _canvas.width - 80, maxWidth: _canvas.width - 80);
  final top = place == 'Top' ? 110.0 : place == 'Middle' ? (_canvas.height - paint.height) / 2 : _canvas.height - paint.height - 150;
  paint.paint(canvas, Offset(40, top));
  final image = await recorder.endRecording().toImage(_canvas.width.toInt(), _canvas.height.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

/// Joins the clips into one MP4 and returns its path. Each clip: path, video, start, end (seconds).
Future<String> exportVideo(List<Map<String, dynamic>> clips, {String text = '', Color textColor = Colors.white, String textPlace = 'Bottom', List<double>? matrix, bool mute = false, void Function(double)? progress}) async {
  final temp = (await getTemporaryDirectory()).path;
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final segments = <pve.VideoSegment>[];
  var at = Duration.zero;
  var n = 0;
  for (final clip in clips) {
    var path = '${clip['path']}';
    var start = Duration(milliseconds: (((clip['start'] as num?) ?? 0) * 1000).round());
    var end = Duration(milliseconds: (((clip['end'] as num?) ?? 3) * 1000).round());
    if (!clipExists(path)) continue;
    if (clip['video'] != true) {
      // A photo first becomes a short silent video of its own.
      final still = '$temp/still_${stamp}_${n++}.mp4';
      await pve.ProVideoEditor.instance.renderStopMotionToFile(
        still,
        pve.StopMotionRenderData(
          frames: [pve.StopMotionFrame(image: pve.EditorLayerImage.file(File(path)), duration: end - start)],
          frameRate: 1,
          fit: pve.StopMotionFit.contain,
          resolution: _canvas,
        ),
      );
      path = still;
      end = end - start;
      start = Duration.zero;
    }
    segments.add(pve.VideoSegment(
      video: pve.EditorVideo.file(File(path)),
      startTime: start,
      endTime: end,
      volume: mute ? 0 : 1,
      timelineStart: at,
      transform: const pve.SegmentTransform(size: _canvas, fit: pve.SegmentFit.contain),
    ));
    at += end - start;
  }
  if (segments.isEmpty) throw Exception('Add a clip first');

  final data = pve.VideoRenderData(
    composition: pve.VideoComposition(canvasSize: _canvas, backgroundColor: Colors.black, layers: [pve.VideoLayer(clips: segments)]),
    imageLayers: [if (text.trim().isNotEmpty) pve.ImageLayer(image: pve.EditorLayerImage.memory(await _words(text.trim(), textColor, textPlace)))],
    colorFilters: [if (matrix != null) pve.ColorFilter(matrix: matrix)],
    enableAudio: !mute,
  );
  final out = '$temp/video_$stamp.mp4';
  final watch = pve.ProVideoEditor.instance.progressStreamById(data.id).listen((p) => progress?.call(p.progress));
  try {
    await pve.ProVideoEditor.instance.renderVideoToFile(out, data);
  } finally {
    await watch.cancel();
  }
  return out;
}

Future<void> saveToGallery(String path) => Gal.putVideo(path);

Future<void> shareVideo(String path) => SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: 'video/mp4')]));
