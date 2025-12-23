import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/spotify_service.dart';
import '../services/database_service.dart';
import '../services/download_service.dart';
import '../services/audio_player_service.dart';
import '../models/track_model.dart';
import '../widgets/track_list_item.dart';
import '../utils/app_theme.dart';
import 'player_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  List<Track> _searchResults = [];
  bool _isSearching = false;
  bool _hasSearched = false;
  Timer? _debounce;

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Pop', 'color': const Color(0xFF8B5CF6), 'icon': Icons.music_note},
    {'name': 'Rock', 'color': const Color(0xFFEF4444), 'icon': Icons.audiotrack},
    {'name': 'Hip-Hop', 'color': const Color(0xFFF59E0B), 'icon': Icons.headphones},
    {'name': 'Electronic', 'color': const Color(0xFF06B6D4), 'icon': Icons.spoke},
    {'name': 'R&B', 'color': const Color(0xFFEC4899), 'icon': Icons.favorite},
    {'name': 'Indie', 'color': const Color(0xFF10B981), 'icon': Icons.album},
    {'name': 'Workout', 'color': const Color(0xFF84CC16), 'icon': Icons.fitness_center},
    {'name': 'Chill', 'color': const Color(0xFF6366F1), 'icon': Icons.spa},
    {'name': 'Focus', 'color': const Color(0xFF14B8A6), 'icon': Icons.self_improvement},
    {'name': 'Sleep', 'color': const Color(0xFF475569), 'icon': Icons.bedtime},
    {'name': 'Party', 'color': const Color(0xFFF43F5E), 'icon': Icons.celebration},
    {'name': 'Romance', 'color': const Color(0xFFDB2777), 'icon': Icons.favorite_border},
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    setState(() {});

    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
        _isSearching = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 500), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) return;

    setState(() {
      _isSearching = true;
      _hasSearched = true;
    });

    try {
      if (!SpotifyService.isConfigured) {
        throw Exception('Spotify API not configured');
      }

      final results = await SpotifyService.searchTracks(query, limit: 25);
      
      for (final track in results) {
        await DatabaseService.instance.insertTrack(track);
      }

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (e) {
      print('Search error: $e');
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _downloadAll() async {
    if (_searchResults.isEmpty) return;

    final downloadService = DownloadService.instance;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Text('Downloading ${_searchResults.length} songs...'),
          ],
        ),
        backgroundColor: AppTheme.primaryGreen,
        duration: const Duration(seconds: 3),
      ),
    );

    for (final track in _searchResults) {
      await downloadService.downloadTrack(track);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ All downloads started! Check Library.'),
          backgroundColor: AppTheme.primaryGreen,
        ),
      );
    }
  }

  void _searchCategory(String category) {
    _searchController.text = category;
    _performSearch(category);
    _searchFocus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTheme.primaryGreen.withOpacity(0.15),
                    Colors.transparent,
                  ],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  const Text(
                    'Search',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Search Bar - Modern Design
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _searchFocus.hasFocus 
                            ? AppTheme.primaryGreen 
                            : Colors.transparent,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocus,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Songs, artists, or albums',
                        hintStyle: TextStyle(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                        prefixIcon: Container(
                          padding: const EdgeInsets.all(12),
                          child: Icon(
                            Icons.search_rounded,
                            color: _searchFocus.hasFocus 
                                ? AppTheme.primaryGreen 
                                : AppTheme.textSecondary,
                            size: 26,
                          ),
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.textSecondary.withOpacity(0.3),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, color: Colors.white, size: 16),
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  _onSearchChanged('');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 0),
                      ),
                      onSubmitted: _performSearch,
                      onChanged: _onSearchChanged,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.primaryGreen),
            const SizedBox(height: 16),
            Text(
              'Searching...',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    if (_hasSearched) {
      if (_searchResults.isEmpty) {
        return _buildEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No results found',
          subtitle: 'Try different keywords or check spelling',
        );
      }
      return _buildSearchResults();
    }

    // Show browse categories
    return _buildBrowseSection();
  }

  Widget _buildSearchResults() {
    return Column(
      children: [
        // Results header with download all
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground.withOpacity(0.5),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_searchResults.length} songs',
                  style: const TextStyle(
                    color: AppTheme.primaryGreen,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              const Spacer(),
              // Play All
              TextButton.icon(
                onPressed: () {
                  final player = AudioPlayerService.instance;
                  player.playTracks(_searchResults);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerScreen()));
                },
                icon: const Icon(Icons.play_circle_filled, size: 20),
                label: const Text('Play All'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
              const SizedBox(width: 8),
              // Download All
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryGreen, AppTheme.primaryGreen.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: TextButton.icon(
                  onPressed: _downloadAll,
                  icon: const Icon(Icons.download_rounded, size: 18, color: Colors.black),
                  label: const Text('Download All', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Results list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: _searchResults.length,
            itemBuilder: (context, index) => TrackListItem(
              track: _searchResults[index],
              onTap: () {
                final player = AudioPlayerService.instance;
                player.playTracks(_searchResults, startIndex: index);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerScreen()));
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBrowseSection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recent searches (if any)
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Text(
              'Browse Categories',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          // Category Grid
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.8,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                return GestureDetector(
                  onTap: () => _searchCategory(category['name']),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          category['color'],
                          (category['color'] as Color).withOpacity(0.6),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: (category['color'] as Color).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Icon in background
                        Positioned(
                          right: -10,
                          bottom: -10,
                          child: Icon(
                            category['icon'],
                            size: 64,
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        // Text
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            category['name'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                Shadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Trending section
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Text(
              'Popular Searches',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          // Popular search chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildSearchChip('Arijit Singh'),
                _buildSearchChip('The Weeknd'),
                _buildSearchChip('Taylor Swift'),
                _buildSearchChip('Dua Lipa'),
                _buildSearchChip('Ed Sheeran'),
                _buildSearchChip('BTS'),
                _buildSearchChip('Drake'),
                _buildSearchChip('Billie Eilish'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchChip(String label) {
    return GestureDetector(
      onTap: () => _searchCategory(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.surfaceColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.trending_up, size: 16, color: AppTheme.textSecondary),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
