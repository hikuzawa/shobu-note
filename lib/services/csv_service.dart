import 'dart:convert';

import 'package:csv/csv.dart';

import '../models/play_record.dart';

class CsvService {
  CsvService._();

  static const String _bom = '\uFEFF';

  static const List<String> headers = [
    'id',
    'date',
    'category',
    'invest',
    'returnAmount',
    'netProfit',
    'currency',
    'venue',
    'durationMinutes',
    'machineName',
    'rate',
    'machineNumber',
    'raceNumber',
    'raceName',
    'betType',
    'selectedNumbers',
    'participants',
    'ranks',
    'tableFee',
    'opponentsJson',
    'pokerFormat',
    'blinds',
    'rebuyCount',
    'tableTags',
    'memo',
  ];

  static String exportRecords(List<PlayRecord> records) {
    final rows = <List<dynamic>>[
      headers,
      for (final r in records)
        [
          r.id,
          r.date.toIso8601String(),
          r.category.key,
          r.invest,
          r.returnAmount,
          r.netProfit,
          r.currency,
          r.venue,
          r.durationMinutes,
          r.machineName,
          r.rate,
          r.machineNumber,
          r.raceNumber,
          r.raceName,
          r.betType,
          r.selectedNumbers.join('-'),
          r.participants.join('|'),
          r.ranks.join('-'),
          r.tableFee,
          r.opponents.isEmpty
              ? ''
              : jsonEncode([for (final o in r.opponents) o.toJson()]),
          r.pokerFormat.name,
          r.blinds,
          r.rebuyCount,
          r.tableTags.join('|'),
          r.memo,
        ],
    ];
    return '$_bom${const ListToCsvConverter().convert(rows)}';
  }

  static List<PlayRecord> parseCsv(String raw) {
    final stripped = raw.startsWith(_bom) ? raw.substring(1) : raw;
    final normalized =
        stripped.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (normalized.isEmpty) {
      throw const FormatException('CSV is empty');
    }
    final rows = const CsvToListConverter(
      eol: '\n',
      shouldParseNumbers: false,
    ).convert(normalized);
    if (rows.length < 2) {
      throw const FormatException('No data rows');
    }

    final headerRow = rows.first.map((e) => e.toString().trim()).toList();
    final colIndex = <String, int>{
      for (var i = 0; i < headerRow.length; i++) headerRow[i]: i,
    };
    if (!colIndex.containsKey('category') || !colIndex.containsKey('date')) {
      throw const FormatException('Unrecognized CSV headers');
    }

    String cell(List<dynamic> row, String key) {
      final idx = colIndex[key];
      if (idx == null || idx >= row.length) return '';
      return row[idx].toString().trim();
    }

    final out = <PlayRecord>[];
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;
      final dateStr = cell(row, 'date');
      final date = DateTime.tryParse(dateStr);
      if (date == null) continue;

      final numsRaw = cell(row, 'selectedNumbers');
      final selectedNumbers = numsRaw.isEmpty
          ? const <int>[]
          : numsRaw
              .split('-')
              .map(int.tryParse)
              .whereType<int>()
              .toList();

      final partsRaw = cell(row, 'participants');
      final participants = partsRaw.isEmpty
          ? const <String>[]
          : partsRaw
              .split('|')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();

      final ranksRaw = cell(row, 'ranks');
      final ranks = ranksRaw.isEmpty
          ? const <int>[]
          : ranksRaw
              .split('-')
              .map(int.tryParse)
              .whereType<int>()
              .toList();

      final tagsRaw = cell(row, 'tableTags');
      final tableTags = tagsRaw.isEmpty
          ? const <String>[]
          : tagsRaw
              .split('|')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();

      final opponentsRaw = cell(row, 'opponentsJson');
      var opponents = const <OpponentEntry>[];
      if (opponentsRaw.isNotEmpty) {
        try {
          final list = jsonDecode(opponentsRaw) as List<dynamic>;
          opponents = [
            for (final item in list)
              if (item is Map<String, dynamic>) OpponentEntry.fromJson(item),
          ];
        } catch (_) {
          opponents = const [];
        }
      }

      out.add(
        PlayRecord(
          id: cell(row, 'id'),
          date: date,
          category: GameCategoryX.fromKey(cell(row, 'category')),
          invest: int.tryParse(cell(row, 'invest')) ?? 0,
          returnAmount: int.tryParse(cell(row, 'returnAmount')) ?? 0,
          currency: cell(row, 'currency').isEmpty ? 'JPY' : cell(row, 'currency'),
          venue: cell(row, 'venue'),
          durationMinutes: int.tryParse(cell(row, 'durationMinutes')) ?? 0,
          machineName: cell(row, 'machineName'),
          rate: cell(row, 'rate'),
          machineNumber: cell(row, 'machineNumber'),
          raceNumber: cell(row, 'raceNumber'),
          raceName: cell(row, 'raceName'),
          betType: cell(row, 'betType'),
          selectedNumbers: selectedNumbers,
          participants: participants,
          ranks: ranks,
          tableFee: int.tryParse(cell(row, 'tableFee')) ?? 0,
          opponents: opponents,
          pokerFormat: cell(row, 'pokerFormat') == 'tournament'
              ? PokerFormat.tournament
              : PokerFormat.cash,
          blinds: cell(row, 'blinds'),
          rebuyCount: int.tryParse(cell(row, 'rebuyCount')) ?? 0,
          tableTags: tableTags,
          memo: cell(row, 'memo'),
        ),
      );
    }
    return out;
  }
}
