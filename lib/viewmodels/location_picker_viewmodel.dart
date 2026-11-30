import 'package:flutter/foundation.dart';

import '../data/repositories/geocoding_repository.dart';
import '../models/picked_location.dart';

enum AddressStatus { idle, loading, found, unavailable }

class LocationPickerViewModel extends ChangeNotifier {
  LocationPickerViewModel(this._geocoder, {PickedLocation? initial}) {
    if (initial != null) {
      _latitude = initial.latitude;
      _longitude = initial.longitude;
      _address = initial.address;
      _addressStatus = initial.address == null
          ? AddressStatus.unavailable
          : AddressStatus.found;
    }
  }

  static const Duration _debounce = Duration(milliseconds: 500);

  final GeocodingRepository _geocoder;

  double? _latitude;
  double? _longitude;
  String? _address;
  AddressStatus _addressStatus = AddressStatus.idle;
  int _requestId = 0;
  bool _disposed = false;

  double? get latitude => _latitude;
  double? get longitude => _longitude;
  String? get address => _address;
  AddressStatus get addressStatus => _addressStatus;
  bool get hasPoint => _latitude != null && _longitude != null;

  PickedLocation? get result => hasPoint
      ? PickedLocation(
          latitude: _latitude!,
          longitude: _longitude!,
          address: _address,
        )
      : null;

  /// Drops the pin. Only the latest tap triggers an address lookup.
  Future<void> selectPoint(double latitude, double longitude) async {
    _latitude = latitude;
    _longitude = longitude;
    _address = null;
    _addressStatus = AddressStatus.loading;
    final id = ++_requestId;
    _notify();

    await Future<void>.delayed(_debounce);
    if (id != _requestId || _disposed) return;

    try {
      final address = await _geocoder.reverseGeocode(latitude, longitude);
      if (id != _requestId || _disposed) return;
      _address = address;
      _addressStatus =
          address == null ? AddressStatus.unavailable : AddressStatus.found;
    } on GeocodingException {
      if (id != _requestId || _disposed) return;
      _addressStatus = AddressStatus.unavailable;
    } catch (e) {
      debugPrint('Reverse geocoding failed: $e');
      if (id != _requestId || _disposed) return;
      _addressStatus = AddressStatus.unavailable;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
