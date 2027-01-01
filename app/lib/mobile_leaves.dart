// Native Mobile & Hardware widgets matching shared/components.js and web/src/MobileLeaves.jsx.
part of 'leaves.dart';

Widget? _mobileLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'cameracapture':
      return _CameraCapture(p: p, env: env, color: color);
    case 'videorecorder':
      return _VideoRecorder(p: p, env: env, color: color);
    case 'audiorecorder':
      return _AudioRecorderWidget(p: p, env: env, color: color);
    case 'docscanner':
      return _DocScannerWidget(p: p, env: env, color: color);
    case 'biometric':
      return _BiometricWidget(p: p, env: env, color: color);
    case 'nativeshare':
      return _NativeShareWidget(p: p, color: color);
    case 'uploadprogress':
      return _UploadProgressWidget(p: p, env: env, color: color);
    case 'bluetooth':
      return _BluetoothWidget(p: p, color: color);
    case 'nfc':
      return _NfcWidget(p: p, env: env, color: color);
    case 'deviceinfo':
      return _DeviceInfoWidget(p: p, color: color);
    case 'pushinbox':
      return _PushInboxWidget(p: p, color: color);
    case 'permrequest':
      return _PermRequestWidget(p: p, color: color);
    case 'contactpicker':
      return _ContactPickerWidget(p: p, env: env, color: color);
    case 'qrgenerator':
      return _QrGeneratorWidget(p: p, color: color);
    case 'barcodescanner':
      return _BarcodeScannerWidget(p: p, env: env, color: color);
    case 'mapsnav':
      return _MapsNavWidget(p: p, color: color);
    case 'deeplink':
      return _DeepLinkWidget(p: p, env: env, color: color);
    default:
      return null;
  }
}

/* 1. Camera Capture */
class _CameraCapture extends StatefulWidget {
  const _CameraCapture({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_CameraCapture> createState() => _CameraCaptureState();
}

class _CameraCaptureState extends State<_CameraCapture> {
  Uint8List? bytes;
  String? error;

  Future<void> _capture(bool gallery) async {
    setState(() => error = null);
    try {
      final res = gallery
          ? await pickPhoto('gallery')
          : await pickCameraPhoto(side: _s(widget.p, 'cameraSide', 'rear'), quality: _d(widget.p, 'quality', 85).round());
      if (res == null || !mounted) return;
      setState(() => bytes = res);
      final name = fieldName(widget.p);
      if (name.isNotEmpty) AppData.instance.put(name, 'captured_${res.length}b.jpg');
      _fireAction(widget.env, widget.p['onCapture']);
    } catch (_) {
      if (mounted) setState(() => error = 'Allow camera access in Android settings.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final h = _d(p, 'height', 190);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: h,
            color: const Color(0xFF0F172A),
            alignment: Alignment.center,
            child: bytes != null
                ? Image.memory(bytes!, height: h, width: double.infinity, fit: BoxFit.cover)
                : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.photo_camera_outlined, color: Color(0xFF94A3B8), size: 34),
                    const SizedBox(height: 6),
                    Text('${_s(p, 'cameraSide', 'rear').toUpperCase()} Camera Ready', style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12)),
                  ]),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: widget.color),
              onPressed: photoAvailable ? () => _capture(false) : null,
              icon: const Icon(Icons.camera_alt_outlined, size: 17),
              label: Text(_s(p, 'label', 'Capture Photo')),
            ),
          ),
          if (_b(p, 'allowGallery', true)) ...[
            const SizedBox(width: 8),
            OutlinedButton(onPressed: photoAvailable ? () => _capture(true) : null, child: const Text('Gallery')),
          ],
        ]),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12))),
      ]),
    );
  }
}

