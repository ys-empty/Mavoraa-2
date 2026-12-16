import 'dart:io';

import 'package:flutter/widgets.dart';

/// Menangani gambar yang berasal dari Storage (URL) maupun foto lokal baru.
ImageProvider mavoraImageProvider(String path) {
  final value = path.trim();
  if (value.startsWith('https://') || value.startsWith('http://')) {
    return NetworkImage(value);
  }
  return FileImage(File(value));
}
