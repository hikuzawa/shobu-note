import 'package:flutter/material.dart';

enum GameCategory {
  pachinko,
  slot,
  horseRacing,
  boatRace,
  keirin,
  autoRace,
  mahjong,
  poker,
  sportsBetting,
  casino,
  other,
}

enum PokerFormat { cash, tournament }

enum AppThemePreference { light, dark, system }

extension GameCategoryX on GameCategory {
  String get key => name;

  bool get isPachinkoSlot =>
      this == GameCategory.pachinko || this == GameCategory.slot;

  bool get isPublicRacing =>
      this == GameCategory.horseRacing ||
      this == GameCategory.boatRace ||
      this == GameCategory.keirin ||
      this == GameCategory.autoRace;

  bool get isMahjong => this == GameCategory.mahjong;

  bool get isPoker => this == GameCategory.poker;

  int get maxRunnerNumber => switch (this) {
        GameCategory.boatRace => 6,
        GameCategory.autoRace => 8,
        GameCategory.keirin => 9,
        GameCategory.horseRacing => 18,
        _ => 0,
      };

  IconData get icon => switch (this) {
        GameCategory.pachinko => Icons.blur_circular_outlined,
        GameCategory.slot => Icons.grid_3x3_outlined,
        GameCategory.horseRacing => Icons.emoji_events_outlined,
        GameCategory.boatRace => Icons.directions_boat_outlined,
        GameCategory.keirin => Icons.pedal_bike_outlined,
        GameCategory.autoRace => Icons.two_wheeler_outlined,
        GameCategory.mahjong => Icons.grid_view_rounded,
        GameCategory.poker => Icons.style_outlined,
        GameCategory.sportsBetting => Icons.sports_soccer_outlined,
        GameCategory.casino => Icons.casino_outlined,
        GameCategory.other => Icons.bookmark_border_rounded,
      };

  String label({required bool isEnglish}) => switch (this) {
        GameCategory.pachinko => isEnglish ? 'Pachinko' : 'パチンコ',
        GameCategory.slot => isEnglish ? 'Slots' : 'パチスロ',
        GameCategory.horseRacing => isEnglish ? 'Horse Racing' : '競馬',
        GameCategory.boatRace => isEnglish ? 'Boat Race' : '競艇',
        GameCategory.keirin => isEnglish ? 'Keirin' : '競輪',
        GameCategory.autoRace => isEnglish ? 'Auto Race' : 'オート',
        GameCategory.mahjong => isEnglish ? 'Mahjong' : '麻雀',
        GameCategory.poker => isEnglish ? 'Poker' : 'ポーカー',
        GameCategory.sportsBetting => isEnglish ? 'Sports' : 'スポーツ',
        GameCategory.casino => isEnglish ? 'Casino' : 'カジノ',
        GameCategory.other => isEnglish ? 'Other' : 'その他',
      };

  String nearbySearchKeyword({required bool isEnglish}) => switch (this) {
        GameCategory.pachinko || GameCategory.slot =>
          isEnglish ? 'Pachinko' : 'パチンコ',
        GameCategory.horseRacing => isEnglish ? 'Racecourse' : '競馬場',
        GameCategory.boatRace => isEnglish ? 'Boat Race' : 'ボートレース',
        GameCategory.keirin => isEnglish ? 'Velodrome' : '競輪場',
        GameCategory.autoRace => isEnglish ? 'Auto Race' : 'オートレース',
        GameCategory.mahjong => isEnglish ? 'Mahjong' : '雀荘',
        GameCategory.poker => isEnglish ? 'Poker Room' : 'アミューズメントポーカー',
        GameCategory.sportsBetting => isEnglish ? 'Sports Bar' : 'スポーツバー',
        GameCategory.casino => isEnglish ? 'Casino' : 'カジノ',
        GameCategory.other => isEnglish ? 'Amusement' : 'アミューズメント',
      };

  static const List<String> _pachinkoParlorPatterns = [
    'パチンコ',
    'パチスロ',
    'スロット',
    'マルハン',
    'ダイナム',
    'キコーナ',
    'ホームラン',
    'A-FLAG',
    'ベガス',
    'キング観光',
    'ウイング',
    'ゼント',
    'ZENT',
    'コンコルド',
    'ラッキープラザ',
    'ガイア',
    'やすだ',
    '楽園',
    'エスパス',
    'パーラー',
  ];

  /// Excludes pachinko/slot parlors from MapKit results when the active
  /// category is NOT pachinko/slot (e.g. Poker, Mahjong, public racing).
  bool isExcludedVenueName(String name) {
    if (isPachinkoSlot) return false;
    final upper = name.toUpperCase();
    for (final pattern in _pachinkoParlorPatterns) {
      if (upper.contains(pattern.toUpperCase())) {
        return true;
      }
    }
    return false;
  }

