// Stub used when the app has no video editor. Real code: lib/features/videoedit.dart.
import 'package:flutter/material.dart';

const bool videoEditAvailable = false;

Future<List<String>> pickPhotos() async => const [];

Future<String?> pickClip() async => null;

bool clipExists(String path) => false;

void dropClips(List<String> paths) {}

Future<double> clipSeconds(String path) async => 0;

Widget clipThumb(String path, bool video, double size) => const SizedBox.shrink();

Widget clipView(String path, bool video, {double start = 0, double end = 0}) => const SizedBox.shrink();

Future<String> exportVideo(List<Map<String, dynamic>> clips, {String text = '', Color textColor = Colors.white, String textPlace = 'Bottom', List<double>? matrix, bool mute = false, void Function(double)? progress}) async => '';

Future<void> saveToGallery(String path) async {}

Future<void> shareVideo(String path) async {}
