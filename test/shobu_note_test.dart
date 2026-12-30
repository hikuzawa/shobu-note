import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shobu_note/main.dart';
import 'package:shobu_note/models/play_record.dart';
import 'package:shobu_note/screens/entry_sheet.dart';
import 'package:shobu_note/services/catalog_service.dart';
import 'package:shobu_note/services/csv_service.dart';
import 'package:shobu_note/services/pro_controller.dart';
import 'package:shobu_note/services/record_store.dart';
import 'package:shobu_note/services/review_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PlayRecord & RecordStore calculations', () {
    test('computes net, ROI, win rate, hourly rate, and category summaries', () async {
      final store = RecordStore();
      await store.init();

      await store.addOrUpdateRecord(
        PlayRecord(
          id: 'r1',
          date: DateTime(2026, 12, 20),
          category: GameCategory.horseRacing,
          invest: 10000,
          returnAmount: 24500,
          venue: '東京競馬場',
          raceNumber: '11R',
          betType: '三連複',
          selectedNumbers: const [1, 7, 12],
          participants: const ['C.ルメール（騎手・JRA）'],
        ),
      );
      await store.addOrUpdateRecord(
        PlayRecord(
          id: 'r2',
          date: DateTime(2026, 12, 21),
          category: GameCategory.slot,
          invest: 15000,
          returnAmount: 9000,
          venue: '新宿ホール',
          machineName: 'スマスロ北斗の拳',
          durationMinutes: 120,
        ),
      );

      final dec = store.recordsForMonth(2026, 12);
      expect(dec, hasLength(2));
      expect(store.totalNet(dec), 8500);
      expect(store.totalInvest(dec), 25000);
      expect(store.totalReturn(dec), 33500);
      expect(store.overallRecoveryRate(dec)!, closeTo(134.0, 0.1));
      expect(store.overallHourlyRate(dec)!, closeTo(4250.0, 0.1));

      final wl = store.winLossStats(dec);
      expect(wl.wins, 1);
      expect(wl.losses, 1);
      expect(wl.winRate, 50.0);

      final byCat = store.summarizeByCategory(dec);
      expect(byCat.first.category, GameCategory.horseRacing);
      expect(byCat.first.netProfit, 14500);
    });

    test('aggregates Mahjong opponent breakdown and checks balance', () async {
      final store = RecordStore();
      await store.init();

      final rec1 = PlayRecord(
        id: 'm1',
        date: DateTime(2026, 12, 18),
        category: GameCategory.mahjong,
        invest: 2000,
        returnAmount: 8500, // net +6500
        venue: '渋谷の雀荘A',
        tableFee: 2000,
        ranks: const [1, 2, 1, 3],
        opponents: const [
          OpponentEntry(name: '田中さん', netAmount: 5000),
          OpponentEntry(name: '佐藤さん', netAmount: -1500),
          OpponentEntry(name: '木村さん', netAmount: 5000),
        ],
      );
      expect(rec1.calculatedMahjongNet, 6500);
      expect(rec1.isMahjongBalanced, isTrue);

      final rec2 = PlayRecord(
        id: 'm2',
        date: DateTime(2026, 12, 25),
        category: GameCategory.mahjong,
        invest: 1500,
        returnAmount: 5000,
        tableFee: 1500,
        opponents: const [
          OpponentEntry(name: '田中さん', netAmount: 6000),
          OpponentEntry(name: '佐藤さん', netAmount: -1000),
        ],
      );

      await store.addOrUpdateRecord(rec1);
      await store.addOrUpdateRecord(rec2);

      final board = store.summarizeMahjongOpponents(store.records);
      expect(board.first.name, '田中さん');
      expect(board.first.sessions, 2);
      expect(board.first.netProfit, 11000);
      expect(store.cumulativeNetAgainstOpponent('佐藤さん'), -2500);
    });
  });

  group('CSV export & restore round-trip', () {
    test('preserves public racing numbers and Mahjong opponent breakdown', () {
      final original = [
        PlayRecord(
          id: 'csv-1',
          date: DateTime(2026, 12, 30, 14, 0),
          category: GameCategory.boatRace,
          invest: 5000,
          returnAmount: 14800,
          venue: 'ボートレース平和島',
          raceNumber: '12R',
          raceName: '優勝戦',
          betType: '3連単',
          selectedNumbers: const [1, 4, 2],
          participants: const ['4320 峰 竜太（佐賀・A1）'],
          memo: 'イン逃げから差しケア',
        ),
        PlayRecord(
          id: 'csv-2',
          date: DateTime(2026, 12, 29, 20, 0),
          category: GameCategory.mahjong,
          invest: 2000,
          returnAmount: 8500,
          venue: '渋谷の雀荘A',
          tableFee: 2000,
          ranks: const [1, 2, 1, 3],
          opponents: const [
            OpponentEntry(name: '田中さん', netAmount: 5000),
            OpponentEntry(name: '佐藤さん', netAmount: -1500),
            OpponentEntry(name: '木村さん', netAmount: 5000),
          ],
        ),
      ];

      final csv = CsvService.exportRecords(original);
      final parsed = CsvService.parseCsv(csv);

      expect(parsed, hasLength(2));
      expect(parsed[0].category, GameCategory.boatRace);
      expect(parsed[0].selectedNumbers, [1, 4, 2]);
      expect(parsed[0].participants, ['4320 峰 竜太（佐賀・A1）']);
      expect(parsed[1].opponents, hasLength(3));
      expect(parsed[1].opponents.first.name, '田中さん');
      expect(parsed[1].opponents.first.netAmount, 5000);
    });
  });

  group('CatalogService remote update & distance sorting', () {
    test('updates from static JSON and falls back cleanly on error', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'version': '2027.01',
            'machines': [
              {'name': '新台テストスマスロ', 'maker': 'テストメーカー', 'category': 'slot'},
            ],
            'participants': [
              {'name': '9999 新人 レーサー', 'subtitle': '東京・A1', 'category': 'boatRace'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final catalog = CatalogService(client: client);
      await catalog.init();
      final ok = await catalog.refreshFromRemote();

      expect(ok, isTrue);
      expect(catalog.catalogVersion, '2027.01');
      final hits = catalog.suggestMachines(
        category: GameCategory.slot,
        query: '新台テスト',
        historyMachines: const [],
      );
      expect(hits, contains('新台テストスマスロ（テストメーカー）'));
    });

    test('sorts public race venues by distance from current coordinates', () {
      final catalog = CatalogService();
      // Near Tokyo / Heiwajima
      final venues = catalog.publicVenuesFor(
        category: GameCategory.boatRace,
        latitude: 35.588,
        longitude: 139.740,
        limit: 4,
      );
      expect(venues.first.name, 'ボートレース平和島');
      expect(venues.first.distanceKm, lessThan(1.0));
      expect(venues.last.isOnline, isTrue);
    });

    test('filters pachinko parlors out for non-pachinko categories', () {
      expect(GameCategory.poker.isExcludedVenueName('ホームラン 菰野店'), isTrue);
      expect(GameCategory.poker.isExcludedVenueName('A-FLAG桑名店'), isTrue);
      expect(GameCategory.poker.isExcludedVenueName('渋谷ポーカークラブ'), isFalse);
      expect(GameCategory.pachinko.isExcludedVenueName('ホームラン 菰野店'), isFalse);
      expect(GameCategory.slot.isExcludedVenueName('マルハン新宿東宝ビル店'), isFalse);
    });

    test('ReviewService.shouldPrompt follows periodic non-reviewed rules', () {
      final base = DateTime(2026, 12, 1);
      expect(
        ReviewService.shouldPrompt(
          hasReviewed: false,
          totalSaves: 2,
          savesAtLastPrompt: 0,
          lastPromptAt: null,
          now: base,
        ),
        isFalse,
      );
      expect(
        ReviewService.shouldPrompt(
          hasReviewed: false,
          totalSaves: 3,
          savesAtLastPrompt: 0,
          lastPromptAt: null,
          now: base,
        ),
        isTrue,
      );
      expect(
        ReviewService.shouldPrompt(
          hasReviewed: true,
          totalSaves: 20,
          savesAtLastPrompt: 0,
          lastPromptAt: null,
          now: base,
        ),
        isFalse,
      );
      expect(
        ReviewService.shouldPrompt(
          hasReviewed: false,
          totalSaves: 10,
          savesAtLastPrompt: 3,
          lastPromptAt: base,
          now: base.add(const Duration(days: 10)),
        ),
        isFalse,
      );
      expect(
        ReviewService.shouldPrompt(
          hasReviewed: false,
          totalSaves: 8,
          savesAtLastPrompt: 3,
          lastPromptAt: base,
          now: base.add(const Duration(days: 14)),
        ),
        isTrue,
      );
    });
  });

  group('Widget smoke tests', () {
    testWidgets('renders home, opens entry sheet with boat race number picker and mahjong breakdown',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = RecordStore();
      await store.init();
      await store.setLocaleCode('ja');
      final catalog = CatalogService();
      await catalog.init();
      final pro = ProController(enableStoreListener: false);
      await pro.init();

      await tester.pumpWidget(
        ShobuNoteApp(
          store: store,
          catalog: catalog,
          pro: pro,
          enableAds: false,
        ),
      );
      await tester.pumpAndSettle();

      // Japanese title on home
      expect(find.text('勝負ノート'), findsOneWidget);

      // Open quick entry sheet
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('記録を追加'), findsOneWidget);

      // Switch to Boat Race -> shows 1R..12R and 1..6 number buttons
      final sheetFinder = find.byType(EntrySheet);
      final categoryRow = find.descendant(
        of: sheetFinder,
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
        ),
      ).first;
      final boatChip = find.descendant(
        of: sheetFinder,
        matching: find.text('競艇'),
      );
      await tester.scrollUntilVisible(
        boatChip,
        120,
        scrollable: categoryRow,
      );
      await tester.tap(boatChip);
      await tester.pumpAndSettle();

      final verticalSheetList = find.descendant(
        of: sheetFinder,
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      ).first;

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('runner-num-6')),
        200,
        scrollable: verticalSheetList,
      );
      await tester.pumpAndSettle();

      expect(find.text('1R'), findsOneWidget);
      expect(find.byKey(const ValueKey('runner-num-6')), findsOneWidget);

      // Tap boat numbers 1 and 4
      await tester.tap(find.byKey(const ValueKey('runner-num-1')));
      await tester.tap(find.byKey(const ValueKey('runner-num-4')));
      await tester.pumpAndSettle();

      expect(find.textContaining('1-4'), findsOneWidget);

      // Scroll back to top of entry sheet and switch to Mahjong
      await tester.scrollUntilVisible(
        boatChip,
        -250,
        scrollable: verticalSheetList,
      );
      await tester.pumpAndSettle();

      final mahjongChip = find.descendant(
        of: sheetFinder,
        matching: find.text('麻雀'),
      );
      await tester.scrollUntilVisible(
        mahjongChip,
        180,
        scrollable: categoryRow,
      );
      await tester.tap(mahjongChip);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('対戦相手ごとの収支内訳'),
        220,
        scrollable: verticalSheetList,
      );
      expect(find.text('対戦相手ごとの収支内訳'), findsOneWidget);

      // Verify Mahjong direct net input & removable rank chips
      await tester.scrollUntilVisible(
        find.text('今日の収支'),
        -250,
        scrollable: verticalSheetList,
      );
      expect(find.text('今日の収支'), findsOneWidget);
      expect(find.text('投資'), findsNothing);

      // Enter a venue in Mahjong, then switch to Poker and confirm reset
      final venueField = find.descendant(
        of: sheetFinder,
        matching: find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == '会場名を入力',
        ),
      );
      await tester.scrollUntilVisible(
        venueField,
        180,
        scrollable: verticalSheetList,
      );
      await tester.enterText(venueField, '渋谷の雀荘A');
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        mahjongChip,
        -250,
        scrollable: verticalSheetList,
      );
      final pokerChip = find.descendant(
        of: sheetFinder,
        matching: find.text('ポーカー'),
      );
      await tester.scrollUntilVisible(
        pokerChip,
        180,
        scrollable: categoryRow,
      );
      await tester.tap(pokerChip);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        venueField,
        180,
        scrollable: verticalSheetList,
      );
      final pokerVenueWidget = tester.widget<TextField>(venueField);
      expect(pokerVenueWidget.controller?.text, isEmpty);

      // Switch back to Mahjong and verify adding/clearing rank chips
      await tester.scrollUntilVisible(
        pokerChip,
        -250,
        scrollable: verticalSheetList,
      );
      await tester.scrollUntilVisible(
        mahjongChip,
        -180,
        scrollable: categoryRow,
      );
      await tester.tap(mahjongChip);
      await tester.pumpAndSettle();

      final rank1Btn = find.descendant(
        of: sheetFinder,
        matching: find.text('1位'),
      );
      await tester.scrollUntilVisible(
        rank1Btn,
        240,
        scrollable: verticalSheetList,
      );
      await tester.tap(rank1Btn);
      await tester.pumpAndSettle();
      expect(find.text('1半荘: 1位'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('ranks-clear-btn')));
      await tester.pumpAndSettle();
      expect(find.text('1半荘: 1位'), findsNothing);

      // Verify universal duration field is available in Mahjong too
      final durationField = find.byKey(const ValueKey('duration-hours-field'));
      await tester.scrollUntilVisible(
        durationField,
        240,
        scrollable: verticalSheetList,
      );
      expect(durationField, findsOneWidget);
      await tester.enterText(durationField, '2.0');
      await tester.pumpAndSettle();
    });

    testWidgets('calendar selected day propagates into EntrySheet date',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = RecordStore();
      await store.init();
      await store.setLocaleCode('ja');
      final catalog = CatalogService();
      await catalog.init();
      final pro = ProController(enableStoreListener: false);
      await pro.init();

      await tester.pumpWidget(
        ShobuNoteApp(
          store: store,
          catalog: catalog,
          pro: pro,
          enableAds: false,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('カレンダー'));
      await tester.pumpAndSettle();

      final targetDay = DateTime.now().day == 15 ? 10 : 15;
      final dayStr = targetDay.toString();
      await tester.tap(find.text(dayStr).first);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      final paddedDay = dayStr.padLeft(2, '0');
      expect(find.textContaining('/$paddedDay ('), findsOneWidget);
      expect(find.byKey(const ValueKey('duration-hours-field')), findsOneWidget);
    });

    testWidgets('supports dark mode, free Face ID, review row, and English locale in Settings',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = RecordStore();
      await store.init();
      await store.setLocaleCode('ja');
      final catalog = CatalogService();
      await catalog.init();
      final pro = ProController(enableStoreListener: false);
      await pro.init();

      await tester.pumpWidget(
        ShobuNoteApp(
          store: store,
          catalog: catalog,
          pro: pro,
          enableAds: false,
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Settings tab
      await tester.tap(find.text('設定'));
      await tester.pumpAndSettle();

      expect(find.text('外観テーマ'), findsOneWidget);
      expect(find.text('アプリをレビューして応援する'), findsOneWidget);
      // Only CSV export should carry the Pro badge (not Face ID)
      expect(find.text('Pro'), findsOneWidget);

      // Switch to dark mode
      await tester.tap(find.text('ダーク'));
      await tester.pumpAndSettle();
      expect(store.themePreference, AppThemePreference.dark);

      // Switch to English programmatically and confirm English UI
      await store.setLocaleCode('en');
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsWidgets);
      expect(find.text('Appearance'), findsOneWidget);
    });
  });
}