  List<String> betTypes({required bool isEnglish}) => switch (this) {
        GameCategory.horseRacing => isEnglish
            ? const ['Win', 'Place', 'Exacta', 'Quinella', 'Trifecta', 'Trio']
            : const ['単勝', '複勝', '馬連', 'ワイド', '馬単', '三連複', '三連単'],
        GameCategory.boatRace => isEnglish
            ? const ['Trifecta', 'Trio', 'Exacta', 'Quinella', 'Wide']
            : const ['3連単', '3連複', '2連単', '2連複', '拡連複', '単勝'],
        GameCategory.keirin || GameCategory.autoRace => isEnglish
            ? const ['Trifecta', 'Trio', 'Exacta', 'Quinella', 'Wide']
            : const ['3連単', '3連複', '2車単', '2車複', 'ワイド'],
        _ => const [],
      };

  static List<GameCategory> defaultVisible({required bool isEnglish}) =>
      isEnglish
          ? const [
              GameCategory.poker,
              GameCategory.sportsBetting,
              GameCategory.horseRacing,
              GameCategory.casino,
              GameCategory.mahjong,
            ]
          : const [
              GameCategory.pachinko,
              GameCategory.slot,
              GameCategory.horseRacing,
              GameCategory.boatRace,
              GameCategory.keirin,
              GameCategory.autoRace,
              GameCategory.mahjong,
              GameCategory.poker,
            ];

  static GameCategory fromKey(String? raw) {
    for (final c in GameCategory.values) {
      if (c.name == raw) return c;
    }
    return GameCategory.other;
  }
}

class OpponentEntry {
  const OpponentEntry({
    required this.name,
    required this.netAmount,
  });

  final String name;
  final int netAmount;

  Map<String, dynamic> toJson() => {
        'name': name,
        'netAmount': netAmount,
      };

  factory OpponentEntry.fromJson(Map<String, dynamic> json) => OpponentEntry(
        name: (json['name'] as String? ?? '').trim(),
        netAmount: (json['netAmount'] as num? ?? 0).round(),
      );
}

class PlayRecord {
  const PlayRecord({
    required this.id,
    required this.date,
    required this.category,
    required this.invest,
    required this.returnAmount,
    this.currency = 'JPY',
    this.venue = '',
    this.durationMinutes = 0,
    this.memo = '',
    this.photoPaths = const [],
    this.machineName = '',
    this.rate = '',
    this.machineNumber = '',
    this.raceNumber = '',
    this.raceName = '',
    this.betType = '',
    this.selectedNumbers = const [],
    this.participants = const [],
    this.ranks = const [],
    this.tableFee = 0,
    this.opponents = const [],
    this.pokerFormat = PokerFormat.cash,
    this.blinds = '',
    this.rebuyCount = 0,
    this.tableTags = const [],
  });

  final String id;
  final DateTime date;
  final GameCategory category;
  final int invest;
  final int returnAmount;
  final String currency;
  final String venue;
  final int durationMinutes;
  final String memo;
  final List<String> photoPaths;

  // Pachinko / Slot
  final String machineName;
  final String rate;
  final String machineNumber;

  // Public Racing (Horse / Boat / Keirin / Auto)
  final String raceNumber;
  final String raceName;
  final String betType;
  final List<int> selectedNumbers;
  final List<String> participants;

  // Mahjong (detailed opponent breakdown)
  final List<int> ranks;
  final int tableFee;
  final List<OpponentEntry> opponents;

  // Poker
  final PokerFormat pokerFormat;
  final String blinds;
  final int rebuyCount;
  final List<String> tableTags;

  int get netProfit => returnAmount - invest;

  double? get recoveryRate =>
      invest > 0 ? (returnAmount / invest) * 100.0 : null;

  double? get hourlyRate =>
      durationMinutes > 0 ? netProfit / (durationMinutes / 60.0) : null;

  int get opponentsSum =>
      opponents.fold<int>(0, (sum, entry) => sum + entry.netAmount);

  /// For Mahjong detailed breakdown: opponents net sum minus venue table fee.
  int get calculatedMahjongNet => opponentsSum - tableFee;

  int get opponentBalanceDiff => netProfit - calculatedMahjongNet;

  bool get isMahjongBalanced =>
      opponents.isEmpty || opponentBalanceDiff == 0;