/* 2. Video Recorder */
class _VideoRecorder extends StatefulWidget {
  const _VideoRecorder({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_VideoRecorder> createState() => _VideoRecorderState();
}

class _VideoRecorderState extends State<_VideoRecorder> {
  String? recorded;
  String? error;

  Future<void> _record() async {
    setState(() => error = null);
    try {
      final res = await recordCameraVideo(side: _s(widget.p, 'cameraSide', 'rear'), maxSeconds: _d(widget.p, 'maxSeconds', 60).round());
      if (res == null || !mounted) return;
      setState(() => recorded = '${res.$1} (${(res.$2 / 1024).round()} KB)');
      _fireAction(widget.env, widget.p['onRecord']);
    } catch (_) {
      if (mounted) setState(() => error = 'Allow camera & microphone access in settings.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(
          aspectRatio: _aspect(_s(p, 'aspect', '16:9')),
          child: Container(
            decoration: BoxDecoration(color: const Color(0xFF09090B), borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.videocam_outlined, size: 32, color: recorded != null ? const Color(0xFF34D399) : const Color(0xFF94A3B8)),
              const SizedBox(height: 6),
              Text(recorded ?? 'Max ${_d(p, 'maxSeconds', 60).round()}s · ${_s(p, 'cameraSide', 'rear')} camera',
                  textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 12.5)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: widget.color),
          onPressed: photoAvailable ? _record : null,
          icon: const Icon(Icons.fiber_manual_record, size: 15),
          label: Text(_s(p, 'label', 'Record Video')),
        ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12))),
      ]),
    );
  }
}

/* 3. Audio Recorder */
class _AudioRecorderWidget extends StatefulWidget {
  const _AudioRecorderWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_AudioRecorderWidget> createState() => _AudioRecorderWidgetState();
}

class _AudioRecorderWidgetState extends State<_AudioRecorderWidget> {
  final rec = AppAudioRecorder();
  bool recording = false;
  int seconds = 0;
  String? savedPath;
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    rec.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (recording) {
      timer?.cancel();
      final p = await rec.stop();
      if (!mounted) return;
      setState(() { recording = false; savedPath = p; });
      _fireAction(widget.env, widget.p['onSave']);
    } else {
      final ok = await rec.start(highQuality: _s(widget.p, 'quality', 'high') == 'high');
      if (!ok || !mounted) return;
      setState(() { recording = true; seconds = 0; savedPath = null; });
      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => seconds += 1);
        if (seconds >= _d(widget.p, 'maxSeconds', 120).round()) _toggle();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final mm = '${seconds ~/ 60}'.padLeft(2, '0');
    final ss = '${seconds % 60}'.padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(_s(p, 'title', 'Voice Note Recorder'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
          const SizedBox(width: 8),
          Text(recording ? 'LIVE MIC' : (_s(p, 'quality', 'high') == 'high' ? 'AAC 128k' : 'AAC 64k'),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: recording ? Colors.red : const Color(0xFF64748B))),
        ]),
        const SizedBox(height: 10),
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 8, children: [
          Text('$mm:$ss / ${_d(p, 'maxSeconds', 120).round()}s', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: recording ? const Color(0xFFDC2626) : widget.color),
            onPressed: audioRecordAvailable ? _toggle : null,
            icon: Icon(recording ? Icons.stop : Icons.mic, size: 17),
            label: Text(recording ? 'Stop & Save' : 'Start Recording'),
          ),
        ]),
        if (savedPath != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text('Saved: $savedPath', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFF047857)))),
      ]),
    );
  }
}

/* 4. Document Scanner */
class _DocScannerWidget extends StatefulWidget {
  const _DocScannerWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_DocScannerWidget> createState() => _DocScannerWidgetState();
}

class _DocScannerWidgetState extends State<_DocScannerWidget> {
  String status = '';

  Future<void> _scan() async {
    try {
      final (imgs, pdfUri) = await scanDocuments(pageLimit: _d(widget.p, 'pageLimit', 5).round(), mode: _s(widget.p, 'mode', 'full'));
      if (!mounted) return;
      setState(() => status = pdfUri != null ? 'Scanned ${imgs.length} page(s) → PDF ready' : 'Scanned ${imgs.length} page(s)');
      _fireAction(widget.env, widget.p['onScan']);
    } catch (e) {
      if (mounted) setState(() => status = 'Scanner cancelled or unavailable');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: widget.color.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.document_scanner_outlined, color: widget.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_s(p, 'title', 'Scan Document'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
              Text(_s(p, 'subtitle'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ]),
          ),
        ]),
        if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(status, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: widget.color))),
        const SizedBox(height: 10),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: widget.color),
          onPressed: docScanAvailable ? _scan : null,
          child: Text(_s(p, 'button', 'Start Scan')),
        ),
      ]),
    );
  }
}

/* 5. Biometric Auth */
class _BiometricWidget extends StatefulWidget {
  const _BiometricWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_BiometricWidget> createState() => _BiometricWidgetState();
}

class _BiometricWidgetState extends State<_BiometricWidget> {
  bool unlocked = false;
  String msg = '';

