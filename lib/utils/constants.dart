class AppConstants {
  // App Info
  static const String appName = 'Music';
  static const String appVersion = '1.0.0';

  // Spotify API (Replace with your credentials)
  static const String spotifyClientId = 'YOUR_CLIENT_ID';
  static const String spotifyClientSecret = 'YOUR_CLIENT_SECRET';

  // Storage Paths
  static const String downloadsFolder = 'downloads';
  static const String cacheFolder = 'cache';

  // Limits
  static const int searchResultLimit = 50;
  static const int playlistLimit = 50;
  static const int recentlyPlayedLimit = 20;
  static const int maxQueueSize = 100;

  // Animation Durations (in milliseconds)
  static const int shortAnimationDuration = 200;
  static const int mediumAnimationDuration = 300;
  static const int longAnimationDuration = 500;

  // Audio Settings
  static const int audioQuality = 256; // kbps
  static const String audioFormat = 'm4a';

  // UI Settings
  static const double miniPlayerHeight = 64.0;
  static const double bottomNavHeight = 56.0;
  static const double albumArtSize = 64.0;
  static const double largeAlbumArtSize = 300.0;

  // Error Messages
  static const String errorNoInternet = 'No internet connection';
  static const String errorTrackNotFound = 'Track not found';
  static const String errorPlaybackFailed = 'Playback failed';
  static const String errorDownloadFailed = 'Download failed';
  static const String errorSpotifyNotConfigured = 
      'Spotify API not configured. Please add your credentials.';
}
