import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/track_model.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    // Check if existing connection is valid
    if (_database != null) {
      try {
        // Quick health check with timeout
        await _database!.rawQuery('SELECT 1').timeout(
          const Duration(milliseconds: 500),
          onTimeout: () => throw Exception('Database health check timeout'),
        );
        return _database!;
      } catch (e) {
        print('⚠️ Database connection invalid, reinitializing: $e');
        // Close and reset invalid connection
        try {
          await _database!.close().timeout(const Duration(milliseconds: 500));
        } catch (_) {}
        _database = null;
      }
    }

    // Initialize database with retry logic
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        print('📦 Initializing database (attempt $attempt)...');
        _database = await _initDatabase().timeout(
          const Duration(seconds: 5),
          onTimeout: () => throw Exception('Database init timeout'),
        );
        print('✅ Database initialized successfully');
        return _database!;
      } catch (e) {
        print('❌ Database init attempt $attempt failed: $e');
        
        if (attempt < 3) {
          // Wait before retry (exponential backoff)
          await Future.delayed(Duration(milliseconds: 200 * attempt));
        } else {
          // Last attempt failed
          print('❌ All database init attempts failed');
          rethrow;
        }
      }
    }

    // This should never be reached, but satisfies static analysis
    throw Exception('Failed to initialize database after 3 attempts');
  }

  Future<Database> _initDatabase() async {
    try {
      final directory = await getApplicationSupportDirectory();
      final path = join(directory.path, 'music.db');
      
      print('📂 Database path: $path');
      
      return await openDatabase(
        path,
        version: 1,
        onCreate: _createDB, // Renamed to _onCreate in the instruction, but the original _createDB is still used. I will keep _createDB as it is the existing method name.
        onOpen: (db) async {
          print('✅ Database opened successfully');
        },
      );
    } catch (e) {
      print('❌ Database initialization error: $e');
      rethrow;
    }
  }

  Future<void> _createDB(Database db, int version) async {
    // Tracks table
    await db.execute('''
      CREATE TABLE tracks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        album TEXT NOT NULL,
        artworkUrl TEXT,
        duration INTEGER,
        spotifyId TEXT,
        youtubeId TEXT,
        isDownloaded INTEGER NOT NULL DEFAULT 0,
        localPath TEXT,
        downloadedAt TEXT
      )
    ''');

    // Playlists table
    await db.execute('''
      CREATE TABLE playlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    // Playlist tracks junction table
    await db.execute('''
      CREATE TABLE playlist_tracks (
        playlistId TEXT NOT NULL,
        trackId TEXT NOT NULL,
        position INTEGER NOT NULL,
        addedAt TEXT NOT NULL,
        PRIMARY KEY (playlistId, trackId),
        FOREIGN KEY (playlistId) REFERENCES playlists (id) ON DELETE CASCADE,
        FOREIGN KEY (trackId) REFERENCES tracks (id) ON DELETE CASCADE
      )
    ''');

    // Recently played table
    await db.execute('''
      CREATE TABLE recently_played (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trackId TEXT NOT NULL,
        playedAt TEXT NOT NULL,
        FOREIGN KEY (trackId) REFERENCES tracks (id) ON DELETE CASCADE
      )
    ''');

    // Favorites table
    await db.execute('''
      CREATE TABLE favorites (
        trackId TEXT PRIMARY KEY,
        addedAt TEXT NOT NULL,
        FOREIGN KEY (trackId) REFERENCES tracks (id) ON DELETE CASCADE
      )
    ''');
  }

  // Track operations
  Future<void> insertTrack(Track track) async {
    final db = await database;
    await db.insert(
      'tracks',
      track.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Track?> getTrack(String id) async {
    final db = await database;
    final maps = await db.query(
      'tracks',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isEmpty) return null;
    return Track.fromMap(maps.first);
  }

  Future<List<Track>> getAllTracks() async {
    final db = await database;
    final maps = await db.query('tracks', orderBy: 'title ASC');
    return maps.map((map) => Track.fromMap(map)).toList();
  }

  Future<List<Track>> getDownloadedTracks() async {
    final db = await database;
    final maps = await db.query(
      'tracks',
      where: 'isDownloaded = ?',
      whereArgs: [1],
      orderBy: 'downloadedAt DESC',
    );
    return maps.map((map) => Track.fromMap(map)).toList();
  }

  Future<void> updateTrack(Track track) async {
    final db = await database;
    await db.update(
      'tracks',
      track.toMap(),
      where: 'id = ?',
      whereArgs: [track.id],
    );
  }

  Future<void> deleteTrack(String id) async {
    final db = await database;
    await db.delete(
      'tracks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Recently played operations
  Future<void> addToRecentlyPlayed(String trackId) async {
    final db = await database;
    await db.insert('recently_played', {
      'trackId': trackId,
      'playedAt': DateTime.now().toIso8601String(),
    });

    // Keep only last 50 entries
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM recently_played'),
    );
    if (count != null && count > 50) {
      await db.rawDelete('''
        DELETE FROM recently_played 
        WHERE id IN (
          SELECT id FROM recently_played 
          ORDER BY playedAt ASC 
          LIMIT ${count - 50}
        )
      ''');
    }
  }

  Future<List<Track>> getRecentlyPlayed({int limit = 20}) async {
    final db = await database;
    // Only return downloaded tracks that were recently played
    final maps = await db.rawQuery('''
      SELECT DISTINCT t.* FROM tracks t
      INNER JOIN recently_played r ON t.id = r.trackId
      WHERE t.isDownloaded = 1
      ORDER BY r.playedAt DESC
      LIMIT ?
    ''', [limit]);
    return maps.map((map) => Track.fromMap(map)).toList();
  }


  // Favorites operations
  Future<void> addToFavorites(String trackId) async {
    final db = await database;
    await db.insert(
      'favorites',
      {
        'trackId': trackId,
        'addedAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeFromFavorites(String trackId) async {
    final db = await database;
    await db.delete(
      'favorites',
      where: 'trackId = ?',
      whereArgs: [trackId],
    );
  }

  Future<bool> isFavorite(String trackId) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM favorites WHERE trackId = ?',
        [trackId],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<List<Track>> getFavorites() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT t.* FROM tracks t
      INNER JOIN favorites f ON t.id = f.trackId
      ORDER BY f.addedAt DESC
    ''');
    return maps.map((map) => Track.fromMap(map)).toList();
  }

  // Search tracks
  Future<List<Track>> searchTracks(String query) async {
    final db = await database;
    final maps = await db.query(
      'tracks',
      where: 'title LIKE ? OR artist LIKE ? OR album LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'title ASC',
    );
    return maps.map((map) => Track.fromMap(map)).toList();
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