  Future<void> _auth() async {
    final (ok, text) = await authenticateBiometric(reason: _s(widget.p, 'reason', 'Authenticate'), biometricOnly: _b(widget.p, 'biometricOnly', false));
    if (!mounted) return;
    setState(() { unlocked = ok; msg = text; });
    if (ok) _fireAction(widget.env, widget.p['onSuccess']);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _appCardDec(),
      child: Column(children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: unlocked ? const Color(0xFFDCFCE7) : widget.color.withValues(alpha: .1),
          child: Icon(Icons.fingerprint, size: 30, color: unlocked ? const Color(0xFF16A34A) : widget.color),
        ),
        const SizedBox(height: 10),
        Text(_s(p, 'title', 'Biometric Lock'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(msg.isNotEmpty ? msg : _s(p, 'subtitle'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: unlocked ? const Color(0xFF16A34A) : widget.color),
            onPressed: biometricAvailable ? _auth : null,
            child: Text(unlocked ? '✓ Authenticated' : _s(p, 'buttonText', 'Unlock with Biometrics')),
          ),
        ),
      ]),
    );
  }
}

/* 6. Native Share */
class _NativeShareWidget extends StatelessWidget {
  const _NativeShareWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;

  Future<void> _share() async {
    final t = AppData.instance.fill(_s(p, 'shareText'));
    final u = AppData.instance.fill(_s(p, 'shareUrl'));
    await shareText([t, u].where((x) => x.trim().isNotEmpty).join('\n'));
  }

  @override
  Widget build(BuildContext context) {
    if (_s(p, 'variant', 'card') == 'button') {
      return SizedBox(
        height: 46,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: shareAvailable ? _share : null,
          icon: const Icon(Icons.share_outlined, size: 17),
          label: Text(_s(p, 'buttonText', 'Share Now')),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_s(p, 'title', 'Share with Friends'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(AppData.instance.fill(_s(p, 'shareText')), style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
        const SizedBox(height: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: shareAvailable ? _share : null,
          icon: const Icon(Icons.share_outlined, size: 17),
          label: Text(_s(p, 'buttonText', 'Share Now')),
        ),
      ]),
    );
  }
}

/* 7. File Upload Progress */
class _UploadProgressWidget extends StatefulWidget {
  const _UploadProgressWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_UploadProgressWidget> createState() => _UploadProgressWidgetState();
}

class _UploadProgressWidgetState extends State<_UploadProgressWidget> {
  double progress = 0;
  String fileName = '';
  bool busy = false;

  Future<void> _pickAndUpload() async {
    final picked = await pickSingleUploadFile(kinds: _s(widget.p, 'kinds', 'any'));
    if (picked == null || !mounted) return;
    final (name, size, data) = picked;
    setState(() { fileName = '$name (${(size / 1024).ceil()} KB)'; progress = 0.05; busy = true; });

    final target = _s(widget.p, 'uploadUrl');
    if (target.startsWith('http') && data != null) {
      try {
        final client = HttpClient();
        final req = await client.postUrl(Uri.parse(target));
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/octet-stream');
        const chunk = 8192;
        var sent = 0;
        while (sent < data.length) {
          final end = (sent + chunk).clamp(0, data.length);
          req.add(data.sublist(sent, end));
          sent = end;
          if (mounted) setState(() => progress = sent / (data.isEmpty ? 1 : data.length));
        }
        await req.close();
        client.close();
      } catch (_) {}
    } else {
      for (var step = 1; step <= 5; step++) {
        await Future<void>.delayed(const Duration(milliseconds: 160));
        if (mounted) setState(() => progress = step / 5);
      }
    }
    if (!mounted) return;
    setState(() { busy = false; progress = 1.0; });
    _fireAction(widget.env, widget.p['onComplete']);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final pct = (progress * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_s(p, 'title', 'Upload Attachment'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        if (fileName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
            if (_b(p, 'showSpeed', true)) Text('$pct%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: pct == 100 ? const Color(0xFF16A34A) : widget.color)),
          ]),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: progress, color: pct == 100 ? const Color(0xFF16A34A) : widget.color),
        ],
        const SizedBox(height: 10),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: widget.color),
          onPressed: (filesAvailable && !busy) ? _pickAndUpload : null,
          child: Text(busy ? 'Uploading ($pct%)…' : (pct == 100 ? '✓ Uploaded' : _s(p, 'buttonText', 'Choose & Upload'))),
        ),
      ]),
    );
  }
}

