import 'dart:convert';
import 'package:spotify/spotify.dart' as spotify_api;
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import '../models/track_model.dart';

class SpotifyService {
  static spotify_api.SpotifyApi? _spotify;
  static DateTime? _tokenExpiry;

  // Spotify API credentials
  static const String _clientId = '78a01488356d4eaeac0ca6ea29d682b7';
  static const String _clientSecret = 'ad3c75dd6bc54b8fabb8458410864f83';
  static const String _redirectUri = 'tenxmusic://callback';
  
  // OAuth tokens
  static String? _accessToken;
  static String? _refreshToken;
  static bool _isLoggedIn = false;

  static bool get isLoggedIn => _isLoggedIn;
  static String? get accessToken => _accessToken;

  static Future<spotify_api.SpotifyApi> _getSpotify() async {
    // Check if token needs refresh
    if (_spotify == null || 
        _tokenExpiry == null || 
        DateTime.now().isAfter(_tokenExpiry!)) {
      final credentials = spotify_api.SpotifyApiCredentials(_clientId, _clientSecret);
      _spotify = spotify_api.SpotifyApi(credentials);
      // Tokens typically expire after 1 hour
      _tokenExpiry = DateTime.now().add(const Duration(minutes: 55));
    }
    return _spotify!;
  }

  // OAuth Login - opens Spotify login page
  static Future<void> login() async {
    final scopes = [
      'user-library-read',
      'user-read-private',
      'playlist-read-private',
      'playlist-read-collaborative',
    ].join(' ');

    final authUrl = Uri.https('accounts.spotify.com', '/authorize', {
      'client_id': _clientId,
      'response_type': 'code',
      'redirect_uri': _redirectUri,
      'scope': scopes,
      'show_dialog': 'true', // Force login screen
    });

    print('Opening Spotify auth URL: $authUrl');
    
    if (await canLaunchUrl(authUrl)) {
      await launchUrl(authUrl, mode: LaunchMode.externalApplication);
    } else {
      print('Cannot launch URL: $authUrl');
    }
  }


