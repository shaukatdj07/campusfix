import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/constants/app_config.dart';
import '../local/geocode_cache.dart';
import 'geocoding_repository.dart';

/// Nominatim reverse geocoding. Follows the usage policy: results are cached,
/// requests are at least 1 second apart, and a User-Agent identifies the app.
class NominatimGeocodingRepository implements GeocodingRepository {
  NominatimGeocodingRepository({
    required GeocodeCache cache,
    http.Client? client,
  })  : _cache = cache,
        _client = client ?? http.Client();

  // Slightly above 1 second to stay safely inside the limit.
  static const Duration _minInterval = Duration(milliseconds: 1100);
  static const Duration _timeout = Duration(seconds: 10);

  final GeocodeCache _cache;
  final http.Client _client;

  Future<void> _queue = Future<void>.value();
  DateTime? _lastRequest;

  @override
  Future<String?> reverseGeocode(double latitude, double longitude) async {
    final key = GeocodeCache.keyFor(latitude, longitude);
    final cached = await _cache.get(key);
    if (cached != null) return cached;

    await _waitForSlot();

    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': latitude.toStringAsFixed(6),
      'lon': longitude.toStringAsFixed(6),
      'zoom': '18',
    });

    try {
      final response = await _client.get(uri, headers: {
        'User-Agent': AppConfig.nominatimUserAgent,
        'Accept-Language': 'en',
      }).timeout(_timeout);

      if (response.statusCode == 429) {
        throw const GeocodingException('Address service is busy.');
      }
      if (response.statusCode != 200) {
        throw const GeocodingException('Address service is unavailable.');
      }

      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic> || json.containsKey('error')) {
        return null;
      }
      final name = json['display_name'];
      if (name is String && name.isNotEmpty) {
        await _cache.put(key, name);
        return name;
      }
      return null;
    } on GeocodingException {
      rethrow;
    } on TimeoutException {
      throw const GeocodingException('Address lookup timed out.');
    } on SocketException {
      throw const GeocodingException('No internet connection.');
    } on http.ClientException {
      throw const GeocodingException('No internet connection.');
    } on FormatException {
      throw const GeocodingException('Unexpected address response.');
    }
  }

  /// Serializes requests and spaces them at least [_minInterval] apart.
  Future<void> _waitForSlot() {
    final slot = _queue.then((_) async {
      final last = _lastRequest;
      if (last != null) {
        final wait = _minInterval - DateTime.now().difference(last);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
      }
      _lastRequest = DateTime.now();
    });
    _queue = slot;
    return slot;
  }
}
