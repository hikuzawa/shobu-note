import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/play_record.dart';

enum AnalyticsPeriod { month, year, all }

class CategorySummary {
  const CategorySummary({
    required this.category,
    required this.sessions,
    required this.wins,
    required this.invest,
    required this.returnAmount,
    required this.durationMinutes,
  });

  final GameCategory category;
  final int sessions;
  final int wins;
  final int invest;
  final int returnAmount;
  final int durationMinutes;

  int get netProfit => returnAmount - invest;
  double? get recoveryRate =>
      invest > 0 ? (returnAmount / invest) * 100.0 : null;
  double get winRate => sessions > 0 ? (wins / sessions) * 100.0 : 0.0;
}

class NamedSummary {
  const NamedSummary({
    required this.name,
    required this.sessions,
    required this.wins,
    required this.netProfit,
  });

  final String name;
  final int sessions;
  final int wins;
  final int netProfit;

  double get winRate => sessions > 0 ? (wins / sessions) * 100.0 : 0.0;
}

class TrendPoint {
  const TrendPoint({required this.date, required this.cumulativeNet});

  final DateTime date;
  final int cumulativeNet;
}

/// Complete local-first store for Shobu Note / PlayLedger.
class RecordStore extends ChangeNotifier {
  static const String _prefRecords = 'shobu_note_records_v1';
  static const String _prefTheme = 'shobu_note_theme_mode';
  static const String _prefLocale = 'shobu_note_locale';
  static const String _prefCurrency = 'shobu_note_currency';
  static const String _prefBudget = 'shobu_note_monthly_budget';
  static const String _prefFaceId = 'shobu_note_face_id_lock';
  static const String _prefCategories = 'shobu_note_visible_categories';

  List<PlayRecord> _records = [];
  AppThemePreference _themePreference = AppThemePreference.system;
  String _localeCode = 'auto'; // 'auto' | 'ja' | 'en'
  String _defaultCurrency = 'JPY';
  int _monthlyBudget = 50000;
  bool _faceIdEnabled = false;
  List<GameCategory>? _customVisibleCategories;
  bool _loaded = false;

  List<PlayRecord> get records => List.unmodifiable(_records);
  AppThemePreference get themePreference => _themePreference;
  String get localeCode => _localeCode;
  String get defaultCurrency => _defaultCurrency;
  int get monthlyBudget => _monthlyBudget;
  bool get faceIdEnabled => _faceIdEnabled;
  bool get isLoaded => _loaded;

  ThemeMode get themeMode => switch (_themePreference) {
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.dark => ThemeMode.dark,
        AppThemePreference.system => ThemeMode.system,
      };

  Locale? get locale => switch (_localeCode) {
        'ja' => const Locale('ja'),
        'en' => const Locale('en'),
        _ => null,
      };

