import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:app_links/app_links.dart';
import 'services/audio_player_service.dart';
import 'services/download_service.dart';
import 'services/database_service.dart';
import 'services/spotify_service.dart';
import 'services/expiration_service.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/library_screen.dart';
import 'widgets/mini_player.dart';
import 'utils/app_theme.dart';

void main() {
  // 1. CRITICAL: Initialize Flutter binding
  WidgetsFlutterBinding.ensureInitialized();
  
  // 2. Configure memory limits immediately (synchronous)
  _configureMemoryLimits();
  
  // 3. Start the app UI IMMEDIATELY - do not await anything!
  // This ensures the app always 'opens' even if services are slow.
  runApp(const MyApp());
  
  // 4. Initialize heavy services in background sequence
  _initializeServicesAsync();
}

/// Heavy initialization moved out of main() with a grace period
Future<void> _initializeServicesAsync() async {
  // Grace period: Wait 2 seconds for the UI to be fully ready and OS to stabilize
  // This is the "Secret Sauce" to prevent the app from hanging after force-quit
  await Future.delayed(const Duration(seconds: 2));
  
  print('🚀 Starting background service initialization after grace period...');
  
  // Initialize JustAudioBackground
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.personal.musicapp.music.channel.audio',
      androidNotificationChannelName: 'Audio playback',
      androidNotificationOngoing: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
    ).timeout(
      const Duration(seconds: 5),
      onTimeout: () => print('⚠️ JustAudioBackground init timeout'),
    );
    print('✅ JustAudioBackground initialized');
  } catch (e) {
    print('⚠️ JustAudioBackground init error: $e');
  }
  
  // Lazy initialize database in background
  try {
    // Only try to open the database if enough time has passed
    await DatabaseService.instance.database;
    print('✅ Background database init completed');
  } catch (e) {
    print('⚠️ Background database error: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Music',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme.copyWith(
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          },
        ),
      ),
      home: const MainScreen(),
    );
  }
}


class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  int _currentIndex = 0;
  late AppLinks _appLinks;

  @override
  void initState() {
    super.initState();
    // Register lifecycle observer
    WidgetsBinding.instance.addObserver(this);
    
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _currentIndex = _tabController.index;
      });
    });
    
    // Setup deep link handling for Spotify OAuth
    _appLinks = AppLinks();
    _initDeepLinks();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    print('📱 App lifecycle changed to: $state');
    
    if (state == AppLifecycleState.resumed) {
      // App came back to foreground - ensure audio session is active
      _reactivateAudioSession();
    } else if (state == AppLifecycleState.paused) {
      // App going to background - clear image cache to save memory
      PaintingBinding.instance.imageCache.clear();
      print('🧹 Cleared image cache on pause');
    }
  }
  
  Future<void> _reactivateAudioSession() async {
    try {
      // This helps maintain Now Playing integration when app comes back
      print('🔊 Reactivating audio session...');
      // The audio player service will handle this internally
    } catch (e) {
      print('⚠️ Audio session reactivation error: $e');
    }
  }

  Future<void> _initDeepLinks() async {
    // Handle initial link if app was opened via deep link
    final initialLink = await _appLinks.getInitialLink();
    if (initialLink != null) {
      _handleDeepLink(initialLink);
    }

    // Listen for incoming links while app is running
    _appLinks.uriLinkStream.listen((uri) {
      _handleDeepLink(uri);
    });
  }

  Future<void> _handleDeepLink(Uri uri) async {
    print('Deep link received: $uri');
    if (uri.scheme == 'tenxmusic' && uri.host == 'callback') {
      final success = await SpotifyService.handleCallback(uri);
      if (success && mounted) {
        _showImportDialog();
      }
    }
  }

  Future<void> _showImportDialog() async {
    final shouldImport = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text('✅ Logged in to Spotify!', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Would you like to import all your Liked Songs now?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
            child: const Text('Import Now', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );

    if (shouldImport == true && mounted) {
      _importLikedSongs();
    }
  }

  Future<void> _importLikedSongs() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fetching your Liked Songs from Spotify...'),
        backgroundColor: AppTheme.primaryGreen,
      ),
    );

    try {
      final likedSongs = await SpotifyService.getAllLikedSongs();
      
      if (likedSongs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No Liked Songs found.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final downloadService = DownloadService.instance;
      for (final track in likedSongs) {
        await DatabaseService.instance.insertTrack(track);
        await downloadService.downloadTrack(track);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Importing ${likedSongs.length} songs!'),
            backgroundColor: AppTheme.primaryGreen,
            duration: const Duration(seconds: 3),
          ),
        );
        // Go to Library tab
        _tabController.animateTo(2);
      }
    } catch (e) {
      print('Error importing: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  HomeScreen(),
                  SearchScreen(),
                  LibraryScreen(),
                ],
              ),
            ),
            
            // Mini Player
            ListenableBuilder(
              listenable: AudioPlayerService.instance,
              builder: (context, child) {
                final playerService = AudioPlayerService.instance;
                if (playerService.currentTrack != null) {
                  return const MiniPlayer();
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),

        
        bottomNavigationBar: ListenableBuilder(
          listenable: AudioPlayerService.instance,
          builder: (context, child) {
            final playerService = AudioPlayerService.instance;
            return Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    offset: const Offset(0, -2),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: (index) {
                  _tabController.animateTo(index);
                },
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.search),
                    label: 'Search',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.library_music),
                    label: 'Library',
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Configure memory limits to prevent app from being killed
void _configureMemoryLimits() {
  // Limit image cache size
  PaintingBinding.instance.imageCache.maximumSize = 50; // Max 50 images in memory
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 * 1024 * 1024; // 50 MB max
  
  // Enable automatic cleanup
  PaintingBinding.instance.imageCache.clear();
  
  print('✅ Memory limits configured: 50 images, 50MB max');
}
