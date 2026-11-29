import 'dart:io';
import 'package:flutter/widgets.dart';

ImageProvider? getFileImageProvider(String path) {
  try {
    final file = File(path);
    if (file.existsSync()) {
      return FileImage(file);
    }
  } catch (_) {}
  return null;
}
