import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'catalog_service.dart';

class DeviceLocation {
  const DeviceLocation({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Zero-dependency MethodChannel bridge for iOS MapKit nearby search and
/// LocalAuthentication (Face ID / passcode). Safely no-ops in tests/web.
class NativeBridge {
  NativeBridge._();

  static const MethodChannel _venueChannel =
      MethodChannel('com.hikuzawa.shobunote/nearby_venues');
  static const MethodChannel _bioChannel =
      MethodChannel('com.hikuzawa.shobunote/biometrics');

  static Future<DeviceLocation?> getCurrentLocation() async {
    if (kIsWeb) return null;
    try {
      final res =
          await _venueChannel.invokeMethod<dynamic>('getCurrentLocation');
      if (res is Map) {
        final lat = (res['latitude'] as num?)?.toDouble();
        final lng = (res['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          return DeviceLocation(latitude: lat, longitude: lng);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<NearbyVenueOption>> searchNearbyVenues({
    required String keyword,
    required double latitude,
    required double longitude,
    double radiusMeters = 5000,
  }) async {
    if (kIsWeb) return const [];
    try {
      final res = await _venueChannel.invokeMethod<dynamic>('searchNearby', {
        'keyword': keyword,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
      });
      if (res is! List) return const [];
      final out = <NearbyVenueOption>[];
      for (final item in res) {
        if (item is Map) {
          final name = (item['name'] as String? ?? '').trim();
          if (name.isEmpty) continue;
          final dist = (item['distanceKm'] as num?)?.toDouble();
          out.add(NearbyVenueOption(name: name, distanceKm: dist));
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  static Future<bool> canAuthenticate() async {
    if (kIsWeb) return false;
    try {
      final ok = await _bioChannel.invokeMethod<bool>('canAuthenticate');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate({required String reason}) async {
    if (kIsWeb) return true;
    try {
      final ok = await _bioChannel.invokeMethod<bool>('authenticate', {
        'reason': reason,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
