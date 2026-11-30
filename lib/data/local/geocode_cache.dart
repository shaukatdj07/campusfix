import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'local_database.dart';

/// SQLite cache of reverse geocoding results. Failures never break the app:
/// a cache problem just means a network lookup happens instead.
class GeocodeCache {
  GeocodeCache(this._localDatabase);

  static const Duration _ttl = Duration(days: 30);

  final LocalDatabase _localDatabase;

  /// About 11 m precision, so nearby taps share one cached lookup.
  static String keyFor(double latitude, double longitude) =>
      '${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}';

  Future<String?> get(String key) async {
    try {
      final db = await _localDatabase.database;
      final rows = await db.query(
        LocalDatabase.geocodeCacheTable,
        where: 'cache_key = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      final created =
          DateTime.fromMillisecondsSinceEpoch(rows.first['created_at'] as int);
      if (DateTime.now().difference(created) > _ttl) return null;
      return rows.first['address'] as String;
    } catch (e) {
      debugPrint('Geocode cache read failed: $e');
      return null;
    }
  }

  Future<void> put(String key, String address) async {
    try {
      final db = await _localDatabase.database;
      await db.insert(
        LocalDatabase.geocodeCacheTable,
        {
          'cache_key': key,
          'address': address,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('Geocode cache write failed: $e');
    }
  }
}
