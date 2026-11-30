import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Owns the SQLite connection. Feature repositories (drafts, session cache)
/// receive this class and run their own queries.
class LocalDatabase {
  static const String _fileName = 'campusfix.db';
  static const int _version = 2;

  static const String draftsTable = 'drafts';
  static const String sessionTable = 'session';
  static const String geocodeCacheTable = 'geocode_cache';

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<void> init() async {
    await database;
  }

  Future<Database> _open() async {
    final String dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, _fileName),
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $draftsTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            student_id TEXT NOT NULL,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE $sessionTable (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await _createGeocodeCache(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createGeocodeCache(db);
      },
    );
  }

  Future<void> _createGeocodeCache(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $geocodeCacheTable (
        cache_key TEXT PRIMARY KEY,
        address TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
