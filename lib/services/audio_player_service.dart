import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:audio_session/audio_session.dart';
import 'package:path_provider/path_provider.dart';
import '../models/track_model.dart';
import 'youtube_service.dart';
import 'download_service.dart';
import 'database_service.dart';

class AudioPlayerService extends ChangeNotifier {
  static final AudioPlayerService instance = AudioPlayerService._init();
  
  AudioPlayer? _player;
  ConcatenatingAudioSource? _playlist;
  List<Track> _queue = [];
  int _currentIndex = -1;
  Track? _currentTrack;
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _shuffle = false;
  bool _isFavorite = false;
  bool _loop = false;
  LoopMode _loopMode = LoopMode.off;
  double _speed = 1.0;
  bool _isInitialized = false;
  bool _wasDisposed = false;

  // Constructor does NOTHING - completely lazy
  AudioPlayerService._init();

  // Getter with lazy initialization and recovery
  AudioPlayer get player {
    // If player was disposed or is null, reinitialize
    if (_player == null || _wasDisposed) {
      _wasDisposed = false;
      _isInitialized = false;
    }
    
    if (!_isInitialized) {
      _isInitialized = true;
      _initializePlayer();
    }
    return _player!;
  }

  void _initializePlayer() {
    try {
      print('🎵 Lazy initializing audio player...');
      _player?.dispose(); // Dispose old player if exists
      _player = AudioPlayer();
      _setupListeners();
      _setupAudioHandlers();
      print('✅ Audio player initialized');
    } catch (e) {
      print('⚠️ Audio player initialization failed: $e');
      // Retry after a short delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (_player == null) {
          print('🔄 Retrying audio player initialization...');
          _initializePlayer();
        }
      });
    }
  }

  void _setupAudioHandlers() async {
    try {
      // Set up audio session for iOS/Android with proper configuration
      final session = await AudioSession.instance;
      
      // Configure for playback - this is CRITICAL for Dynamic Island!
      await session.configure(AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.allowBluetooth | 
                                       AVAudioSessionCategoryOptions.allowAirPlay,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        avAudioSessionRouteSharingPolicy: AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes: const AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          usage: AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: true,
      ));
      
      // IMPORTANT: Activate the session - required for Dynamic Island!
      await session.setActive(true);
      
      // Listen to audio interruptions (e.g., phone calls)
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          pause();
        } else {
          if (event.type == AudioInterruptionType.pause) {
            play();
          }
        }
      });

      print('✅ Audio session configured for Dynamic Island');
    } catch (e) {
      print('⚠️ Audio session setup failed (non-critical): $e');
      // Continue - audio will still work without session management
    }

    // Note: Lock screen next/previous controls work automatically with just_audio
    // when proper MediaItem metadata is set in setAudioSource
  }

  // Getters
  Track? get currentTrack => _currentTrack;
  bool get isPlaying => _isPlaying;
  Duration get duration => _duration;
  Duration get position => _position;
  List<Track> get queue => _queue;
  int get currentIndex => _currentIndex;
  bool get shuffle => _shuffle;
  bool get loop => _loop;
  LoopMode get loopMode => _loopMode;
  bool get isFavorite => _isFavorite;
  double get speed => _speed;
  double get volume => player.volume;
  double get pitch => player.pitch;
  bool get hasNext => _queue.isNotEmpty && (_loop || _currentIndex < _queue.length - 1);
  bool get hasPrevious => _queue.isNotEmpty && (_loop || _currentIndex > 0 || _position.inSeconds > 3);

  void _setupListeners() {
    player.playingStream.listen((playing) {
      _isPlaying = playing;
      notifyListeners();
    });

    player.durationStream.listen((duration) {
      _duration = duration ?? Duration.zero;
      notifyListeners();
    });

    player.positionStream.listen((position) {
      _position = position;
      notifyListeners();
    });

    player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        skipToNext();
      }
    });

    // Listen to current index changes (for playlist navigation)
    player.currentIndexStream.listen((index) {
      if (index != null && index != _currentIndex && index < _queue.length) {
        // If the index changed, it means we moved to a new track (possibly a placeholder)
        // We need to load the real audio for this track
        _currentIndex = index;
        _currentTrack = _queue[_currentIndex];
        _updateFavoriteStatus();
        notifyListeners();
        
        // Load the actual audio for this new track
        _loadAndPlay(_currentTrack!);
      }
    });
  }

  Future<void> _updateFavoriteStatus() async {
    if (_currentTrack != null) {
      _isFavorite = await DatabaseService.instance.isFavorite(_currentTrack!.id);
    }
  }

  // Play a single track
  Future<void> playTrack(Track track) async {
    _currentTrack = track;
    _queue = [track];
    _currentIndex = 0;
    notifyListeners();
    
    await _loadAndPlay(track);
    await DatabaseService.instance.addToRecentlyPlayed(track.id);
  }

  // Play a list of tracks
  Future<void> playTracks(List<Track> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;
    
    _queue = List.from(tracks);
    _currentIndex = startIndex;
    _currentTrack = _queue[_currentIndex];
    notifyListeners();
    
    try {
      // Build audio sources for all tracks
      List<AudioSource> audioSources = [];
      
      for (var track in tracks) {
        String? audioUrl;
        bool isLocalFile = false;

        // Check if track is downloaded
        if (track.isDownloaded && track.localPath != null) {
          String fullPath = track.localPath!;
          
          if (!fullPath.startsWith('/')) {
            final dir = await getApplicationSupportDirectory();
            fullPath = '${dir.path}/$fullPath';
          }
          
          final file = File(fullPath);
          if (!await file.exists()) {
            final fileName = fullPath.split('/').last;
            final dir = await getApplicationSupportDirectory();
            final recoveredPath = '${dir.path}/downloads/$fileName';
            if (await File(recoveredPath).exists()) {
              fullPath = recoveredPath;
            }
          }
          
          if (await File(fullPath).exists()) {
            audioUrl = fullPath;
            isLocalFile = true;
          }
        }

        // If no local file, we'll need to stream (handle individually when needed)
        // For now, only add downloaded tracks to the playlist
        if (isLocalFile && audioUrl != null) {
          audioSources.add(
            AudioSource.file(
              audioUrl,
              tag: MediaItem(
                id: track.id,
                title: track.title,
                artist: track.artist,
                album: track.album,
                artUri: track.artworkUrl != null ? Uri.parse(track.artworkUrl!) : null,
                duration: track.duration != null ? Duration(seconds: track.duration!) : null,
              ),
            ),
          );
        } else {
          // For non-downloaded tracks in a playlist, add a placeholder
          // We'll handle streaming on-demand when the track is about to play
          audioSources.add(
            AudioSource.uri(
              Uri.parse('about:blank'), // Placeholder - will be replaced when needed
              tag: MediaItem(
                id: track.id,
                title: track.title,
                artist: track.artist,
                album: track.album,
                artUri: track.artworkUrl != null ? Uri.parse(track.artworkUrl!) : null,
                duration: track.duration != null ? Duration(seconds: track.duration!) : null,
              ),
            ),
          );
        }
      }

      // Create concatenating audio source (playlist)
      _playlist = ConcatenatingAudioSource(children: audioSources);
      
      // CRITICAL: Activate audio session for playback
      try {
        final session = await AudioSession.instance;
        await session.setActive(true);
        print('✅ Audio session activated for playlist playback');
      } catch (e) {
        print('⚠️ Could not activate audio session: $e');
      }
      
      await player.setAudioSource(_playlist!, initialIndex: startIndex);
      await player.play();
      
      await DatabaseService.instance.addToRecentlyPlayed(_currentTrack!.id);
    } catch (e) {
      print('❌ Error loading playlist: $e');
      // Fallback to single track mode
      await _loadAndPlay(_currentTrack!);
      await DatabaseService.instance.addToRecentlyPlayed(_currentTrack!.id);
    }
  }

  // Load and play track
  Future<void> _loadAndPlay(Track track) async {
    String? audioUrl;
    bool isLocalFile = false;

    print('🎵 Loading track: ${track.title} by ${track.artist}');

    // Check if favorite
    _isFavorite = await DatabaseService.instance.isFavorite(track.id);
    notifyListeners();

    // 1. Try playing from local file if available and exists
    if (track.isDownloaded && track.localPath != null) {
      String fullPath = track.localPath!;
      
      // ALWAYS convert to absolute path if it's relative
      if (!fullPath.startsWith('/')) {
        final dir = await getApplicationSupportDirectory();
        fullPath = '${dir.path}/$fullPath';
      }
      
      final file = File(fullPath);
      if (!await file.exists()) {
        final fileName = fullPath.split('/').last;
        final dir = await getApplicationSupportDirectory();
        final recoveredPath = '${dir.path}/downloads/$fileName';
        if (await File(recoveredPath).exists()) {
          fullPath = recoveredPath;
        }
      }
      
      if (await File(fullPath).exists()) {
        audioUrl = fullPath;
        isLocalFile = true;
      }
    }

    // 2. If not local or local file not found, attempt to stream
    if (audioUrl == null) {
      print('🌐 Streaming track: ${track.title}');
      try {
        String? videoId = track.youtubeId;
        if (videoId == null) {
          print('🔍 Searching YouTube for: ${track.title} ${track.artist}');
          videoId = await YoutubeService.searchTrack(track.title, track.artist);
          if (videoId == null) {
            print('❌ Track not found on YouTube');
            throw Exception('Track not found on YouTube');
          }
          print('✅ Found YouTube video: $videoId');
        }
        
        print('🎵 Getting audio stream URL...');
        audioUrl = await YoutubeService.getAudioUrl(videoId);
        if (audioUrl == null) {
          print('❌ Could not get audio URL');
          throw Exception('Could not get audio stream');
        }
        print('✅ Got stream URL: ${audioUrl.substring(0, 50)}...');
        isLocalFile = false;
      } catch (e) {
        print('❌ Streaming failed: $e');
        // We can't stream, throw error to caller
        throw Exception('Could not stream: $e');
      }
    }

    if (audioUrl == null) {
      print('❌ Could not play track - no audio URL');
      throw Exception('Could not find audio source');
    }


    try {
      // Construct the full queue source
      // This ensures Lock Screen controls see "Next" and "Previous"
      List<AudioSource> sources = [];
      
      for (int i = 0; i < _queue.length; i++) {
        final t = _queue[i];
        if (i == _currentIndex) {
          // The current track gets the REAL source
          sources.add(
            isLocalFile
                ? AudioSource.file(
                    audioUrl,
                    tag: MediaItem(
                      id: t.id,
                      title: t.title,
                      artist: t.artist,
                      album: t.album,
                      artUri: t.artworkUrl != null ? Uri.parse(t.artworkUrl!) : null,
                      duration: t.duration != null ? Duration(seconds: t.duration!) : null,
                    ),
                  )
                : AudioSource.uri(
                    Uri.parse(audioUrl),
                    tag: MediaItem(
                      id: t.id,
                      title: t.title,
                      artist: t.artist,
                      album: t.album,
                      artUri: t.artworkUrl != null ? Uri.parse(t.artworkUrl!) : null,
                      duration: t.duration != null ? Duration(seconds: t.duration!) : null,
                    ),
                  ),
          );
        } else {
          // Other tracks get a placeholder
          // We MUST provide metadata so the lock screen shows the correct info for next/prev
          sources.add(
            AudioSource.uri(
              Uri.parse('about:blank'), // Placeholder
              tag: MediaItem(
                id: t.id,
                title: t.title,
                artist: t.artist,
                album: t.album,
                artUri: t.artworkUrl != null ? Uri.parse(t.artworkUrl!) : null,
                duration: t.duration != null ? Duration(seconds: t.duration!) : null,
              ),
            ),
          );
        }
      }

      _playlist = ConcatenatingAudioSource(children: sources);
      
      // CRITICAL: Activate audio session BEFORE playing!
      // This ensures iOS shows us in Control Center/Lock Screen/Dynamic Island
      try {
        final session = await AudioSession.instance;
        await session.setActive(true);
        print('✅ Audio session activated for playback');
      } catch (e) {
        print('⚠️ Could not activate audio session: $e');
      }
      
      // IMPORTANT: Set audio source with initial index to the current track
      await player.setAudioSource(_playlist!, initialIndex: _currentIndex);
      await player.play();
      
      await DatabaseService.instance.addToRecentlyPlayed(track.id);
    } catch (e) {
      print('❌ Error setting audio source: $e');
    }
  }

  // Playback controls
  Future<void> play() async {
    await player.play();
  }

  Future<void> pause() async {
    await player.pause();
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> seek(Duration position) async {
    await player.seek(position);
  }

  Future<void> skipToNext() async {
    // If using playlist mode, use built-in navigation
    if (_playlist != null && _queue.length > 1) {
      if (player.hasNext) {
        await player.seekToNext();
        await DatabaseService.instance.addToRecentlyPlayed(_queue[player.currentIndex ?? _currentIndex].id);
      } else if (_loopMode == LoopMode.all) {
        await player.seek(Duration.zero, index: 0);
        await DatabaseService.instance.addToRecentlyPlayed(_queue[0].id);
      }
      return;
    }

    // Fallback to manual navigation for single track
    if (!hasNext) {
      if (_loopMode == LoopMode.all) {
        _currentIndex = 0;
      } else {
        return;
      }
    } else {
      _currentIndex++;
    }

    _currentTrack = _queue[_currentIndex];
    notifyListeners();
    await _loadAndPlay(_currentTrack!);
    await DatabaseService.instance.addToRecentlyPlayed(_currentTrack!.id);
  }

  Future<void> skipToPrevious() async {
    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    // If using playlist mode, use built-in navigation
    if (_playlist != null && _queue.length > 1) {
      if (player.hasPrevious) {
        await player.seekToPrevious();
        await DatabaseService.instance.addToRecentlyPlayed(_queue[player.currentIndex ?? _currentIndex].id);
      } else if (_loopMode == LoopMode.all) {
        await player.seek(Duration.zero, index: _queue.length - 1);
        await DatabaseService.instance.addToRecentlyPlayed(_queue[_queue.length - 1].id);
      } else {
        await seek(Duration.zero);
      }
      return;
    }

    // Fallback to manual navigation for single track
    if (!hasPrevious) {
      if (_loopMode == LoopMode.all) {
        _currentIndex = _queue.length - 1;
      } else {
        await seek(Duration.zero);
        return;
      }
    } else {
      _currentIndex--;
    }

    _currentTrack = _queue[_currentIndex];
    notifyListeners();
    await _loadAndPlay(_currentTrack!);
    await DatabaseService.instance.addToRecentlyPlayed(_currentTrack!.id);
  }

  // Queue management
  void addToQueue(Track track) {
    _queue.add(track);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    if (index == _currentIndex) return; // Can't remove current track
    
    _queue.removeAt(index);
    if (index < _currentIndex) {
      _currentIndex--;
    }
    notifyListeners();
  }

  void clearQueue() {
    final currentTrack = _currentTrack;
    _queue.clear();
    if (currentTrack != null) {
      _queue.add(currentTrack);
      _currentIndex = 0;
    }
    notifyListeners();
  }

  // Shuffle
    Future<void> playNext() async {
    if (_queue.isEmpty) return;

    if (_shuffle) {
      // In shuffle mode, pick a random next index that isn't the current one
      if (_queue.length > 1) {
        int nextIndex;
        do {
          nextIndex = DateTime.now().millisecondsSinceEpoch % _queue.length;
        } while (nextIndex == _currentIndex);
        _currentIndex = nextIndex;
      }
    } else {
      // Normal mode
      if (_currentIndex < _queue.length - 1) {
        _currentIndex++;
      } else if (_loop) {
        _currentIndex = 0; // Loop back to start
      } else {
        return; // End of queue
      }
    }

    _currentTrack = _queue[_currentIndex];
    notifyListeners();
    await _loadAndPlay(_currentTrack!);
  }

  Future<void> playPrevious() async {
    if (_queue.isEmpty) return;

    // If more than 3 seconds in, restart current track
    if (player.position.inSeconds > 3) {
      await player.seek(Duration.zero);
      return;
    }

    if (_currentIndex > 0) {
      _currentIndex--;
      _currentTrack = _queue[_currentIndex];
      notifyListeners();
      await _loadAndPlay(_currentTrack!);
    } else {
      // If at start of queue, go to last track if looping, or just restart
      if (_loop) {
        _currentIndex = _queue.length - 1;
        _currentTrack = _queue[_currentIndex];
        notifyListeners();
        await _loadAndPlay(_currentTrack!);
      } else {
        await player.seek(Duration.zero);
      }
    }
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void toggleLoop() {
    _loop = !_loop;
    _loopMode = _loop ? LoopMode.all : LoopMode.off;
    player.setLoopMode(_loopMode);
    notifyListeners();
  }

  Future<void> toggleFavorite() async {
    if (_currentTrack == null) return;
    
    if (_isFavorite) {
      await DatabaseService.instance.removeFromFavorites(_currentTrack!.id);
      _isFavorite = false;
    } else {
      await DatabaseService.instance.addToFavorites(_currentTrack!.id);
      _isFavorite = true;
    }
    notifyListeners();
  }

  // Loop mode
  void cycleLoopMode() {
    switch (_loopMode) {
      case LoopMode.off:
        _loopMode = LoopMode.all;
        player.setLoopMode(LoopMode.all);
        _loop = true;
        break;
      case LoopMode.all:
        _loopMode = LoopMode.one;
        player.setLoopMode(LoopMode.one);
        _loop = true;
        break;
      case LoopMode.one:
        _loopMode = LoopMode.off;
        player.setLoopMode(LoopMode.off);
        _loop = false;
        break;
    }
    notifyListeners();
  }

  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await player.setSpeed(speed);
    notifyListeners();
  }

  Future<void> setPitch(double pitch) async {
    await player.setPitch(pitch);
    notifyListeners();
  }

  Future<void> setVolume(double volume) async {
    await player.setVolume(volume);
    notifyListeners();
  }

  @override
  void dispose() {
    try {
      _player?.stop();
      _player?.dispose();
      _player = null;
      _wasDisposed = true;
      _isInitialized = false;
      print('✅ Audio player disposed');
    } catch (e) {
      print('⚠️ Error disposing audio player: $e');
    }
    super.dispose();
  }
}
