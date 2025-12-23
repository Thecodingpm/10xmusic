import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YoutubeService {
  static final YoutubeExplode _yt = YoutubeExplode();

  // Search YouTube for a track
  static Future<String?> searchTrack(
      String trackName, String artistName) async {
    try {
      final query = '$trackName $artistName';
      final searchResults = await _yt.search.search(query);

      if (searchResults.isEmpty) return null;

      // Return the first video ID
      return searchResults.first.id.value;
    } catch (e) {
      print('Error searching YouTube: $e');
      return null;
    }
  }

  // Get audio stream URL for a YouTube video
  static Future<String?> getAudioUrl(String videoId) async {
    try {
      print('Getting manifest for video: $videoId');
      final streamData = await getPlayableStreamData(videoId);
      if (streamData != null) {
        print(
            'Using ${streamData.isAudioOnly ? 'audio' : 'muxed'} stream: ${streamData.url}');
        return streamData.url;
      }
      print('No suitable streams found for $videoId');
      return null;
    } catch (e) {
      print('Error getting audio URL: $e');
      return null;
    }
  }

  // Get audio stream for downloading (returns the stream metadata)
  static Future<YoutubeStreamData?> getAudioStream(String videoId) async {
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(videoId);
      final audioStream = _selectPreferredAudioOnlyStream(manifest);
      if (audioStream == null) {
        print('No MP4 audio-only stream available for $videoId');
        return null;
      }
      return _toStreamData(audioStream);
    } catch (e) {
      print('Error getting audio stream: $e');
      return null;
    }
  }

  // Get best playable stream (audio-only preferred, falls back to muxed mp4)
  static Future<YoutubeStreamData?> getPlayableStreamData(
      String videoId) async {
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(videoId);
      final stream = _selectBestStream(manifest);
      if (stream == null) {
        return null;
      }
      return _toStreamData(stream);
    } catch (e) {
      print('Error selecting playable stream: $e');
      return null;
    }
  }

  // Get video metadata
  static Future<Map<String, dynamic>?> getVideoMetadata(String videoId) async {
    try {
      final video = await _yt.videos.get(videoId);
      return {
        'title': video.title,
        'author': video.author,
        'duration': video.duration?.inSeconds,
        'thumbnailUrl': video.thumbnails.highResUrl,
      };
    } catch (e) {
      print('Error getting video metadata: $e');
      return null;
    }
  }

  // Search and get audio URL in one go (convenience method)
  static Future<String?> getAudioUrlForTrack(
      String trackName, String artistName) async {
    final videoId = await searchTrack(trackName, artistName);
    if (videoId == null) return null;
    return await getAudioUrl(videoId);
  }

  // Close the YouTube client
  static void close() {
    _yt.close();
  }

  static AudioOnlyStreamInfo? _selectPreferredAudioOnlyStream(
      StreamManifest manifest) {
    final audioStreams = manifest.audioOnly.sortByBitrate();
    if (audioStreams.isEmpty) {
      return null;
    }

    final compatible = audioStreams.where(_isMp4Compatible).toList();
    if (compatible.isNotEmpty) {
      return compatible.first;
    }

    // Returning null lets the caller fall back to a compatible muxed stream.
    return null;
  }

  static StreamInfo? _selectBestStream(StreamManifest manifest) {
    final audioStreams = manifest.audioOnly.sortByBitrate();
    final compatibleAudio = audioStreams.where(_isMp4Compatible).toList();
    if (compatibleAudio.isNotEmpty) {
      return compatibleAudio.first;
    }

    final muxedStreams = manifest.muxed.sortByBitrate();
    final compatibleMuxed = muxedStreams.where(_isMp4Compatible).toList();
    if (compatibleMuxed.isNotEmpty) {
      return compatibleMuxed.first;
    }

    if (audioStreams.isNotEmpty) {
      return audioStreams.first;
    }

    if (muxedStreams.isNotEmpty) {
      return muxedStreams.first;
    }

    final fallbackAudio = manifest.audio.sortByBitrate();
    return fallbackAudio.isNotEmpty ? fallbackAudio.first : null;
  }

  static bool _isMp4Compatible(StreamInfo stream) {
    final container = stream.container.name.toLowerCase();
    final codec = stream.codec.mimeType.toLowerCase();
    return container.contains('mp4') ||
        container.contains('m4a') ||
        codec.contains('mp4') ||
        codec.contains('aac');
  }

  static YoutubeStreamData _toStreamData(StreamInfo stream) {
    return YoutubeStreamData(
      url: stream.url.toString(),
      container: stream.container.name.toLowerCase(),
      mimeType: stream.codec.mimeType.toLowerCase(),
      isAudioOnly: stream is AudioOnlyStreamInfo,
    );
  }

  // Get stream info object for downloading (includes the actual StreamInfo)
  static Future<YoutubeStreamInfo?> getStreamInfo(String videoId) async {
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(videoId);
      
      // Try to get audio-only stream first
      final audioStream = _selectPreferredAudioOnlyStream(manifest);
      if (audioStream != null) {
        return YoutubeStreamInfo(
          streamInfo: audioStream,
          container: audioStream.container.name.toLowerCase(),
        );
      }
      
      // Fall back to best muxed stream
      final bestStream = _selectBestStream(manifest);
      if (bestStream != null) {
        return YoutubeStreamInfo(
          streamInfo: bestStream,
          container: bestStream.container.name.toLowerCase(),
        );
      }
      
      return null;
    } catch (e) {
      print('Error getting stream info: $e');
      return null;
    }
  }

  // Download stream using youtube_explode's built-in method
  static Stream<List<int>> downloadStream(StreamInfo streamInfo) {
    return _yt.videos.streamsClient.get(streamInfo);
  }
}

class YoutubeStreamData {
  final String url;
  final String container;
  final String mimeType;
  final bool isAudioOnly;

  const YoutubeStreamData({
    required this.url,
    required this.container,
    required this.mimeType,
    required this.isAudioOnly,
  });
}

class YoutubeStreamInfo {
  final StreamInfo streamInfo;
  final String container;

  const YoutubeStreamInfo({
    required this.streamInfo,
    required this.container,
  });
}
