import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import '../services/audio_player_service.dart';
import '../utils/app_theme.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({Key? key}) : super(key: key);

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with SingleTickerProviderStateMixin {
  late PageController _pageController;
  int _currentPage = 1; // Start at middle page for bi-directional swiping
  bool _isChangingTrack = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 1, viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page, AudioPlayerService playerService) async {
    // Prevent multiple simultaneous track changes
    if (_isChangingTrack) return;
    
    // Only process if page actually changed
    if (page == _currentPage) return;

    _isChangingTrack = true;

    try {
      if (page < _currentPage) {
        // Swiped right - go to previous song
        if (playerService.hasPrevious) {
          await playerService.playPrevious();
        }
      } else if (page > _currentPage) {
        // Swiped left - go to next song
        if (playerService.hasNext) {
          await playerService.playNext();
        }
      }

      // Wait a bit for the track to load, then reset to center
      await Future.delayed(const Duration(milliseconds: 300));
      
      // Reset to middle page smoothly
      if (_pageController.hasClients && mounted) {
        await _pageController.animateToPage(
          1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    } finally {
      _currentPage = 1;
      _isChangingTrack = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: AudioPlayerService.instance,
        builder: (context, child) {
          final playerService = AudioPlayerService.instance;
          final track = playerService.currentTrack;
          if (track == null) {
            return const Center(
              child: Text('No track playing'),
            );
          }

          return Stack(
            children: [
              // Background with blur effect
              if (track.artworkUrl != null)
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: track.artworkUrl!,
                    fit: BoxFit.cover,
                    memCacheWidth: 600,
                    memCacheHeight: 1200,
                    maxWidthDiskCache: 800,
                    maxHeightDiskCache: 1600,
                    errorWidget: (context, url, error) => Container(
                      color: AppTheme.darkBackground,
                    ),
                  ),
                ),
              
              // Blur overlay (Darker for better contrast)
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
                  child: Container(
                    color: Colors.black.withOpacity(0.5),
                  ),
                ),
              ),

              // Content
              SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                  children: [
                    // Top Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.keyboard_arrow_down, size: 32),
                            color: Colors.white,
                            onPressed: () => Navigator.pop(context),
                          ),
                          Column(
                            children: [
                              Text(
                                'PLAYING FROM PLAYLIST',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 10,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Liked Songs',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.more_vert),
                            color: Colors.white,
                            onPressed: () => _showMoreOptions(context),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Album Artwork with Swipe Gesture
                    SizedBox(
                      height: MediaQuery.of(context).size.width - 48,
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: (page) => _onPageChanged(page, playerService),
                        physics: const BouncingScrollPhysics(),
                        itemCount: 3, // Previous, Current, Next
                        itemBuilder: (context, index) {
                          // Get the track for this page
                          final displayTrack = _getTrackForPage(index, playerService);
                          if (displayTrack == null) return const SizedBox.shrink();

                          return AnimatedBuilder(
                            animation: _pageController,
                            builder: (context, child) {
                              double value = 1.0;
                              double opacity = 1.0;
                              
                              if (_pageController.position.haveDimensions) {
                                value = _pageController.page! - index;
                                // Scale from 0.85 to 1.0 based on position
                                value = (1 - (value.abs() * 0.15)).clamp(0.85, 1.0);
                                // Fade out slightly for off-center items
                                opacity = (1 - ((_pageController.page! - index).abs() * 0.3)).clamp(0.7, 1.0);
                              }

                              return Center(
                                child: Opacity(
                                  opacity: opacity,
                                  child: Transform.scale(
                                    scale: value,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.5),
                                    blurRadius: 25,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: displayTrack.artworkUrl != null
                                    ? CachedNetworkImage(
                                        imageUrl: displayTrack.artworkUrl!,
                                        fit: BoxFit.cover,
                                        memCacheWidth: 700,
                                        memCacheHeight: 700,
                                        maxWidthDiskCache: 1000,
                                        maxHeightDiskCache: 1000,
                                        placeholder: (context, url) => Container(
                                          color: AppTheme.surfaceColor,
                                          child: const Icon(Icons.music_note, size: 80),
                                        ),
                                        errorWidget: (context, url, error) => Container(
                                          color: AppTheme.surfaceColor,
                                          child: const Icon(Icons.music_note, size: 80),
                                        ),
                                      )
                                    : Container(
                                        color: AppTheme.surfaceColor,
                                        child: const Icon(Icons.music_note, size: 80),
                                      ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Track Info & Like Button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  track.artist,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 16,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              playerService.isFavorite ? Icons.favorite : Icons.favorite_border,
                              size: 28,
                            ),
                            color: playerService.isFavorite ? AppTheme.primaryGreen : Colors.white,
                            onPressed: () => playerService.toggleFavorite(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Progress Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                              activeTrackColor: Colors.white,
                              inactiveTrackColor: Colors.white.withOpacity(0.2),
                              thumbColor: Colors.white,
                            ),
                            child: Slider(
                              value: playerService.position.inSeconds.toDouble(),
                              max: playerService.duration.inSeconds.toDouble() > 0
                                  ? playerService.duration.inSeconds.toDouble()
                                  : 1,
                              onChanged: (value) {
                                playerService.seek(Duration(seconds: value.toInt()));
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(playerService.position),
                                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                                ),
                                Text(
                                  _formatDuration(playerService.duration),
                                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Playback Controls
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.shuffle,
                              color: playerService.shuffle
                                  ? AppTheme.primaryGreen
                                  : Colors.white,
                            ),
                            onPressed: () => playerService.toggleShuffle(),
                            iconSize: 24,
                          ),
                          IconButton(
                            icon: const Icon(Icons.skip_previous, color: Colors.white),
                            onPressed: playerService.hasPrevious
                                ? () => playerService.playPrevious()
                                : null,
                            iconSize: 40,
                          ),
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: Icon(
                                playerService.isPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                color: Colors.black,
                              ),
                              onPressed: () => playerService.togglePlayPause(),
                              iconSize: 32,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.skip_next, color: Colors.white),
                            onPressed: playerService.hasNext
                                ? () => playerService.playNext()
                                : null,
                            iconSize: 40,
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.repeat,
                              color: playerService.loop
                                  ? AppTheme.primaryGreen
                                  : Colors.white,
                            ),
                            onPressed: () => playerService.toggleLoop(),
                            iconSize: 24,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Bottom Options (Lyrics / Queue / Speed)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => _showSpeedOptions(context, playerService),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.white.withOpacity(0.5)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${playerService.speed}x',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const Icon(Icons.share_outlined, color: Colors.white, size: 20),
                          const Icon(Icons.queue_music, color: Colors.white, size: 20),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Lyrics Card Hint
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB95D35), // Example vibrant color
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Lyrics',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'MORE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                  ],
                ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  dynamic _getTrackForPage(int page, AudioPlayerService playerService) {
    if (page == 1) {
      // Current track
      return playerService.currentTrack;
    } else if (page == 0) {
      // Previous track
      if (playerService.hasPrevious) {
        final currentIndex = playerService.currentIndex;
        if (currentIndex > 0 && playerService.queue.isNotEmpty) {
          return playerService.queue[currentIndex - 1];
        }
      }
      return playerService.currentTrack; // Fallback to current
    } else {
      // Next track
      if (playerService.hasNext) {
        final currentIndex = playerService.currentIndex;
        if (currentIndex < playerService.queue.length - 1) {
          return playerService.queue[currentIndex + 1];
        }
      }
      return playerService.currentTrack; // Fallback to current
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.queue_music, color: Colors.white),
            title: const Text('View Queue', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.download, color: Colors.white),
            title: const Text('Download', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showSpeedOptions(BuildContext context, AudioPlayerService playerService) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(
                    child: Text(
                      'Audio Controls',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Speed Control
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Speed', style: TextStyle(color: Colors.white)),
                      Text('${playerService.speed.toStringAsFixed(2)}x', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                    ],
                  ),
                  Slider(
                    value: playerService.speed,
                    min: 0.5,
                    max: 2.0,
                    // divisions removed for continuous fine-grained control
                    activeColor: AppTheme.primaryGreen,
                    inactiveColor: Colors.white.withOpacity(0.2),
                    onChanged: (value) {
                      setState(() {
                        playerService.setSpeed(value);
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  // Pitch Control (Beats)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Pitch (Beats)', style: TextStyle(color: Colors.white)),
                      Text('${playerService.pitch.toStringAsFixed(2)}x', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                    ],
                  ),
                  Slider(
                    value: playerService.pitch,
                    min: 0.5,
                    max: 2.0,
                    // divisions removed for continuous fine-grained control
                    activeColor: AppTheme.primaryGreen,
                    inactiveColor: Colors.white.withOpacity(0.2),
                    onChanged: (value) {
                      setState(() {
                        playerService.setPitch(value);
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  // Volume Control (Sound)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Volume (Sound)', style: TextStyle(color: Colors.white)),
                      Text('${(playerService.volume * 100).toInt()}%', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                    ],
                  ),
                  Slider(
                    value: playerService.volume,
                    min: 0.0,
                    max: 1.0,
                    activeColor: AppTheme.primaryGreen,
                    inactiveColor: Colors.white.withOpacity(0.2),
                    onChanged: (value) {
                      setState(() {
                        playerService.setVolume(value);
                      });
                    },
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Reset Button
                  Center(
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          playerService.setSpeed(1.0);
                          playerService.setPitch(1.0);
                          playerService.setVolume(1.0);
                        });
                      },
                      child: const Text('Reset to Default', style: TextStyle(color: AppTheme.primaryGreen)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