/* 8. Bluetooth */
class _BluetoothWidget extends StatefulWidget {
  const _BluetoothWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_BluetoothWidget> createState() => _BluetoothWidgetState();
}

class _BluetoothWidgetState extends State<_BluetoothWidget> {
  List<BleDeviceInfo> devices = const [];
  final Set<String> connected = {};
  bool scanning = false;
  String? error;

  Future<void> _scan() async {
    setState(() { scanning = true; error = null; });
    try {
      final res = await scanBleDevices(seconds: _d(widget.p, 'scanSeconds', 8).round(), serviceUuid: _s(widget.p, 'serviceUuid'));
      if (mounted) setState(() => devices = res);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_s(p, 'title', 'Bluetooth Devices'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          TextButton(onPressed: (bluetoothAvailable && !scanning) ? _scan : null, child: Text(scanning ? 'Scanning…' : _s(p, 'scanButton', 'Scan BLE'))),
        ]),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
        for (final d in devices)
          ListTile(
            dense: true,
            leading: Icon(Icons.bluetooth, color: widget.color),
            title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: _b(p, 'showRssi', true) ? Text('${d.rssi} dBm') : null,
            trailing: TextButton(
              onPressed: () async {
                if (connected.contains(d.id)) {
                  await disconnectBleDevice(d);
                  if (mounted) setState(() => connected.remove(d.id));
                } else {
                  await connectBleDevice(d);
                  if (mounted) setState(() => connected.add(d.id));
                }
              },
              child: Text(connected.contains(d.id) ? 'Connected' : 'Connect'),
            ),
          ),
      ]),
    );
  }
}

/* 9. NFC */
class _NfcWidget extends StatefulWidget {
  const _NfcWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_NfcWidget> createState() => _NfcWidgetState();
}

class _NfcWidgetState extends State<_NfcWidget> {
  String result = '';
  bool busy = false;

  Future<void> _run() async {
    setState(() => busy = true);
    final res = await runNfcSession(write: _s(widget.p, 'mode', 'read') == 'write', payload: _s(widget.p, 'writePayload'));
    if (!mounted) return;
    setState(() { busy = false; result = res; });
    _fireAction(widget.env, widget.p['onDetect']);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _appCardDec(),
      child: Column(children: [
        CircleAvatar(radius: 26, backgroundColor: widget.color.withValues(alpha: .1), child: Icon(Icons.nfc, size: 28, color: widget.color)),
        const SizedBox(height: 8),
        Text(_s(p, 'title', 'NFC Tag'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
        if (result.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(result, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: widget.color))),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.color),
            onPressed: (nfcAvailable && !busy) ? _run : null,
            child: Text(busy ? 'Hold phone near tag…' : _s(p, 'buttonText', 'Tap Phone to NFC Tag')),
          ),
        ),
      ]),
    );
  }
}

/* 10. Device Information */
class _DeviceInfoWidget extends StatefulWidget {
  const _DeviceInfoWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_DeviceInfoWidget> createState() => _DeviceInfoWidgetState();
}

class _DeviceInfoWidgetState extends State<_DeviceInfoWidget> {
  AppDeviceDetails? info;

  @override
  void initState() {
    super.initState();
    loadDeviceDetails().then((v) { if (mounted) setState(() => info = v); });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final mq = MediaQuery.of(context);
    final rows = <(String, String)>[
      if (_b(p, 'showModel', true)) ('Device', info == null ? 'Loading…' : '${info!.brand} ${info!.model}'),
      if (_b(p, 'showOs', true)) ('OS / SDK', info?.osVersion ?? 'Android'),
      if (_b(p, 'showAppVersion', true)) ('App Version', info == null ? '1.0.0' : 'v${info!.appVersion} (${info!.buildNumber})'),
      if (_b(p, 'showScreen', true)) ('Screen', '${mq.size.width.round()}×${mq.size.height.round()} (${mq.devicePixelRatio.toStringAsFixed(1)}x)'),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_s(p, 'title', 'Device & App Diagnostics'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        for (final r in rows) ...[
          const Divider(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(r.$1, style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
            Text(r.$2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ]),
        ],
      ]),
    );
  }
}

/* 11. Push Notification Inbox */
class _PushInboxWidget extends StatefulWidget {
  const _PushInboxWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_PushInboxWidget> createState() => _PushInboxWidgetState();
}