  List<GameCategory> visibleCategories({required bool isEnglish}) {
    final custom = _customVisibleCategories;
    if (custom != null && custom.isNotEmpty) {
      return List.unmodifiable(custom);
    }
    return GameCategoryX.defaultVisible(isEnglish: isEnglish);
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefRecords);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _records = [
          for (final item in decoded)
            if (item is Map<String, dynamic>) PlayRecord.fromJson(item),
        ]..sort((a, b) => b.date.compareTo(a.date));
      } catch (_) {
        _records = [];
      }
    }

    final themeRaw = prefs.getString(_prefTheme);
    _themePreference = AppThemePreference.values.firstWhere(
      (e) => e.name == themeRaw,
      orElse: () => AppThemePreference.system,
    );
    _localeCode = prefs.getString(_prefLocale) ?? 'auto';
    _defaultCurrency = prefs.getString(_prefCurrency) ?? 'JPY';
    _monthlyBudget = prefs.getInt(_prefBudget) ?? 50000;
    _faceIdEnabled = prefs.getBool(_prefFaceId) ?? false;

    final catRaw = prefs.getStringList(_prefCategories);
    if (catRaw != null && catRaw.isNotEmpty) {
      _customVisibleCategories = [
        for (final key in catRaw) GameCategoryX.fromKey(key),
      ];
    }

    _loaded = true;
    notifyListeners();
  }

  Future<void> addOrUpdateRecord(PlayRecord record) async {
    final idx = _records.indexWhere((r) => r.id == record.id);
    if (idx >= 0) {
      _records[idx] = record;
    } else {
      _records.add(record);
    }
    _records.sort((a, b) => b.date.compareTo(a.date));
    await _saveRecords();
    notifyListeners();
  }

  Future<void> deleteRecord(String id) async {
    _records.removeWhere((r) => r.id == id);
    await _saveRecords();
    notifyListeners();
  }

  Future<int> importRecords(List<PlayRecord> incoming) async {
    final existingIds = _records.map((r) => r.id).toSet();
    var added = 0;
    for (final rec in incoming) {
      if (rec.id.isNotEmpty && existingIds.contains(rec.id)) continue;
      final effective = rec.id.isEmpty
          ? rec.copyWith(
              id: 'imp-${DateTime.now().microsecondsSinceEpoch}-$added',
            )
          : rec;
      _records.add(effective);
      existingIds.add(effective.id);
      added++;
    }
    if (added > 0) {
      _records.sort((a, b) => b.date.compareTo(a.date));
      await _saveRecords();
      notifyListeners();
    }
    return added;
  }

  Future<void> setThemePreference(AppThemePreference value) async {
    _themePreference = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTheme, value.name);
    notifyListeners();
  }

  Future<void> setLocaleCode(String code) async {
    _localeCode = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefLocale, code);
    notifyListeners();
  }

  Future<void> setDefaultCurrency(String currency) async {
    _defaultCurrency = currency;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefCurrency, currency);
    notifyListeners();
  }

  Future<void> setMonthlyBudget(int yen) async {
    _monthlyBudget = yen < 0 ? 0 : yen;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefBudget, _monthlyBudget);
    notifyListeners();
  }

  Future<void> setFaceIdEnabled(bool enabled) async {
    _faceIdEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefFaceId, enabled);
    notifyListeners();
  }

  Future<void> setVisibleCategories(List<GameCategory> categories) async {
    if (categories.isEmpty) return;
    _customVisibleCategories = List.of(categories);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _prefCategories,
      [for (final c in categories) c.key],
    );
    notifyListeners();
  }

  Future<void> _saveRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode([for (final r in _records) r.toJson()]);
    await prefs.setString(_prefRecords, encoded);
  }

  // ---- Query & Aggregation helpers ----

  List<PlayRecord> recordsForMonth(int year, int month, {GameCategory? filter}) {
    return _records.where((r) {
      if (r.date.year != year || r.date.month != month) return false;
      if (filter != null && r.category != filter) return false;
      return true;
    }).toList();
  }

  List<PlayRecord> recordsForDay(DateTime day, {GameCategory? filter}) {
    return _records.where((r) {
      if (r.date.year != day.year ||
          r.date.month != day.month ||
          r.date.day != day.day) {
        return false;
      }
      if (filter != null && r.category != filter) return false;
      return true;
    }).toList();
  }

  List<PlayRecord> recordsForPeriod(AnalyticsPeriod period, DateTime anchor) {
    return switch (period) {
      AnalyticsPeriod.month => recordsForMonth(anchor.year, anchor.month),
      AnalyticsPeriod.year =>
        _records.where((r) => r.date.year == anchor.year).toList(),
      AnalyticsPeriod.all => List.of(_records),
    };
  }

  int totalNet(Iterable<PlayRecord> list) =>
      list.fold<int>(0, (sum, r) => sum + r.netProfit);

  int totalInvest(Iterable<PlayRecord> list) =>
      list.fold<int>(0, (sum, r) => sum + r.invest);

  int totalReturn(Iterable<PlayRecord> list) =>
      list.fold<int>(0, (sum, r) => sum + r.returnAmount);

  int totalDurationMinutes(Iterable<PlayRecord> list) =>
      list.fold<int>(0, (sum, r) => sum + r.durationMinutes);

  double? overallRecoveryRate(Iterable<PlayRecord> list) {
    final inv = totalInvest(list);
    if (inv <= 0) return null;
    return (totalReturn(list) / inv) * 100.0;
  }

  double? overallHourlyRate(Iterable<PlayRecord> list) {
    final mins = totalDurationMinutes(list);
    if (mins <= 0) return null;
    return totalNet(list) / (mins / 60.0);
  }

  ({int wins, int losses, int draws, double winRate}) winLossStats(
    Iterable<PlayRecord> list,
  ) {
    var wins = 0;
    var losses = 0;
    var draws = 0;
    for (final r in list) {
      if (r.netProfit > 0) {
        wins++;
      } else if (r.netProfit < 0) {
        losses++;
      } else {
        draws++;
      }
    }
    final decided = wins + losses;
    final rate = decided > 0 ? (wins / decided) * 100.0 : 0.0;
    return (wins: wins, losses: losses, draws: draws, winRate: rate);
  }

  /// Monthly budget spent (based on net loss or total investment; uses
  /// total investment when positive, capped safely for guardrail visualization).
  int monthlyInvestUsed(int year, int month) =>
      totalInvest(recordsForMonth(year, month));

  List<CategorySummary> summarizeByCategory(Iterable<PlayRecord> list) {
    final map = <GameCategory, List<PlayRecord>>{};
    for (final r in list) {
      map.putIfAbsent(r.category, () => []).add(r);
    }
    final summaries = <CategorySummary>[
      for (final entry in map.entries)
        CategorySummary(
          category: entry.key,
          sessions: entry.value.length,
          wins: entry.value.where((r) => r.netProfit > 0).length,
          invest: totalInvest(entry.value),
          returnAmount: totalReturn(entry.value),
          durationMinutes: totalDurationMinutes(entry.value),
        ),
    ]..sort((a, b) => b.netProfit.compareTo(a.netProfit));
    return summaries;
  }

  /// Aggregates Mahjong opponent cumulative net profit/loss across [list].
  List<NamedSummary> summarizeMahjongOpponents(Iterable<PlayRecord> list) {
    final counts = <String, int>{};
    final wins = <String, int>{};
    final nets = <String, int>{};
    for (final r in list) {
      if (r.category != GameCategory.mahjong) continue;
      for (final op in r.opponents) {
        final name = op.name.trim();
        if (name.isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + 1;
        if (op.netAmount > 0) wins[name] = (wins[name] ?? 0) + 1;
        nets[name] = (nets[name] ?? 0) + op.netAmount;
      }
    }
    final out = [
      for (final name in counts.keys)
        NamedSummary(
          name: name,
          sessions: counts[name]!,
          wins: wins[name] ?? 0,
          netProfit: nets[name] ?? 0,
        ),
    ]..sort((a, b) => b.netProfit.compareTo(a.netProfit));
    return out;
  }

  int cumulativeNetAgainstOpponent(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 0;
    var sum = 0;
    for (final r in _records) {
      if (r.category != GameCategory.mahjong) continue;
      for (final op in r.opponents) {
        if (op.name.trim() == clean) sum += op.netAmount;
      }
    }
    return sum;
  }

  List<NamedSummary> summarizeByVenue(Iterable<PlayRecord> list) {
    return _summarizeByField(list, (r) => r.venue);
  }

  List<NamedSummary> summarizeByMachine(Iterable<PlayRecord> list) {
    return _summarizeByField(
      list.where((r) => r.category.isPachinkoSlot),
      (r) => r.machineName,
    );
  }

  List<NamedSummary> _summarizeByField(
    Iterable<PlayRecord> list,
    String Function(PlayRecord) selector,
  ) {
    final counts = <String, int>{};
    final wins = <String, int>{};
    final nets = <String, int>{};
    for (final r in list) {
      final key = selector(r).trim();
      if (key.isEmpty) continue;
      counts[key] = (counts[key] ?? 0) + 1;
      if (r.netProfit > 0) wins[key] = (wins[key] ?? 0) + 1;
      nets[key] = (nets[key] ?? 0) + r.netProfit;
    }
    return [
      for (final key in counts.keys)
        NamedSummary(
          name: key,
          sessions: counts[key]!,
          wins: wins[key] ?? 0,
          netProfit: nets[key] ?? 0,
        ),
    ]..sort((a, b) => b.netProfit.compareTo(a.netProfit));
  }

  List<TrendPoint> buildCumulativeTrend(Iterable<PlayRecord> list) {
    final sorted = list.toList()..sort((a, b) => a.date.compareTo(b.date));
    var running = 0;
    final points = <TrendPoint>[];
    for (final r in sorted) {
      running += r.netProfit;
      points.add(TrendPoint(date: r.date, cumulativeNet: running));
    }
    return points;
  }

  // ---- History suggestions ----

  List<String> recentVenues({GameCategory? category, int limit = 6}) {
    final seen = <String>{};
    final out = <String>[];
    for (final r in _records) {
      if (category != null && r.category != category) continue;
      final v = r.venue.trim();
      if (v.isNotEmpty && seen.add(v)) {
        out.add(v);
        if (out.length >= limit) break;
      }
    }
    return out;
  }

  List<String> recentMachines({GameCategory? category, int limit = 10}) {
    final seen = <String>{};
    final out = <String>[];
    for (final r in _records) {
      if (category != null && r.category != category) continue;
      final m = r.machineName.trim();
      if (m.isNotEmpty && seen.add(m)) {
        out.add(m);
        if (out.length >= limit) break;
      }
    }
    return out;
  }

  List<String> recentParticipants({GameCategory? category, int limit = 10}) {
    final seen = <String>{};
    final out = <String>[];
    for (final r in _records) {
      if (category != null && r.category != category) continue;
      for (final p in r.participants) {
        final clean = p.trim();
        if (clean.isNotEmpty && seen.add(clean)) {
          out.add(clean);
          if (out.length >= limit) return out;
        }
      }
    }
    return out;
  }

  List<String> recentMahjongOpponents({int limit = 12}) {
    final seen = <String>{};
    final out = <String>[];
    for (final r in _records) {
      if (r.category != GameCategory.mahjong) continue;
      for (final op in r.opponents) {
        final clean = op.name.trim();
        if (clean.isNotEmpty && seen.add(clean)) {
          out.add(clean);
          if (out.length >= limit) return out;
        }
      }
    }
    return out;
  }
}
