// Cloud file vault and cloud file uploader: they talk to the app's own file storage on the server.
// Matches shared/components.js (cloudvault, clouduploader) and web/src/StorageLeaves.jsx.
part of 'leaves.dart';

Widget? _storageLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'cloudvault':
      return _CloudVault(p: p, color: color);
    case 'clouduploader':
      return _CloudUploader(p: p, env: env, color: color);
    default:
      return null;
  }
}

const _mimeByExt = {
  'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'gif': 'image/gif', 'webp': 'image/webp', 'svg': 'image/svg+xml',
  'pdf': 'application/pdf', 'txt': 'text/plain', 'csv': 'text/csv', 'json': 'application/json',
  'doc': 'application/msword', 'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xls': 'application/vnd.ms-excel', 'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'ppt': 'application/vnd.ms-powerpoint', 'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'mp4': 'video/mp4', 'mov': 'video/quicktime', 'mp3': 'audio/mpeg', 'wav': 'audio/wav', 'm4a': 'audio/mp4', 'zip': 'application/zip',
};

String _mimeOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot < 0 ? 'application/octet-stream' : (_mimeByExt[name.substring(dot + 1).toLowerCase()] ?? 'application/octet-stream');
}

String _sizeText(num bytes) {
  if (bytes < 1024) return '${bytes.toInt()} B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(bytes < 10 * 1024 ? 1 : 0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

IconData _fileIcon(String? category) {
  switch (category) {
    case 'images':
      return Icons.image_outlined;
    case 'videos':
      return Icons.movie_outlined;
    case 'audio':
      return Icons.audiotrack_outlined;
    case 'archives':
      return Icons.folder_zip_outlined;
    default:
      return Icons.description_outlined;
  }
}

/* Cloud file vault: the person's files with a quota bar, open / copy link / delete. */
class _CloudVault extends StatefulWidget {
  const _CloudVault({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_CloudVault> createState() => _CloudVaultState();
}

class _CloudVaultState extends State<_CloudVault> {
  List<Map<String, dynamic>> files = const [];
  Map<String, dynamic> config = const {};
  bool loading = false;
  String? error;
  String? busyId;

  bool get _live => AppData.instance.hasServer;

  @override
  void initState() {
    super.initState();
    AppData.instance.storageChanged.addListener(_load);
    AppData.instance.addListener(_onLogin);
    _load();
  }

  @override
  void dispose() {
    AppData.instance.storageChanged.removeListener(_load);
    AppData.instance.removeListener(_onLogin);
    super.dispose();
  }

  bool _wasIn = false;
  void _onLogin() {
    final now = AppData.instance.loggedIn;
    if (now != _wasIn) {
      _wasIn = now;
      _load();
    }
  }

  Future<void> _load() async {
    if (!_live || !mounted) return;
    setState(() { loading = true; error = null; });
    try {
      final res = await AppData.instance.storageList(folder: _s(widget.p, 'folder', '/'), mine: _s(widget.p, 'scope', 'mine') == 'mine');
      if (!mounted) return;
      setState(() {
        files = ((res['files'] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
        config = (res['config'] as Map?)?.cast<String, dynamic>() ?? const {};
        loading = false;
      });
    } on DataError catch (e) {
      if (mounted) setState(() { loading = false; error = e.message; files = const []; });
    }
  }

  void _toast(String msg) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _open(Map<String, dynamic> f, {bool copy = false}) async {
    setState(() => busyId = '${f['id']}');
    try {
      final link = await AppData.instance.storageLink(f);
      if (!mounted) return;
      if (copy) {
        await Clipboard.setData(ClipboardData(text: link));
        _toast(f['visibility'] == 'public' ? 'Link copied' : 'Secure link copied (expires soon)');
      } else {
        final uri = Uri.tryParse(link);
        final ok = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
        if (!ok && mounted) _toast("Couldn't open that file on this phone");
      }
    } on DataError catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => busyId = null);
    }
  }

  Future<void> _delete(Map<String, dynamic> f) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this file?'),
        content: Text('"${f['name']}" and all its versions will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => busyId = '${f['id']}');
    try {
      await AppData.instance.storageDelete('${f['id']}');
    } on DataError catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = widget.color;
    final showQuota = _b(p, 'showQuota', true);
    final allowSigned = _b(p, 'allowSignedUrl', true);
    final mine = _s(p, 'scope', 'mine') == 'mine';

    // Preview (no server yet): show the sample usage the editor shows.
    num usedPct = _d(p, 'usedPercent', 38);
    if (_live && error == null) {
      num bytes = 0;
      for (final f in files) {
        bytes += (f['size'] as num? ?? 0) + ((f['versions'] as List?) ?? const []).fold<num>(0, (s, v) => s + (v is Map ? (v['size'] as num? ?? 0) : 0));
      }
      final quotaMb = (config['userQuotaMb'] as num?) ?? 100;
      usedPct = quotaMb > 0 ? (bytes / (quotaMb * 1024 * 1024) * 100) : 0;
    }
    final pct = usedPct.clamp(0, 100).toDouble();
    final loggedIn = AppData.instance.loggedIn;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.folder_outlined, size: 17, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_s(p, 'title', 'My Cloud Files'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              Text('Folder: ${_s(p, 'folder', '/')} · ${mine ? 'My private files' : 'App cloud bucket'}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ]),
          ),
          if (_live)
            IconButton(visualDensity: VisualDensity.compact, tooltip: 'Refresh', icon: const Icon(Icons.refresh, size: 18), onPressed: loading ? null : _load),
        ]),
        if (showQuota) ...[
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Storage used', style: TextStyle(fontSize: 11, color: Color(0xFF475569))),
            Text('${pct.toStringAsFixed(pct < 10 && pct > 0 ? 1 : 0)}%', style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
          ]),
          const SizedBox(height: 4),
          ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: pct / 100, minHeight: 6, color: pct > 90 ? const Color(0xFFDC2626) : color, backgroundColor: const Color(0xFFE2E8F0))),
        ],
        const SizedBox(height: 10),
        if (!_live)
          _vaultNote('Your files will show here once the app is connected to its backend.')
        else if (!loggedIn && mine)
          _vaultNote('Log in to see your files.')
        else if (loading && files.isEmpty)
          const Padding(padding: EdgeInsets.all(14), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))))
        else if (error != null)
          _vaultNote(error!, isError: true)
        else if (files.isEmpty)
          _vaultNote('No files yet.')
        else
          for (final f in files) _row(f, color, allowSigned),
      ]),
    );
  }

  Widget _vaultNote(String text, {bool isError = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: isError ? const Color(0xFFDC2626) : const Color(0xFF64748B))),
      );

  Widget _row(Map<String, dynamic> f, Color color, bool allowSigned) {
    final id = '${f['id']}';
    final me = AppData.instance;
    final busy = busyId == id;
    final versions = (f['versionCount'] as num?)?.toInt() ?? 1;
    final public = f['visibility'] == 'public';
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(9, 6, 2, 6),
      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFF1F5F9))),
      child: Row(children: [
        Icon(_fileIcon(f['category'] as String?), size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${f['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
            Text('${_sizeText(f['size'] as num? ?? 0)} · v${f['currentVersion'] ?? versions} · ${public ? 'public' : 'private'}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
          ]),
        ),
        if (busy)
          const Padding(padding: EdgeInsets.all(10), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
        else
          PopupMenuButton<String>(
            tooltip: 'File actions',
            icon: const Icon(Icons.more_vert, size: 18),
            onSelected: (v) {
              if (v == 'open') _open(f);
              if (v == 'copy') _open(f, copy: true);
              if (v == 'delete') _delete(f);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'open', child: Text('Open')),
              if (allowSigned || public) PopupMenuItem(value: 'copy', child: Text(public ? 'Copy link' : 'Copy secure link')),
              if (me.loggedIn) const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
      ]),
    );
  }
}