  PlayRecord copyWith({
    String? id,
    DateTime? date,
    GameCategory? category,
    int? invest,
    int? returnAmount,
    String? currency,
    String? venue,
    int? durationMinutes,
    String? memo,
    List<String>? photoPaths,
    String? machineName,
    String? rate,
    String? machineNumber,
    String? raceNumber,
    String? raceName,
    String? betType,
    List<int>? selectedNumbers,
    List<String>? participants,
    List<int>? ranks,
    int? tableFee,
    List<OpponentEntry>? opponents,
    PokerFormat? pokerFormat,
    String? blinds,
    int? rebuyCount,
    List<String>? tableTags,
  }) =>
      PlayRecord(
        id: id ?? this.id,
        date: date ?? this.date,
        category: category ?? this.category,
        invest: invest ?? this.invest,
        returnAmount: returnAmount ?? this.returnAmount,
        currency: currency ?? this.currency,
        venue: venue ?? this.venue,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        memo: memo ?? this.memo,
        photoPaths: photoPaths ?? this.photoPaths,
        machineName: machineName ?? this.machineName,
        rate: rate ?? this.rate,
        machineNumber: machineNumber ?? this.machineNumber,
        raceNumber: raceNumber ?? this.raceNumber,
        raceName: raceName ?? this.raceName,
        betType: betType ?? this.betType,
        selectedNumbers: selectedNumbers ?? this.selectedNumbers,
        participants: participants ?? this.participants,
        ranks: ranks ?? this.ranks,
        tableFee: tableFee ?? this.tableFee,
        opponents: opponents ?? this.opponents,
        pokerFormat: pokerFormat ?? this.pokerFormat,
        blinds: blinds ?? this.blinds,
        rebuyCount: rebuyCount ?? this.rebuyCount,
        tableTags: tableTags ?? this.tableTags,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'category': category.key,
        'invest': invest,
        'returnAmount': returnAmount,
        'currency': currency,
        'venue': venue,
        'durationMinutes': durationMinutes,
        'memo': memo,
        'photoPaths': photoPaths,
        'machineName': machineName,
        'rate': rate,
        'machineNumber': machineNumber,
        'raceNumber': raceNumber,
        'raceName': raceName,
        'betType': betType,
        'selectedNumbers': selectedNumbers,
        'participants': participants,
        'ranks': ranks,
        'tableFee': tableFee,
        'opponents': [for (final o in opponents) o.toJson()],
        'pokerFormat': pokerFormat.name,
        'blinds': blinds,
        'rebuyCount': rebuyCount,
        'tableTags': tableTags,
      };

  factory PlayRecord.fromJson(Map<String, dynamic> json) {
    final rawOpponents = json['opponents'] as List<dynamic>? ?? const [];
    final rawPhotos = json['photoPaths'] as List<dynamic>? ?? const [];
    final rawNums = json['selectedNumbers'] as List<dynamic>? ?? const [];
    final rawParticipants = json['participants'] as List<dynamic>? ?? const [];
    final rawRanks = json['ranks'] as List<dynamic>? ?? const [];
    final rawTags = json['tableTags'] as List<dynamic>? ?? const [];
    final formatStr = json['pokerFormat'] as String? ?? 'cash';
    return PlayRecord(
      id: json['id'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      category: GameCategoryX.fromKey(json['category'] as String?),
      invest: (json['invest'] as num? ?? 0).round(),
      returnAmount: (json['returnAmount'] as num? ?? 0).round(),
      currency: json['currency'] as String? ?? 'JPY',
      venue: json['venue'] as String? ?? '',
      durationMinutes: (json['durationMinutes'] as num? ?? 0).round(),
      memo: json['memo'] as String? ?? '',
      photoPaths: rawPhotos.whereType<String>().toList(),
      machineName: json['machineName'] as String? ?? '',
      rate: json['rate'] as String? ?? '',
      machineNumber: json['machineNumber'] as String? ?? '',
      raceNumber: json['raceNumber'] as String? ?? '',
      raceName: json['raceName'] as String? ?? '',
      betType: json['betType'] as String? ?? '',
      selectedNumbers: rawNums.whereType<num>().map((n) => n.round()).toList(),
      participants: rawParticipants.whereType<String>().toList(),
      ranks: rawRanks.whereType<num>().map((n) => n.round()).toList(),
      tableFee: (json['tableFee'] as num? ?? 0).round(),
      opponents: [
        for (final item in rawOpponents)
          if (item is Map<String, dynamic>) OpponentEntry.fromJson(item),
      ],
      pokerFormat: formatStr == 'tournament'
          ? PokerFormat.tournament
          : PokerFormat.cash,
      blinds: json['blinds'] as String? ?? '',
      rebuyCount: (json['rebuyCount'] as num? ?? 0).round(),
      tableTags: rawTags.whereType<String>().toList(),
    );
  }
}
