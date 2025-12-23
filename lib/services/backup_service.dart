import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/track_model.dart';
import 'database_service.dart';

class BackupService extends ChangeNotifier {
  bool _isBackingUp = false;
  int _totalTracks = 0;
  int _backedUpTracks = 0;
  String? _error;

  bool get isBackingUp => _isBackingUp;
  int get totalTracks => _totalTracks;
  int get backedUpTracks => _backedUpTracks;
  double get progress => _totalTracks > 0 ? _backedUpTracks / _totalTracks : 0;
  String? get error => _error;

  /// Backup all downloaded songs to the Documents folder (accessible via Files app)
  Future<String?> backupToFiles() async {
    if (_isBackingUp) return null;

    _isBackingUp = true;
    _error = null;
    _backedUpTracks = 0;
    notifyListeners();

    try {
      // Get downloaded tracks from database
      final tracks = await DatabaseService.instance.getDownloadedTracks();
      _totalTracks = tracks.length;
      notifyListeners();

      if (tracks.isEmpty) {
        _isBackingUp = false;
        notifyListeners();
        return 'No downloaded songs to backup';
      }

      // Create backup folder in Documents (accessible via Files app)
      final documentsDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${documentsDir.path}/10xMusic Backup');
      
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      // Get source directory (Application Support where downloads are stored)
      final appSupportDir = await getApplicationSupportDirectory();
      final downloadsDir = Directory('${appSupportDir.path}/downloads');

      int successCount = 0;
      int failCount = 0;

      for (final track in tracks) {
        try {
          if (track.localPath != null) {
            // Construct source file path
            final sourceFile = File('${appSupportDir.path}/${track.localPath}');
            
            if (await sourceFile.exists()) {
              // Create safe filename
              final safeTitle = _sanitizeFilename(track.title);
              final safeArtist = _sanitizeFilename(track.artist);
              final extension = track.localPath!.split('.').last;
              final destFileName = '$safeArtist - $safeTitle.$extension';
              
              // Copy to backup folder
              final destFile = File('${backupDir.path}/$destFileName');
              await sourceFile.copy(destFile.path);
              
              successCount++;
              _backedUpTracks = successCount;
              notifyListeners();
            } else {
              failCount++;
              print('Source file not found: ${sourceFile.path}');
            }
          }
        } catch (e) {
          failCount++;
          print('Error backing up ${track.title}: $e');
        }
      }

      _isBackingUp = false;
      notifyListeners();

      if (successCount > 0) {
        return 'Backed up $successCount songs to Files app → On My iPhone → 10xMusic → 10xMusic Backup';
      } else {
        return 'No songs could be backed up';
      }
    } catch (e) {
      _error = e.toString();
      _isBackingUp = false;
      notifyListeners();
      return 'Backup failed: $e';
    }
  }

  /// Get the backup folder path
  Future<String> getBackupPath() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    return '${documentsDir.path}/10xMusic Backup';
  }

  /// Check how many songs are backed up
  Future<int> getBackedUpCount() async {
    try {
      final documentsDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${documentsDir.path}/10xMusic Backup');
      
      if (await backupDir.exists()) {
        final files = await backupDir.list().toList();
        return files.where((f) => f is File).length;
      }
    } catch (e) {
      print('Error checking backup: $e');
    }
    return 0;
  }

  /// Sanitize filename to remove invalid characters
  String _sanitizeFilename(String name) {
    return name
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .substring(0, name.length > 50 ? 50 : name.length);
  }
}
