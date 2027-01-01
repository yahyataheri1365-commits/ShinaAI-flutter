// NFC tag reader & writer (feature: nfc). Stub: template/stubs/nfc.dart.
import 'dart:async';
import 'dart:typed_data';
import 'package:ndef_record/ndef_record.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';

const bool nfcAvailable = true;

NdefRecord _buildNdefRecord(String payload) {
  final clean = payload.trim();
  if (clean.startsWith('http://') || clean.startsWith('https://')) {
    return NdefRecord(
      typeNameFormat: TypeNameFormat.wellKnown,
      type: Uint8List.fromList([0x55]), // 'U' URI record
      identifier: Uint8List(0),
      payload: Uint8List.fromList([0x00, ...clean.codeUnits]),
    );
  }
  return NdefRecord(
    typeNameFormat: TypeNameFormat.wellKnown,
    type: Uint8List.fromList([0x54]), // 'T' Text record
    identifier: Uint8List(0),
    payload: Uint8List.fromList([0x02, 0x65, 0x6E, ...clean.codeUnits]), // UTF-8, "en"
  );
}

Future<String> runNfcSession({required bool write, String payload = ''}) async {
  final avail = await NfcManager.instance.checkAvailability();
  if (avail != NfcAvailability.enabled) return 'NFC is turned off or unavailable on this phone.';
  final completer = Completer<String>();
  await NfcManager.instance.startSession(
    pollingOptions: const {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
    onDiscovered: (NfcTag tag) async {
      try {
        final ndef = NdefAndroid.from(tag);
        if (ndef == null) {
          await NfcManager.instance.stopSession();
          if (!completer.isCompleted) completer.complete('Tag is not NDEF formatted.');
          return;
        }
        if (write) {
          if (!ndef.isWritable) {
            await NfcManager.instance.stopSession();
            if (!completer.isCompleted) completer.complete('NFC tag is read-only.');
            return;
          }
          await ndef.writeNdefMessage(NdefMessage(records: [_buildNdefRecord(payload)]));
          await NfcManager.instance.stopSession();
          if (!completer.isCompleted) completer.complete('Wrote NDEF: $payload');
        } else {
          final msg = ndef.cachedNdefMessage ?? await ndef.getNdefMessage();
          final text = msg?.records.map((r) => String.fromCharCodes(r.payload)).join(' | ') ?? 'Empty NDEF tag';
          await NfcManager.instance.stopSession();
          if (!completer.isCompleted) completer.complete('Read: $text');
        }
      } catch (e) {
        await NfcManager.instance.stopSession();
        if (!completer.isCompleted) completer.complete('NFC error: $e');
      }
    },
  );
  return completer.future.timeout(const Duration(seconds: 20), onTimeout: () {
    NfcManager.instance.stopSession();
    return 'NFC scan timed out.';
  });
}
