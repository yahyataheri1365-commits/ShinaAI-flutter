// Incoming Deep Link listener (feature: deeplink). Stub: template/stubs/deeplink.dart.
import 'dart:async';
import 'package:app_links/app_links.dart';

const bool deepLinkAvailable = true;

StreamSubscription<Uri>? listenDeepLinks(void Function(Uri uri) onUri) {
  final appLinks = AppLinks();
  appLinks.getInitialLink().then((uri) {
    if (uri != null) onUri(uri);
  }).catchError((_) {});
  return appLinks.uriLinkStream.listen(onUri, onError: (_) {});
}