/* Cloud file uploader: pick a file, send it with progress, then run the "after upload" action. */
class _CloudUploader extends StatefulWidget {
  const _CloudUploader({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_CloudUploader> createState() => _CloudUploaderState();
}

class _CloudUploaderState extends State<_CloudUploader> {
  double progress = 0;
  bool busy = false;
  String? fileName;
  String? message;
  bool failed = false;

  Future<void> _pickAndUpload() async {
    final p = widget.p;
    if (!AppData.instance.hasServer) {
      setState(() { failed = true; message = 'Connect this app to a backend to upload files.'; });
      return;
    }
    final picked = await pickSingleUploadFile(kinds: 'any');
    if (picked == null || !mounted) return;
    final (name, size, data) = picked;
    final maxMb = _d(p, 'maxMb', 15);
    if (data == null || data.isEmpty) {
      setState(() { failed = true; fileName = name; message = "Couldn't read that file."; });
      return;
    }
    if (size > maxMb * 1024 * 1024) {
      setState(() { failed = true; fileName = name; message = 'That file is bigger than ${maxMb.toStringAsFixed(maxMb % 1 == 0 ? 0 : 1)} MB.'; });
      return;
    }
    setState(() { busy = true; failed = false; message = null; fileName = '$name (${_sizeText(size)})'; progress = 0; });
    try {
      await AppData.instance.storageUpload(
        data,
        name: name,
        mime: _mimeOf(name),
        visibility: _s(p, 'visibility', 'private'),
        folder: _s(p, 'folder', '/uploads'),
        onProgress: (v) { if (mounted) setState(() => progress = v); },
      );
      if (!mounted) return;
      setState(() { busy = false; progress = 1; message = 'Uploaded'; });
      _fireAction(widget.env, p['onUploaded']);
    } on DataError catch (e) {
      if (mounted) setState(() { busy = false; failed = true; message = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = widget.color;
    final pct = (progress * 100).round();
    final public = _s(p, 'visibility', 'private') == 'public';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.03), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(Icons.cloud_upload_outlined, size: 20, color: color),
          ),
        ),
        const SizedBox(height: 6),
        Text(_s(p, 'title', 'Upload to Cloud Storage'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 2),
        Text('Max ${_d(p, 'maxMb', 15).toStringAsFixed(_d(p, 'maxMb', 15) % 1 == 0 ? 0 : 1)} MB · ${public ? 'Public link' : 'Private (signed link)'}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        if (fileName != null) ...[
          const SizedBox(height: 8),
          Text(fileName!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
        if (busy || (progress > 0 && !failed)) ...[
          const SizedBox(height: 6),
          LinearProgressIndicator(value: progress, color: pct == 100 ? const Color(0xFF16A34A) : color),
        ],
        if (message != null) ...[
          const SizedBox(height: 6),
          Text(message!, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: failed ? const Color(0xFFDC2626) : const Color(0xFF16A34A))),
        ],
        const SizedBox(height: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: (filesAvailable && !busy) ? _pickAndUpload : null,
          icon: const Icon(Icons.upload_file, size: 17),
          label: Text(busy ? 'Uploading ($pct%)…' : _s(p, 'buttonText', 'Select & Upload File')),
        ),
      ]),
    );
  }
}