  // Handle OAuth callback
  static Future<bool> handleCallback(Uri uri) async {
    final code = uri.queryParameters['code'];
    if (code == null) return false;

    try {
      final response = await http.post(
        Uri.parse('https://accounts.spotify.com/api/token'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Basic ${base64Encode(utf8.encode('$_clientId:$_clientSecret'))}',
        },
        body: {
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': _redirectUri,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _accessToken = data['access_token'];
        _refreshToken = data['refresh_token'];
        _isLoggedIn = true;
        _tokenExpiry = DateTime.now().add(Duration(seconds: data['expires_in']));
        return true;
      }
    } catch (e) {
      print('OAuth callback error: $e');
    }
    return false;
  }

  // Get user's Liked Songs
  static Future<List<Track>> getLikedSongs({int limit = 50, int offset = 0}) async {
    if (!_isLoggedIn || _accessToken == null) {
      print('Not logged in');
      return [];
    }

    try {
      final response = await http.get(
        Uri.parse('https://api.spotify.com/v1/me/tracks?limit=$limit&offset=$offset'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List;
        final total = data['total'];
        
        print('📚 Liked Songs API Response: Found $total total liked songs, fetching ${items.length} songs at offset $offset');
        
        final tracks = items.map((item) {
          final track = item['track'];
          final trackName = track['name'] ?? 'Unknown';
          final artistName = (track['artists'] as List?)?.isNotEmpty == true
              ? (track['artists'] as List).map((a) => a['name']).join(', ')
              : 'Unknown Artist';
          
          print('  🎵 Liked Song: $trackName by $artistName');
          
          return Track(
            id: track['id'] ?? '',
            title: trackName,
            artist: artistName,
            album: track['album']?['name'] ?? 'Unknown Album',
            artworkUrl: (track['album']?['images'] as List?)?.isNotEmpty == true
                ? track['album']['images'][0]['url']
                : null,
            duration: track['duration_ms'] != null
                ? track['duration_ms'] ~/ 1000
                : null,
            spotifyId: track['id'],
          );
        }).toList();
        
        return tracks;
      } else if (response.statusCode == 401) {
        // Token expired, try to refresh
        await _refreshAccessToken();
        return getLikedSongs(limit: limit, offset: offset);
      }
    } catch (e) {
      print('Error getting liked songs: $e');
    }
    return [];
  }

  // Get ALL liked songs (paginated)
  static Future<List<Track>> getAllLikedSongs() async {
    final allTracks = <Track>[];
    int offset = 0;
    const limit = 50;
    
    while (true) {
      final tracks = await getLikedSongs(limit: limit, offset: offset);
      if (tracks.isEmpty) break;
      allTracks.addAll(tracks);
      offset += limit;
      
      // Safety limit
      if (offset > 2000) break;
    }
    
    return allTracks;
  }

  // Refresh access token
  static Future<void> _refreshAccessToken() async {
    if (_refreshToken == null) return;

    try {
      final response = await http.post(
        Uri.parse('https://accounts.spotify.com/api/token'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Basic ${base64Encode(utf8.encode('$_clientId:$_clientSecret'))}',
        },
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': _refreshToken,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _accessToken = data['access_token'];
        _tokenExpiry = DateTime.now().add(Duration(seconds: data['expires_in']));
      }
    } catch (e) {
      print('Error refreshing token: $e');
    }
  }

  // Logout
  static void logout() {
    _accessToken = null;
    _refreshToken = null;
    _isLoggedIn = false;
  }

  // Search for tracks
  static Future<List<Track>> searchTracks(String query, {int limit = 20}) async {
    try {
      final spotify = await _getSpotify();
      final results = await spotify.search
          .get(query, types: [spotify_api.SearchType.track])
          .first(limit);

      final tracks = <Track>[];
      for (var page in results) {
        for (var item in page.items!) {
          if (item is spotify_api.TrackSimple) {
            tracks.add(_trackFromSpotify(item));
          }
        }
      }
      return tracks;
    } catch (e) {
      print('Error searching tracks: $e');
      return [];
    }
  }

  // Get track by ID
  static Future<Track?> getTrack(String trackId) async {
    try {
      final spotify = await _getSpotify();
      final track = await spotify.tracks.get(trackId);
      return _trackFromSpotify(track);
    } catch (e) {
      print('Error getting track: $e');
      return null;
    }
  }

  // Get featured playlists (simplified to avoid API compatibility issues)
  static Future<List<Map<String, dynamic>>> getFeaturedPlaylists({int limit = 10}) async {
    // Return dummy data for UI demonstration
    return [
      {
        'id': '1',
        'name': "Today's Top Hits",
        'imageUrl': 'https://picsum.photos/seed/top1/400/400',
      },
      {
        'id': '2',
        'name': 'RapCaviar',
        'imageUrl': 'https://picsum.photos/seed/rapcaviar/400/400',
      },
      {
        'id': '3',
        'name': 'All Out 2010s',
        'imageUrl': 'https://picsum.photos/seed/2010s/400/400',
      },
      {
        'id': '4',
        'name': 'Rock Classics',
        'imageUrl': 'https://picsum.photos/seed/rock/400/400',
      },
      {
        'id': '5',
        'name': 'Mega Hit Mix',
        'imageUrl': 'https://picsum.photos/seed/mega/400/400',
      },
      {
        'id': '6',
        'name': 'Chill Hits',
        'imageUrl': 'https://picsum.photos/seed/chill/400/400',
      },
    ];
  }

  // Get playlist tracks (simplified - return empty for now to avoid API issues)
  static Future<List<Track>> getPlaylistTracks(String playlistId, {int limit = 50}) async {
    try {
      // Simplified implementation - you can enhance this later with proper Spotify API calls
      return [];
    } catch (e) {
      print('Error getting playlist tracks: $e');
      return [];
    }
  }

  // Get recommendations based on track
  static Future<List<Track>> getRecommendations(String trackId, {int limit = 20}) async {
    try {
      final spotify = await _getSpotify();
      final recommendations = await spotify.recommendations.get(
        seedTracks: [trackId],
        limit: limit,
      );

      return recommendations.tracks!
          .map((track) => _trackFromSpotify(track))
          .toList();
    } catch (e) {
      print('Error getting recommendations: $e');
      return [];
    }
  }

  // Search for albums
  static Future<List<Map<String, dynamic>>> searchAlbums(String query, {int limit = 20}) async {
    try {
      final spotify = await _getSpotify();
      final results = await spotify.search
          .get(query, types: [spotify_api.SearchType.album])
          .first(limit);

      final albums = <Map<String, dynamic>>[];
      for (var page in results) {
        for (var item in page.items!) {
          if (item is spotify_api.AlbumSimple) {
            albums.add({
              'id': item.id,
              'name': item.name,
              'artist': item.artists?.isNotEmpty == true
                  ? item.artists!.first.name
                  : 'Unknown',
              'imageUrl': item.images?.isNotEmpty == true
                  ? item.images!.first.url
                  : null,
              'releaseDate': item.releaseDate,
            });
          }
        }
      }
      return albums;
    } catch (e) {
      print('Error searching albums: $e');
      return [];
    }
  }

  // Helper method to convert Spotify track to our Track model
  static Track _trackFromSpotify(dynamic spotifyTrack) {
    return Track(
      id: spotifyTrack.id ?? '',
      title: spotifyTrack.name ?? 'Unknown',
      artist: spotifyTrack.artists?.isNotEmpty == true
          ? spotifyTrack.artists!.map((a) => a.name).join(', ')
          : 'Unknown Artist',
      album: spotifyTrack.album?.name ?? 'Unknown Album',
      artworkUrl: spotifyTrack.album?.images?.isNotEmpty == true
          ? spotifyTrack.album!.images!.first.url
          : null,
      duration: spotifyTrack.durationMs != null
          ? spotifyTrack.durationMs! ~/ 1000
          : null,
      spotifyId: spotifyTrack.id,
    );
  }

  // Check if credentials are configured
  static bool get isConfigured {
    return _clientId.isNotEmpty && _clientSecret.isNotEmpty;
  }
}
