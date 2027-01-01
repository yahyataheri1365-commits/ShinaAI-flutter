// Stub used when the app has no Deep Link handler. Real code: lib/features/deeplink.dart.
import 'dart:async';

const bool deepLinkAvailable = false;

StreamSubscription<Uri>? listenDeepLinks(void Function(Uri uri) onUri) => null;
