// QR Code Generator widget (feature: qrgen). Stub: template/stubs/qrgen.dart.
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

const bool qrGenAvailable = true;

Widget buildQrWidget({required String data, required double size, required Color fg, required Color bg}) => QrImageView(
      data: data.isEmpty ? 'https://oryqen.live' : data,
      version: QrVersions.auto,
      size: size,
      backgroundColor: bg,
      eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: fg),
      dataModuleStyle: QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: fg),
    );
