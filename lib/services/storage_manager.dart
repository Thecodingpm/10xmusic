import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/painting.dart';

/// Service to manage app storage and cleanup old files
class StorageManager {
  static final StorageManager instance = StorageManager._();
  StorageManager._();

  /// Get total storage used by app
  Future<int> getTotalStorageBytes() async {
    try {
      final appDir = await getApplicationSupportDirectory();
      return await _getDirectorySize(Directory(appDir.path));
    } catch (e) {
      print('Error getting storage size: $e');
      return 0;
    }
  }

  /// Get readable storage size
  Future<String> getTotalStorageFormatted() async {
    final bytes = await getTotalStorageBytes();
    return _formatBytes(bytes);
  }

  /// Clean image cache
  Future<void> clearImageCache() async {
    try {
      // Clear Flutter's image cache
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      
      print('✅ Image cache cleared');
    } catch (e) {
      print('Error clearing image cache: $e');
    }
  }

  /// Clean old temporary files
  Future<void> cleanTempFiles() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
        await tempDir.create();
        print('✅ Temp files cleaned');
      }
    } catch (e) {
      print('Error cleaning temp files: $e');
    }
  }

  /// Full cleanup - cache + temp files
  Future<Map<String, dynamic>> performFullCleanup() async {
    final beforeSize = await getTotalStorageBytes();
    
    await clearImageCache();
    await cleanTempFiles();
    
    // Wait a bit for cleanup to complete
    await Future.delayed(const Duration(milliseconds: 500));
    
    final afterSize = await getTotalStorageBytes();
    final freedBytes = beforeSize - afterSize;
    
    return {
      'beforeSize': _formatBytes(beforeSize),
      'afterSize': _formatBytes(afterSize),
      'freed': _formatBytes(freedBytes),
      'freedBytes': freedBytes,
    };
  }

  /// Get directory size recursively
  Future<int> _getDirectorySize(Directory directory) async {
    int size = 0;
    try {
      if (await directory.exists()) {
        await for (var entity in directory.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            try {
              size += await entity.length();
            } catch (e) {
              // Skip files we can't read
            }
          }
        }
      }
    } catch (e) {
      print('Error calculating directory size: $e');
    }
    return size;
  }

  /// Format bytes to human-readable string
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
