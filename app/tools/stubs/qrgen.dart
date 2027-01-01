// Stub used when the app has no QR generator. Real code: lib/features/qrgen.dart.
import 'package:flutter/material.dart';

const bool qrGenAvailable = false;

Widget buildQrWidget({required String data, required double size, required Color fg, required Color bg}) => Container(
      width: size, height: size, color: bg, alignment: Alignment.center, child: Icon(Icons.qr_code_2, size: size * 0.65, color: fg),
    );
