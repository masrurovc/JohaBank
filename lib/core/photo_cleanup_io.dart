import 'dart:io';

import 'package:flutter/foundation.dart';

/// Identifikatsiya rasmlari yuborilgach telefon xotirasidan oʻchiriladi.
Future<void> deletePhotos(List<String> paths) async {
  for (final p in paths) {
    try {
      await File(p).delete();
    } on FileSystemException catch (e) {
      debugPrint('Rasm oʻchmadi: $e');
    }
  }
}
