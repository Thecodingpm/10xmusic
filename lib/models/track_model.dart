class Track {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String? artworkUrl;
  final int? duration; // in seconds
  final String? spotifyId;
  final String? youtubeId;
  
  // Local storage
  bool isDownloaded;
  String? localPath;
  DateTime? downloadedAt;
  
  Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    this.artworkUrl,
    this.duration,
    this.spotifyId,
    this.youtubeId,
    this.isDownloaded = false,
    this.localPath,
    this.downloadedAt,
  });
  
  // Create Track from Spotify data
  factory Track.fromSpotify(Map<String, dynamic> json) {
    final track = json['track'] ?? json;
    final artists = track['artists'] as List?;
    final album = track['album'] as Map<String, dynamic>?;
    final images = album?['images'] as List?;
    
    return Track(
      id: track['id'] ?? '',
      title: track['name'] ?? 'Unknown',
      artist: artists?.isNotEmpty == true 
          ? artists!.map((a) => a['name']).join(', ')
          : 'Unknown Artist',
      album: album?['name'] ?? 'Unknown Album',
      artworkUrl: images?.isNotEmpty == true 
          ? images!.first['url']
          : null,
      duration: (track['duration_ms'] as int?) != null 
          ? (track['duration_ms'] as int) ~/ 1000
          : null,
      spotifyId: track['id'],
    );
  }
  
  // Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'artworkUrl': artworkUrl,
      'duration': duration,
      'spotifyId': spotifyId,
      'youtubeId': youtubeId,
      'isDownloaded': isDownloaded ? 1 : 0,
      'localPath': localPath,
      'downloadedAt': downloadedAt?.toIso8601String(),
    };
  }
  
  // Create Track from database map
  factory Track.fromMap(Map<String, dynamic> map) {
    return Track(
      id: map['id'] ?? '',
      title: map['title'] ?? 'Unknown',
      artist: map['artist'] ?? 'Unknown Artist',
      album: map['album'] ?? 'Unknown Album',
      artworkUrl: map['artworkUrl'],
      duration: map['duration'],
      spotifyId: map['spotifyId'],
      youtubeId: map['youtubeId'],
      isDownloaded: (map['isDownloaded'] ?? 0) == 1,
      localPath: map['localPath'],
      downloadedAt: map['downloadedAt'] != null
          ? DateTime.parse(map['downloadedAt'])
          : null,
    );
  }
  
  // Helper for display duration
  String get durationString {
    if (duration == null) return '--:--';
    final minutes = duration! ~/ 60;
    final seconds = duration! % 60;
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }
  
  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? artworkUrl,
    int? duration,
    String? spotifyId,
    String? youtubeId,
    bool? isDownloaded,
    String? localPath,
    DateTime? downloadedAt,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      duration: duration ?? this.duration,
      spotifyId: spotifyId ?? this.spotifyId,
      youtubeId: youtubeId ?? this.youtubeId,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      localPath: localPath ?? this.localPath,
      downloadedAt: downloadedAt ?? this.downloadedAt,
    );
  }
}
