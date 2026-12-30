import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/default_catalog.dart';
import '../models/play_record.dart';

class NearbyVenueOption {
  const NearbyVenueOption({
    required this.name,
    this.distanceKm,
    this.isHistory = false,
    this.isOnline = false,
  });

  final String name;
  final double? distanceKm;
  final bool isHistory;
  final bool isOnline;
}

/// Manages factual bundled catalogs + optional zero-cost static JSON updates
/// hosted on GitHub Pages, seamlessly merged with the user's local history.
class CatalogService extends ChangeNotifier {
  CatalogService({http.Client? client}) : _client = client ?? http.Client();

  static const String catalogUrl =
      'https://hikuzawa.github.io/shobu-note-catalog.json';
  static const String _prefKeyCatalog = 'shobu_note_remote_catalog_v1';
  static const String _prefKeyUpdatedAt = 'shobu_note_catalog_updated_at';
  static const Duration _timeout = Duration(seconds: 6);

  final http.Client _client;

  List<MachineCatalogItem> _machines = List.of(DefaultCatalog.machines);
  List<ParticipantCatalogItem> _participants =
      List.of(DefaultCatalog.participants);
  String _catalogVersion = DefaultCatalog.catalogVersion;
  DateTime? _lastUpdatedAt;
  bool _refreshing = false;

  List<MachineCatalogItem> get machines => List.unmodifiable(_machines);
  List<ParticipantCatalogItem> get participants =>
      List.unmodifiable(_participants);
  String get catalogVersion => _catalogVersion;
  DateTime? get lastUpdatedAt => _lastUpdatedAt;
  bool get isRefreshing => _refreshing;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_prefKeyCatalog);
    if (cached != null && cached.isNotEmpty) {
      _applyCatalogJson(cached);
    }
    final ts = prefs.getString(_prefKeyUpdatedAt);
    if (ts != null) {
      _lastUpdatedAt = DateTime.tryParse(ts);
    }
    notifyListeners();
  }

  /// Fetches updated machine/participant catalog JSON if available.
  /// Returns true on success; silently preserves bundled/cached data on failure.
  Future<bool> refreshFromRemote() async {
    if (_refreshing) return false;
    _refreshing = true;
    notifyListeners();
    try {
      final res = await _client.get(Uri.parse(catalogUrl)).timeout(_timeout);
      if (res.statusCode != 200) return false;
      final body = utf8.decode(res.bodyBytes, allowMalformed: true);
      if (!_applyCatalogJson(body)) return false;
      final now = DateTime.now();
      _lastUpdatedAt = now;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyCatalog, body);
      await prefs.setString(_prefKeyUpdatedAt, now.toIso8601String());
      return true;
    } catch (_) {
      return false;
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  bool _applyCatalogJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;
      final version = decoded['version'] as String?;
      final rawMachines = decoded['machines'] as List<dynamic>?;
      final rawParticipants = decoded['participants'] as List<dynamic>?;

      if (rawMachines != null && rawMachines.isNotEmpty) {
        final merged = <String, MachineCatalogItem>{
          for (final m in DefaultCatalog.machines) '${m.category.key}:${m.name}': m,
        };
        for (final item in rawMachines) {
          if (item is Map<String, dynamic>) {
            final parsed = MachineCatalogItem.fromJson(item);
            if (parsed.name.isNotEmpty) {
              merged['${parsed.category.key}:${parsed.name}'] = parsed;
            }
          }
        }
        _machines = merged.values.toList();
      }
      if (rawParticipants != null && rawParticipants.isNotEmpty) {
        final merged = <String, ParticipantCatalogItem>{
          for (final p in DefaultCatalog.participants)
            '${p.category.key}:${p.name}': p,
        };
        for (final item in rawParticipants) {
          if (item is Map<String, dynamic>) {
            final parsed = ParticipantCatalogItem.fromJson(item);
            if (parsed.name.isNotEmpty) {
              merged['${parsed.category.key}:${parsed.name}'] = parsed;
            }
          }
        }
        _participants = merged.values.toList();
      }
      if (version != null && version.trim().isNotEmpty) {
        _catalogVersion = version.trim();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  List<String> suggestMachines({
    required GameCategory category,
    required String query,
    required List<String> historyMachines,
    int limit = 6,
  }) {
    final q = query.trim().toLowerCase();
    final seen = <String>{};
    final out = <String>[];

    void addIfMatches(String value, {String? searchTarget}) {
      final clean = value.trim();
      if (clean.isEmpty || !seen.add(clean.toLowerCase())) return;
      final hay = (searchTarget ?? clean).toLowerCase();
      if (q.isEmpty || hay.contains(q)) {
        out.add(clean);
      }
    }

    // Prioritize user's own history first
    for (final h in historyMachines) {
      addIfMatches(h);
      if (out.length >= limit) return out;
    }
    for (final item in _machines) {
      if (item.category != category) continue;
      addIfMatches(item.displayLabel, searchTarget: '${item.name} ${item.maker}');
      if (out.length >= limit) return out;
    }
    return out;
  }

  List<String> suggestParticipants({
    required GameCategory category,
    required String query,
    required List<String> historyParticipants,
    int limit = 6,
  }) {
    final q = query.trim().toLowerCase();
    final seen = <String>{};
    final out = <String>[];

    void addIfMatches(String value, {String? searchTarget}) {
      final clean = value.trim();
      if (clean.isEmpty || !seen.add(clean.toLowerCase())) return;
      final hay = (searchTarget ?? clean).toLowerCase();
      if (q.isEmpty || hay.contains(q)) {
        out.add(clean);
      }
    }

    for (final h in historyParticipants) {
      addIfMatches(h);
      if (out.length >= limit) return out;
    }
    for (final item in _participants) {
      if (item.category != category) continue;
      addIfMatches(
        item.displayLabel,
        searchTarget: '${item.name} ${item.subtitle}',
      );
      if (out.length >= limit) return out;
    }
    return out;
  }

  /// Returns public racing venues sorted by distance from [latitude]/[longitude]
  /// (or default order when coordinates are null).
  List<NearbyVenueOption> publicVenuesFor({
    required GameCategory category,
    double? latitude,
    double? longitude,
    int limit = 6,
  }) {
    final matching = DefaultCatalog.publicVenues
        .where((v) => v.category == category)
        .toList();
    if (matching.isEmpty) return const [];

    final physical = matching.where((v) => !v.isOnline).toList();
    final online = matching.where((v) => v.isOnline).toList();

    final options = <NearbyVenueOption>[];
    if (latitude != null && longitude != null) {
      final scored = [
        for (final v in physical)
          NearbyVenueOption(
            name: v.name,
            distanceKm: haversineKm(latitude, longitude, v.latitude, v.longitude),
          ),
      ]..sort((a, b) => (a.distanceKm ?? 9999).compareTo(b.distanceKm ?? 9999));
      options.addAll(scored.take(math.max<int>(1, limit - online.length)));
    } else {
      for (final v in physical.take(math.max<int>(1, limit - online.length))) {
        options.add(NearbyVenueOption(name: v.name));
      }
    }
    for (final v in online) {
      options.add(NearbyVenueOption(name: v.name, isOnline: true));
    }
    return options;
  }

  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return (r * c * 10).round() / 10.0;
  }

  static double _degToRad(double deg) => deg * math.pi / 180.0;
}
