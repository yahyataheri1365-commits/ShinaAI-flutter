// The phone's share sheet (feature: share). Stub: template/stubs/share.dart.
import 'package:share_plus/share_plus.dart';

const bool shareAvailable = true;

Future<void> shareText(String text) async {
  if (text.trim().isEmpty) return;
  await SharePlus.instance.share(ShareParams(text: text));
}