class _PushInboxWidgetState extends State<_PushInboxWidget> {
  late List<Map<String, dynamic>> items = _objs(widget.p, 'items').map((e) => Map<String, dynamic>.from(e)).toList();

  Future<void> _sendTest() async {
    final t = _s(widget.p, 'testTitle', 'New Update');
    final b = _s(widget.p, 'testBody', 'Live notification triggered');
    await sendInstantNotification(t, b);
    if (!mounted) return;
    setState(() => items.insert(0, {'title': t, 'body': b, 'time': 'Just now', 'unread': true}));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final unread = items.where((x) => x['unread'] == true).length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text('${_s(p, 'title', 'Notification Inbox')} ($unread)', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
          if (unread > 0)
            TextButton(onPressed: () => setState(() { for (final i in items) i['unread'] = false; }), child: const Text('Mark read')),
        ]),
        if (_b(p, 'allowTestPush', true))
          OutlinedButton.icon(onPressed: _sendTest, icon: Icon(Icons.notifications_active_outlined, size: 17, color: widget.color), label: const Text('Send Test Notification')),
        for (final it in items) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: it['unread'] == true ? widget.color.withValues(alpha: .06) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text(_s(it, 'title'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                const SizedBox(width: 8),
                Text(_s(it, 'time'), style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ]),
              const SizedBox(height: 2),
              Text(_s(it, 'body'), style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
            ]),
          ),
        ],
      ]),
    );
  }
}

/* 12. Permission Request */
class _PermRequestWidget extends StatefulWidget {
  const _PermRequestWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_PermRequestWidget> createState() => _PermRequestWidgetState();
}

class _PermRequestWidgetState extends State<_PermRequestWidget> {
  final Map<String, bool> status = {};

  @override
  void initState() {
    super.initState();
    for (final pm in _objs(widget.p, 'permissions')) {
      final k = _s(pm, 'kind', 'camera');
      checkAppPermission(k).then((ok) { if (mounted) setState(() => status[k] = ok); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final perms = _objs(p, 'permissions');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_s(p, 'title', 'App Permissions'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
        if (_s(p, 'subtitle').isNotEmpty) Text(_s(p, 'subtitle'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        const SizedBox(height: 8),
        for (final pm in perms) ...[
          Builder(builder: (_) {
            final k = _s(pm, 'kind', 'camera');
            final ok = status[k] == true;
            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE2E8F0))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_s(pm, 'label'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(_s(pm, 'reason'), style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                  ]),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: ok ? const Color(0xFF16A34A) : widget.color, padding: const EdgeInsets.symmetric(horizontal: 12)),
                  onPressed: permissionsAvailable ? () async {
                    final r = await requestAppPermission(k);
                    if (mounted) setState(() => status[k] = r == 'granted');
                  } : null,
                  child: Text(ok ? '✓ Allowed' : 'Allow'),
                ),
              ]),
            );
          }),
        ],
      ]),
    );
  }
}

/* 13. Contact Picker */
class _ContactPickerWidget extends StatefulWidget {
  const _ContactPickerWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_ContactPickerWidget> createState() => _ContactPickerWidgetState();
}

class _ContactPickerWidgetState extends State<_ContactPickerWidget> {
  PickedContact? picked;
  String? error;

  Future<void> _pick() async {
    setState(() => error = null);
    try {
      final c = await pickDeviceContact();
      if (c == null || !mounted) return;
      setState(() => picked = c);
      final name = fieldName(widget.p);
      if (name.isNotEmpty) AppData.instance.put(name, '${c.name} ${c.phone}'.trim());
      _fireAction(widget.env, widget.p['onPick']);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_s(p, 'label', 'Select Contact'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        if (picked != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: widget.color, child: Text(picked!.name.isNotEmpty ? picked!.name[0] : 'C', style: const TextStyle(color: Colors.white))),
            title: Text(picked!.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(_b(p, 'showEmail', true) && picked!.email.isNotEmpty ? '${picked!.phone} · ${picked!.email}' : picked!.phone),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: widget.color),
          onPressed: contactsAvailable ? _pick : null,
          icon: const Icon(Icons.contacts_outlined, size: 17),
          label: Text(_s(p, 'buttonText', 'Pick from Contacts')),
        ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12))),
      ]),
    );
  }
}

