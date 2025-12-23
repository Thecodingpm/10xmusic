import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track_model.dart';
import 'youtube_service.dart';
import 'database_service.dart';


class DownloadService extends ChangeNotifier {
  static final DownloadService instance = DownloadService._internal();
  DownloadService._internal();
  
  final Map<String, DownloadProgress> _downloads = {};
  final List<String> _downloadQueue = [];
  bool _isDownloading = false;

  Map<String, DownloadProgress> get downloads => _downloads;
  List<String> get queue => _downloadQueue;

  // Add track to download queue
  Future<void> downloadTrack(Track track) async {
    if (_downloads.containsKey(track.id)) {
      print('Track already downloading or downloaded');
      return;
    }

    _downloads[track.id] = DownloadProgress(
      trackId: track.id,
      trackName: track.title,
      status: DownloadStatus.queued,
      progress: 0.0,
    );
    _downloadQueue.add(track.id);
    notifyListeners();

    _processQueue();
  }

  // Process download queue
  Future<void> _processQueue() async {
    if (_isDownloading || _downloadQueue.isEmpty) return;

    _isDownloading = true;
    final trackId = _downloadQueue.removeAt(0);

    try {
      final track = await DatabaseService.instance.getTrack(trackId);
      if (track == null) {
        _downloads[trackId]?.status = DownloadStatus.failed;
        notifyListeners();
        _isDownloading = false;
        _processQueue();
        return;
      }

      await _downloadTrackFile(track);
    } catch (e) {
      print('Error downloading track: $e');
      _downloads[trackId]?.status = DownloadStatus.failed;
      notifyListeners();
    }

    _isDownloading = false;
    _processQueue();
  }

