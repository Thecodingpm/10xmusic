import 'player_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../services/download_service.dart';
import '../services/audio_player_service.dart';
import '../services/spotify_service.dart';
import '../services/backup_service.dart';
import '../models/track_model.dart';
import '../widgets/track_list_item.dart';
import '../utils/app_theme.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({Key? key}) : super(key: key);

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<Track> _downloadedTracks = [];
  bool _isLoading = true;
  bool _isImporting = false;
  bool _isBackingUp = false;
  String _selectedFilter = 'All'; // All, Playlists, Artists, Albums

  @override
  void initState() {
    super.initState();
    // Defer loading until after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadDownloads();
      }
    });
  }

  Future<void> _loadDownloads() async {
    setState(() => _isLoading = true);
    
    final tracks = await DatabaseService.instance.getDownloadedTracks();
    
    if (mounted) {
      setState(() {
        _downloadedTracks = tracks;
        _isLoading = false;
      });
    }
  }

  Future<void> _backupSongs() async {
    setState(() => _isBackingUp = true);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Backing up songs to Files app...'),
        backgroundColor: AppTheme.primaryGreen,
      ),
    );

    final backupService = BackupService();
    final result = await backupService.backupToFiles();

    setState(() => _isBackingUp = false);

    if (mounted && result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result),
          backgroundColor: result.contains('Backed up') ? AppTheme.primaryGreen : Colors.orange,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }


  Future<void> _importLikedSongs() async {
    setState(() => _isImporting = true);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fetching your Liked Songs from Spotify...'),
        backgroundColor: AppTheme.primaryGreen,
      ),
    );

    try {
      final likedSongs = await SpotifyService.getAllLikedSongs();
      
      if (likedSongs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No Liked Songs found or not logged in.'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isImporting = false);
        return;
      }

      // Save tracks to database and start downloads
      final downloadService = DownloadService.instance;
      for (final track in likedSongs) {
        await DatabaseService.instance.insertTrack(track);
        await downloadService.downloadTrack(track);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Importing ${likedSongs.length} songs! Check downloads.'),
          backgroundColor: AppTheme.primaryGreen,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      print('Error importing liked songs: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => _isImporting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.purple,
              radius: 16,
              child: const Text('A', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            const Text('Your Library'),
          ],
        ),
        actions: [
          // Backup button
          IconButton(
            onPressed: _isBackingUp ? null : _backupSongs,
            icon: _isBackingUp
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.cloud_upload_outlined, color: Colors.white, size: 22),
            tooltip: 'Backup to Files',
          ),
          
          // Spotify Login/Import Button
          if (!SpotifyService.isLoggedIn)
            TextButton.icon(
              onPressed: () => SpotifyService.login(),
              icon: const Icon(Icons.login, color: AppTheme.primaryGreen, size: 18),
              label: const Text('Login', style: TextStyle(color: AppTheme.primaryGreen)),
            )
          else ...[
            // Logout button
            IconButton(
              onPressed: () {
                SpotifyService.logout();
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Logged out. Tap Login to sign in with a different account.'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
              icon: const Icon(Icons.logout, color: Colors.red, size: 20),
              tooltip: 'Logout',
            ),
            // Import button
            TextButton.icon(
              onPressed: _isImporting ? null : _importLikedSongs,
              icon: _isImporting 
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryGreen))
                : const Icon(Icons.favorite, color: AppTheme.primaryGreen, size: 18),
              label: Text(
                _isImporting ? 'Importing...' : 'Import',
                style: const TextStyle(color: AppTheme.primaryGreen),
              ),
            ),
          ],
        ],
      ),

      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip('Playlists'),
                const SizedBox(width: 8),
                _buildFilterChip('Artists'),
                const SizedBox(width: 8),
                _buildFilterChip('Albums'),
                const SizedBox(width: 8),
                _buildFilterChip('Podcasts & Shows'),
              ],
            ),
          ),

          const Divider(height: 1, color: AppTheme.dividerColor),

          // Sort & View Options
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.sort, size: 16, color: AppTheme.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      'Recents',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                const Icon(Icons.grid_view, size: 16, color: AppTheme.textSecondary),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen))
                : _downloadedTracks.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadDownloads,
                        color: AppTheme.primaryGreen,
                        backgroundColor: AppTheme.cardBackground,
                        child: ListView.builder(
                          itemCount: _downloadedTracks.length + 1, // +1 for "Liked Songs" header
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return _buildLikedSongsTile();
                            }
                            return TrackListItem(
                              track: _downloadedTracks[index - 1],
                              showDownloadButton: true,
                              onTap: () {
                                final playerService = AudioPlayerService.instance;
                                playerService.playTracks(_downloadedTracks, startIndex: index - 1);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const PlayerScreen(),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? AppTheme.primaryGreen : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? AppTheme.primaryGreen : AppTheme.dividerColor,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.black : AppTheme.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildLikedSongsTile() {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF450AF5), Color(0xFFC4EFD9)],
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Center(
          child: Icon(Icons.favorite, color: Colors.white, size: 24),
        ),
      ),
      title: const Text(
        'Liked Songs',
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      ),
      subtitle: Row(
        children: [
          Transform.rotate(
            angle: 0.7,
            child: const Icon(Icons.push_pin, size: 12, color: AppTheme.primaryGreen),
          ),
          const SizedBox(width: 4),
          Text(
            '${_downloadedTracks.length} songs',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ],
      ),
      onTap: () {
        // Navigate to a detail view of liked songs if needed
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Your Library is empty',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Download songs to listen offline',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => DefaultTabController.of(context).animateTo(1),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text('Explore Music'),
          ),
        ],
      ),
    );
  }
}
