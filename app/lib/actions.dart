// Actions that leave the app: website, phone call, SMS, WhatsApp, email, share.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'features/share.dart';

const externalActions = {'url', 'call', 'sms', 'whatsapp', 'email', 'share'};

String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9+]'), '');

/// Runs an external action. Returns false when the phone couldn't open it (shows a message).
Future<bool> runExternalAction(BuildContext context, Map<String, dynamic> a) async {
  final type = a['type'];
  final value = (a['value'] as String?)?.trim() ?? '';
  final message = (a['message'] as String?) ?? '';
  Uri? uri;
  switch (type) {
    case 'url':
      uri = Uri.tryParse((a['url'] as String?) ?? '');
      if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) return false;
      break;
    case 'call':
      uri = Uri(scheme: 'tel', path: _digits(value));
      break;
    case 'sms':
      uri = Uri(scheme: 'sms', path: _digits(value), queryParameters: message.isEmpty ? null : {'body': message});
      break;
    case 'whatsapp':
      uri = Uri.https('wa.me', '/${_digits(value).replaceAll('+', '')}', message.isEmpty ? null : {'text': message});
      break;
    case 'email':
      // mailto wants %20 for spaces, not +, so the query is built by hand.
      final q = message.isEmpty ? '' : '?body=${Uri.encodeComponent(message)}';
      uri = Uri.parse('mailto:${Uri.encodeComponent(value).replaceAll('%40', '@')}$q');
      break;
    case 'share':
      await shareText(message.isNotEmpty ? message : value);
      return true;
    default:
      return false;
  }
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text("Couldn't open that on this phone")));
  }
  return ok;
}
