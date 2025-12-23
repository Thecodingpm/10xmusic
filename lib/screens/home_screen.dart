import 'player_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/spotify_service.dart';
import '../services/database_service.dart';
import '../services/audio_player_service.dart';
import '../services/download_service.dart';
import '../models/track_model.dart';
import '../widgets/track_list_item.dart';
import '../utils/app_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Track> _recentlyPlayed = [];
  List<Track> _downloadedTracks = [];
  List<Track> _popularMusic = [];
  bool _isLoading = true;

  // Popular Artists data
  final List<Map<String, dynamic>> _popularArtists = [
    {
      'name': 'Arijit Singh',
      'image': 'https://i.scdn.co/image/ab6761610000e5eb0261696c5df3be99da6ed3f3',
      'id': '4YRxDV8wJFPHPTeXepOstw',
      'followers': '78M',
    },
    {
      'name': 'The Weeknd',
      'image': 'https://i.scdn.co/image/ab6761610000e5eb214f3cf1cbe7139c1e26ffbb',
      'id': '1Xyo4u8uXC1ZmMpatF05PJ',
      'followers': '115M',
    },
    {
      'name': 'Taylor Swift',
      'image': 'https://i.scdn.co/image/ab6761610000e5ebe672b5f553298dcdccb0e676',
      'id': '06HL4z0CvFAxyc27GXpf02',
      'followers': '120M',
    },
    {
      'name': 'Drake',
      'image': 'https://i.scdn.co/image/ab6761610000e5eb4293385d324db8558179afd9',
      'id': '3TVXtAsR1Inumwj472S9r4',
      'followers': '90M',
    },
    {
      'name': 'Ed Sheeran',
      'image': 'https://i.scdn.co/image/ab6761610000e5eb3bcef85e105dfc42399ef0ba',
      'id': '6eUKZXaKkcviH0Ku9w2n3V',
      'followers': '110M',
    },
    {
      'name': 'Dua Lipa',
      'image': 'https://i.scdn.co/image/ab6761610000e5eb1ca9bb81f1a2b6274be2f8f6',
      'id': '6M2wZ9GZgrQXHCFfjv46we',
      'followers': '65M',
    },
    {
      'name': 'Billie Eilish',
      'image': 'https://i.scdn.co/image/ab6761610000e5ebd8b9980db67272cb4d2c3daf',
      'id': '6qqNVTkY8uBg9cP3Jd7DAH',
      'followers': '100M',
    },
    {
      'name': 'BTS',
      'image': 'https://i.scdn.co/image/ab6761610000e5ebd642648235ebf3460d2d1f6a',
      'id': '3Nrfpe0tUJi4K4DXYWgMUX',
      'followers': '75M',
    },
    {
      'name': 'Post Malone',
      'image': 'https://i.scdn.co/image/ab6761610000e5ebf514e1ed5c8d1f828a6b7566',
      'id': '246dkjvS1zLTtiykXe5h60',
      'followers': '65M',
    },
    {
      'name': 'Ariana Grande',
      'image': 'https://i.scdn.co/image/ab6761610000e5ebcdce7620dc940db079bf4952',
      'id': '66CXWjxzNUsdJxJ2JdwvnR',
      'followers': '90M',
    },
    {
      'name': 'Justin Bieber',
      'image': 'https://i.scdn.co/image/ab6761610000e5eb8ae7f2aaa9817a704a87ea36',
      'id': '1uNFoZAHBGtllmzznpCI3s',
      'followers': '70M',
    },
    {
      'name': 'Eminem',
      'image': 'https://i.scdn.co/image/ab6761610000e5eba00b11c129f27a88fc72f36b',
      'id': '7dGJo4pcD2V6oG8kP0tJRR',
      'followers': '75M',
    },
  ];

  @override
  void initState() {
    super.initState();
    // Defer data loading until after first frame to prevent startup hang
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadData();
      }
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final recentlyPlayed = await DatabaseService.instance.getRecentlyPlayed(limit: 10);
    final downloaded = await DatabaseService.instance.getDownloadedTracks();
    
    // Load popular music from Spotify
    List<Track> popularMusic = [];
    if (SpotifyService.isConfigured) {
      try {
        popularMusic = await SpotifyService.searchTracks('top hits 2024', limit: 15);
        for (final track in popularMusic) {
          await DatabaseService.instance.insertTrack(track);
        }
      } catch (e) {
        print('Error loading popular music: $e');
      }
    }

    if (mounted) {
      setState(() {
        _recentlyPlayed = recentlyPlayed;
        _downloadedTracks = downloaded;
        _popularMusic = popularMusic;
        _isLoading = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [
              AppTheme.primaryGreen.withOpacity(0.2),
              AppTheme.darkBackground,
            ],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: AppTheme.primaryGreen,
          backgroundColor: AppTheme.cardBackground,
          child: CustomScrollView(
            slivers: [
              // App Bar with Logo
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      children: [
                        const Text(
                          '10x',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        const Text(
                          'Music',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        _buildIconButton(Icons.refresh_rounded, onTap: _loadData),
                      ],
                    ),
                  ),
                ),
              ),

              // Content
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
                )
              else
                SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 16),

                    // Quick Play Grid (if has songs)
                    if (_downloadedTracks.isNotEmpty || _recentlyPlayed.isNotEmpty)
                      _buildQuickPlayGrid(),

                    // Popular Music Section
                    if (_popularMusic.isNotEmpty) ...[
                      _buildSectionHeader('Popular Music'),
                      SizedBox(
                        height: 200,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: _popularMusic.length,
                          itemBuilder: (context, index) => _buildMusicCard(
                            track: _popularMusic[index],
                            allTracks: _popularMusic,
                            index: index,
                          ),
                        ),
                      ),
                    ],

                    // Recent Music Section (auto-updates as you listen)
                    if (_recentlyPlayed.isNotEmpty) ...[
                      _buildSectionHeader('Recent Music'),
                      SizedBox(
                        height: 200,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: _recentlyPlayed.length,
                          itemBuilder: (context, index) => _buildMusicCard(
                            track: _recentlyPlayed[index],
                            allTracks: _recentlyPlayed,
                            index: index,
                          ),
                        ),
                      ),
                    ],

                    // Popular Artists Section
                    _buildSectionHeader('Popular Artists'),
                    SizedBox(
                      height: 180,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _popularArtists.length,
                        itemBuilder: (context, index) => _buildArtistCard(_popularArtists[index]),
                      ),
                    ),

                    const SizedBox(height: 120),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(icon, size: 22, color: Colors.white),
      ),
    );
  }

  Widget _buildQuickPlayGrid() {
    List<Track> items = [];
    items.addAll(_downloadedTracks.take(4));
    for (var track in _recentlyPlayed) {
      if (items.length >= 6) break;
      if (!items.any((t) => t.id == track.id)) {
        items.add(track);
      }
    }

    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: GridView.builder(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 3.5,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final track = items[index];
          return GestureDetector(
            onTap: () => _playTrack(track, items, index),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(6),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  if (track.artworkUrl != null)
                    CachedNetworkImage(
                      imageUrl: track.artworkUrl!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      memCacheWidth: 96,
                      memCacheHeight: 96,
                      maxWidthDiskCache: 200,
                      maxHeightDiskCache: 200,
                    )
                  else
                    Container(
                      width: 48,
                      height: 48,
                      color: AppTheme.surfaceColor,
                      child: const Icon(Icons.music_note, size: 24),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      track.title,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Icon(Icons.play_arrow, size: 18, color: AppTheme.primaryGreen),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildMusicCard({
    required Track track,
    required List<Track> allTracks,
    required int index,
  }) {
    return GestureDetector(
      onTap: () => _playTrack(track, allTracks, index),
      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Album art with play button
            Stack(
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: track.artworkUrl != null
                        ? CachedNetworkImage(
                            imageUrl: track.artworkUrl!,
                            fit: BoxFit.cover,
                            memCacheWidth: 300,
                            memCacheHeight: 300,
                            maxWidthDiskCache: 600,
                            maxHeightDiskCache: 600,
                            placeholder: (_, __) => Container(
                              color: AppTheme.cardBackground,
                              child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                            ),
                          )
                        : Container(
                            color: AppTheme.cardBackground,
                            child: const Icon(Icons.music_note, size: 48),
                          ),
                  ),
                ),
                // Play button overlay
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryGreen.withOpacity(0.4),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.play_arrow, color: Colors.black, size: 20),
                  ),
                ),
                // Downloaded indicator
                if (track.isDownloaded)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Icon(Icons.download_done, color: AppTheme.primaryGreen, size: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // Title
            Text(
              track.title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            // Artist
            Text(
              track.artist,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtistCard(Map<String, dynamic> artist) {
    return GestureDetector(
      onTap: () => _openArtistProfile(artist),
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            // Circular Image
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: artist['image'],
                  fit: BoxFit.cover,
                  memCacheWidth: 240,
                  memCacheHeight: 240,
                  maxWidthDiskCache: 400,
                  maxHeightDiskCache: 400,
                  placeholder: (_, __) => Container(
                    color: AppTheme.cardBackground,
                    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              artist['name'],
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              'Artist',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtistGridItem(Map<String, dynamic> artist) {
    return GestureDetector(
      onTap: () => _openArtistProfile(artist),
      child: Column(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: CachedNetworkImage(
                imageUrl: artist['image'],
                fit: BoxFit.cover,
                memCacheWidth: 180,
                memCacheHeight: 180,
                maxWidthDiskCache: 300,
                maxHeightDiskCache: 300,
                placeholder: (_, __) => Container(color: AppTheme.cardBackground),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            artist['name'],
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _openArtistProfile(Map<String, dynamic> artist) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ArtistProfileScreen(artist: artist),
      ),
    );
  }

  void _playTrack(Track track, List<Track> queue, int index) async {
    if (!track.isDownloaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
              const SizedBox(width: 12),
              Expanded(child: Text('Loading ${track.title}...')),
            ],
          ),
          backgroundColor: AppTheme.cardBackground,
          duration: const Duration(seconds: 5),
        ),
      );
    }

    try {
      final player = AudioPlayerService.instance;
      await player.playTracks(queue, startIndex: index);
      
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerScreen()));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

// Artist Profile Screen - Spotify-like
class ArtistProfileScreen extends StatefulWidget {
  final Map<String, dynamic> artist;

  const ArtistProfileScreen({Key? key, required this.artist}) : super(key: key);

  @override
  State<ArtistProfileScreen> createState() => _ArtistProfileScreenState();
}

class _ArtistProfileScreenState extends State<ArtistProfileScreen> {
  List<Track> _artistTracks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArtistTracks();
  }

  Future<void> _loadArtistTracks() async {
    setState(() => _isLoading = true);

    try {
      // Search for artist's songs on Spotify
      final tracks = await SpotifyService.searchTracks(widget.artist['name'], limit: 30);
      
      // Save tracks to database
      for (final track in tracks) {
        await DatabaseService.instance.insertTrack(track);
      }

      if (mounted) {
        setState(() {
          _artistTracks = tracks;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading artist tracks: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Artist Header with Image
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AppTheme.darkBackground,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back, color: Colors.white),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Artist Image
                  CachedNetworkImage(
                    imageUrl: widget.artist['image'],
                    fit: BoxFit.cover,
                    memCacheWidth: 600,
                    memCacheHeight: 600,
                    maxWidthDiskCache: 1000,
                    maxHeightDiskCache: 1000,
                  ),
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                          AppTheme.darkBackground,
                        ],
                        stops: const [0.0, 0.7, 1.0],
                      ),
                    ),
                  ),
                  // Artist Info
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Verified badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.verified, color: Colors.white, size: 14),
                              SizedBox(width: 4),
                              Text('Verified Artist', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Artist name
                        Text(
                          widget.artist['name'],
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Followers
                        Text(
                          '${widget.artist['followers']} followers',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Action buttons
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  // Download All button
                  GestureDetector(
                    onTap: _artistTracks.isNotEmpty ? () => _downloadAll() : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.download_rounded, color: Colors.black, size: 18),
                          SizedBox(width: 6),
                          Text('Download All', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Shuffle button
                  IconButton(
                    onPressed: _artistTracks.isNotEmpty ? () => _shufflePlay() : null,
                    icon: const Icon(Icons.shuffle, color: AppTheme.textSecondary, size: 28),
                  ),
                  const SizedBox(width: 8),
                  // Play button
                  GestureDetector(
                    onTap: _artistTracks.isNotEmpty ? () => _playAll() : null,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.play_arrow, color: Colors.black, size: 32),
                    ),

                  ),
                ],
              ),
            ),
          ),

          // Popular section header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(
                'Popular',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          // Tracks list
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
            )
          else if (_artistTracks.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.music_off, size: 48, color: AppTheme.textSecondary),
                    const SizedBox(height: 16),
                    Text('No tracks found', style: TextStyle(color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final track = _artistTracks[index];
                  return _buildTrackItem(track, index);
                },
                childCount: _artistTracks.length,
              ),
            ),

          // Bottom padding
          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackItem(Track track, int index) {
    return InkWell(
      onTap: () => _playTrack(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            // Track number
            SizedBox(
              width: 24,
              child: Text(
                '${index + 1}',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
            ),
            const SizedBox(width: 12),
            // Album art
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: track.artworkUrl != null
                  ? CachedNetworkImage(
                      imageUrl: track.artworkUrl!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 48,
                      height: 48,
                      color: AppTheme.cardBackground,
                      child: const Icon(Icons.music_note),
                    ),
            ),
            const SizedBox(width: 12),
            // Track info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    track.artist,
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Download button
            if (track.isDownloaded)
              const Icon(Icons.download_done, color: AppTheme.primaryGreen, size: 20)
            else
              IconButton(
                icon: const Icon(Icons.download_rounded, size: 22),
                color: AppTheme.textSecondary,
                onPressed: () => _downloadTrack(track),
              ),
          ],
        ),
      ),
    );
  }

  void _playTrack(int index) async {
    final track = _artistTracks[index];
    
    if (!track.isDownloaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
              const SizedBox(width: 12),
              Expanded(child: Text('Loading ${track.title}...')),
            ],
          ),
          backgroundColor: AppTheme.cardBackground,
          duration: const Duration(seconds: 5),
        ),
      );
    }

    try {
      final player = AudioPlayerService.instance;
      await player.playTracks(_artistTracks, startIndex: index);
      
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerScreen()));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _playAll() {
    if (_artistTracks.isEmpty) return;
    _playTrack(0);
  }

  void _shufflePlay() {
    if (_artistTracks.isEmpty) return;
    final shuffled = List<Track>.from(_artistTracks)..shuffle();
    final player = AudioPlayerService.instance;
    player.playTracks(shuffled);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerScreen()));
  }

  void _downloadTrack(Track track) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Downloading ${track.title}...'),
        backgroundColor: AppTheme.primaryGreen,
        duration: const Duration(seconds: 2),
      ),
    );

    try {
      final downloadService = DownloadService.instance;
      await downloadService.downloadTrack(track);
      
      // Refresh the list to show download status
      if (mounted) {
        _loadArtistTracks();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _downloadAll() async {
    if (_artistTracks.isEmpty) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            const SizedBox(width: 12),
            Text('Downloading ${_artistTracks.length} songs...'),
          ],
        ),
        backgroundColor: AppTheme.primaryGreen,
        duration: const Duration(seconds: 3),
      ),
    );

    final downloadService = DownloadService.instance;
    for (final track in _artistTracks) {
      if (!track.isDownloaded) {
        await downloadService.downloadTrack(track);
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ All downloads started!'),
          backgroundColor: AppTheme.primaryGreen,
        ),
      );
      _loadArtistTracks();
    }
  }
}