/* 14. QR Generator */
class _QrGeneratorWidget extends StatelessWidget {
  const _QrGeneratorWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final payload = AppData.instance.fill(_s(p, 'data', 'https://oryqen.live'));
    final caption = _s(p, 'caption');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _appCardDec(),
      child: Column(children: [
        Text(_s(p, 'title', 'Scan QR Code'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        buildQrWidget(
          data: payload,
          size: _d(p, 'size', 168),
          fg: _c(p, 'fgColor') ?? const Color(0xFF0F172A),
          bg: _c(p, 'bgColor') ?? Colors.white,
        ),
        if (caption.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(caption, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
        if (_b(p, 'allowShare', true) && shareAvailable)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton(onPressed: () => shareText(payload), child: const Text('Share QR Payload')),
          ),
      ]),
    );
  }
}

/* 15. Barcode Scanner */
class _BarcodeScannerWidget extends StatefulWidget {
  const _BarcodeScannerWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_BarcodeScannerWidget> createState() => _BarcodeScannerWidgetState();
}

class _BarcodeScannerWidgetState extends State<_BarcodeScannerWidget> {
  String lastCode = '';

  Future<void> _scan() async {
    final code = await scanCode(context, formatMode: _s(widget.p, 'format', 'all'));
    if (code == null || !mounted) return;
    setState(() => lastCode = code);
    final name = fieldName(widget.p);
    if (name.isNotEmpty) AppData.instance.put(name, code);
    _fireAction(widget.env, widget.p['onScan']);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_s(p, 'title', 'Barcode Scanner'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Container(
          height: 84,
          decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(12)),
          alignment: Alignment.center,
          child: Text(lastCode.isEmpty ? 'Format: ${_s(p, 'format', 'all').toUpperCase()}' : 'Scanned: $lastCode',
              style: TextStyle(color: lastCode.isEmpty ? const Color(0xFF94A3B8) : const Color(0xFF34D399), fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: widget.color),
          onPressed: scannerAvailable ? _scan : null,
          icon: const Icon(Icons.qr_code_scanner, size: 17),
          label: Text(_s(p, 'buttonText', 'Scan Barcode')),
        ),
      ]),
    );
  }
}

/* 16. Maps Navigation */
class _MapsNavWidget extends StatelessWidget {
  const _MapsNavWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final lat = _d(p, 'lat', 19.076);
    final lng = _d(p, 'lng', 72.8777);
    final mode = _s(p, 'travelMode', 'driving');
    return Container(
      decoration: _appCardDec(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (mapAvailable)
          SizedBox(height: _d(p, 'height', 190), child: AppMap(lat: lat, lng: lng, zoom: 14, label: _s(p, 'destinationName', 'Destination'), color: color)),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_s(p, 'destinationName', 'Destination'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                Text('${_s(p, 'title', 'Directions')} · $mode', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
              ]),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: color),
              onPressed: () => launchUrl(
                Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=$mode'),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(_s(p, 'buttonText', 'Directions')),
            ),
          ]),
        ),
      ]),
    );
  }
}

/* 17. Deep Link Handler */
class _DeepLinkWidget extends StatefulWidget {
  const _DeepLinkWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_DeepLinkWidget> createState() => _DeepLinkWidgetState();
}

class _DeepLinkWidgetState extends State<_DeepLinkWidget> {
  StreamSubscription<Uri>? sub;
  String lastUri = '';

  @override
  void initState() {
    super.initState();
    if (deepLinkAvailable) {
      sub = listenDeepLinks((uri) {
        if (!mounted) return;
        setState(() => lastUri = '$uri');
        for (final r in _objs(widget.p, 'routes')) {
          if (uri.path == _s(r, 'path') && r['screen'] is String) {
            widget.env.onNavigate(r['screen'] as String);
            return;
          }
        }
      });
    }
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final scheme = _s(p, 'scheme', 'oryqen');
    final host = _s(p, 'host', 'open');
    final routes = _objs(p, 'routes');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_s(p, 'title', 'Deep Link Router'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Text('$scheme://$host', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: widget.color)),
        ]),
        if (lastUri.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Last link: $lastUri', style: const TextStyle(fontSize: 11.5, color: Color(0xFF047857)))),
        const SizedBox(height: 8),
        for (final r in routes)
          ListTile(
            dense: true,
            title: Text(_s(r, 'label', _s(r, 'path')), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('$scheme://$host${_s(r, 'path')}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: r['screen'] is String ? () => widget.env.onNavigate(r['screen'] as String) : null,
          ),
      ]),
    );
  }
}