  // Download track file
  Future<void> _downloadTrackFile(Track track) async {
    final downloadProgress = _downloads[track.id];
    if (downloadProgress == null) return;

    try {
      downloadProgress.status = DownloadStatus.downloading;
      notifyListeners();

      // Get YouTube video ID
      String? videoId = track.youtubeId;
      if (videoId == null) {
        videoId = await YoutubeService.searchTrack(track.title, track.artist);
        if (videoId == null) {
          throw Exception('Could not find track on YouTube');
        }
        // Update track with YouTube ID
        final updatedTrack = track.copyWith(youtubeId: videoId);
        await DatabaseService.instance.updateTrack(updatedTrack);
      }

      // Use a fresh YoutubeExplode instance for each download to avoid state issues
      // and ensure we get a fresh stream with valid signature
      var yt = YoutubeExplode();
      try {
        print('Fetching fresh stream for download: $videoId');
        final manifest = await yt.videos.streamsClient.getManifest(videoId);
        
        // Create downloads directory
        // On macOS/desktop, use Application Support directory instead of Documents
        final directory = await getApplicationSupportDirectory();
        final downloadsDir = Directory('${directory.path}/downloads');
        if (!await downloadsDir.exists()) {
          await downloadsDir.create(recursive: true);
        }

        // Try Muxed (Video+Audio) FIRST as audio-only is timing out
        StreamInfo? streamInfo;
        
        // 1. Try Muxed MP4
        try {
          streamInfo = manifest.muxed.where((s) => s.container.name == 'mp4').withHighestBitrate();
        } catch (_) {}
        
        // 2. Try any Muxed
        if (streamInfo == null) {
          streamInfo = manifest.muxed.withHighestBitrate();
        }

        if (streamInfo != null) {
          try {
            print('🔄 Trying muxed stream first (avoiding audio-only throttling)...');
            await _downloadStream(yt, streamInfo, track, downloadsDir, downloadProgress);
            return; // Success!
          } catch (e) {
            print('⚠️ Muxed download failed: $e. Retrying with audio-only stream...');
          }
        }
        
        // 3. Fallback to Audio-Only
        try {
          streamInfo = manifest.audioOnly.where((s) => s.container.name == 'mp4' || s.container.name == 'm4a').withHighestBitrate();
        } catch (_) {}
        
        if (streamInfo == null) {
          streamInfo = manifest.audioOnly.withHighestBitrate();
        }
        
        if (streamInfo != null) {
          await _downloadStream(yt, streamInfo, track, downloadsDir, downloadProgress);
          return; // Success!
        }
        
        throw Exception('No suitable stream found');

      } catch (e) {
        print('❌ Download error: $e');
        downloadProgress.status = DownloadStatus.failed;
        downloadProgress.error = e.toString();
        notifyListeners();
        rethrow;
      } finally {
        yt.close();
      }
    } catch (e) {
      print('Error in _downloadTrackFile: $e');
      downloadProgress.status = DownloadStatus.failed;
      downloadProgress.error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _downloadStream(
    YoutubeExplode yt, 
    StreamInfo streamInfo, 
    Track track, 
    Directory downloadsDir,
    DownloadProgress downloadProgress
  ) async {
    print('Got stream info, container: ${streamInfo.container.name}');
    
    // Create file path
    final fileExtension = _containerToExtension(streamInfo.container.name);
    final fileName = '${track.id}.$fileExtension';
    final filePath = '${downloadsDir.path}/$fileName';
    final file = File(filePath);
    
    print('Starting download to: $filePath');
    print('Content length: ${streamInfo.size.totalBytes} bytes');
    
    // Use the library's stream client
    final stream = yt.videos.streamsClient.get(streamInfo);
    
    final sink = file.openWrite();
    var downloadedBytes = 0;
    final contentLength = streamInfo.size.totalBytes;
    var lastUpdateBytes = 0;
    
    try {
      print('📥 Stream obtained, starting to download chunks...');
      
      // Add timeout to the stream
      await for (var chunk in stream.timeout(const Duration(seconds: 30), onTimeout: (sink) {
         throw TimeoutException('Stream timed out after 30 seconds of inactivity');
      })) {
        sink.add(chunk);
        downloadedBytes += chunk.length;
        
        // Update progress
        if (contentLength > 0 && (downloadedBytes - lastUpdateBytes >= 100000 || downloadedBytes == contentLength)) {
          downloadProgress.progress = downloadedBytes / contentLength;
          lastUpdateBytes = downloadedBytes;
          notifyListeners();
          print('Download progress: ${(downloadProgress.progress * 100).toStringAsFixed(1)}% ($downloadedBytes / $contentLength bytes)');
        }
      }
      
      await sink.flush();
      await sink.close();
      
      print('✅ Download completed: $filePath');
      print('📊 Downloaded $downloadedBytes bytes');
      
      // Verify file size
      final fileSize = await file.length();
      if (fileSize == 0) {
        throw Exception('Downloaded file is empty (0 bytes)');
      }
      
      // Update track in database
      final relativePath = 'downloads/$fileName';
      final updatedTrack = track.copyWith(
        isDownloaded: true,
        localPath: relativePath,
        downloadedAt: DateTime.now(),
        youtubeId: track.youtubeId, // Keep existing ID
      );
      await DatabaseService.instance.updateTrack(updatedTrack);

      downloadProgress.status = DownloadStatus.completed;
      downloadProgress.progress = 1.0;
      notifyListeners();
      
    } catch (e) {
      await sink.close();
      // Delete incomplete file
      if (await file.exists()) {
        await file.delete();
      }
      rethrow;
    }
  }

  String _containerToExtension(String container) {
    switch (container.toLowerCase()) {
      case 'mp4':
      case 'm4a':
        return 'm4a';
      case 'webm':
        return 'webm';
      default:
        return container;
    }
  }

  // Cancel download
  void cancelDownload(String trackId) {
    _downloadQueue.remove(trackId);
    _downloads.remove(trackId);
    notifyListeners();
  }

  // Clear completed downloads from UI
  void clearCompleted() {
    _downloads.removeWhere(
      (key, value) => value.status == DownloadStatus.completed,
    );
    notifyListeners();
  }

  // Delete downloaded track
  Future<void> deleteDownload(Track track) async {
    if (track.localPath != null) {
      final file = File(track.localPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }

    final updatedTrack = track.copyWith(
      isDownloaded: false,
      localPath: null,
      downloadedAt: null,
    );
    await DatabaseService.instance.updateTrack(updatedTrack);

    _downloads.remove(track.id);
    notifyListeners();
  }
}

class DownloadProgress {
  final String trackId;
  final String trackName;
  DownloadStatus status;
  double progress;
  String? error;

  DownloadProgress({
    required this.trackId,
    required this.trackName,
    required this.status,
    required this.progress,
    this.error,
  });
}

enum DownloadStatus {
  queued,
  downloading,
  completed,
  failed,
}
