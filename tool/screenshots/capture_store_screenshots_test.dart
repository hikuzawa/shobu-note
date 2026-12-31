// Golden-based store screenshot generator (1290x2796, APP_IPHONE_67).
// Run only via .github/workflows/screenshots.yml:
//   flutter test --update-goldens tool/screenshots/capture_store_screenshots_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shobu_note/main.dart';
import 'package:shobu_note/models/play_record.dart';
import 'package:shobu_note/screens/entry_sheet.dart';
import 'package:shobu_note/services/catalog_service.dart';
import 'package:shobu_note/services/pro_controller.dart';
import 'package:shobu_note/services/record_store.dart';

Future<void> _loadFonts() async {
  // Load MaterialIcons so all Material icons render sharply in goldens.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '';
  final matIconCandidates = [
    if (flutterRoot.isNotEmpty)
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/opt/hostedtoolcache/flutter/stable-3.44.9-x64/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final path in matIconCandidates) {
    final f = File(path);
    if (f.existsSync()) {
      final bytes = f.readAsBytesSync();
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      break;
    }
  }

  // Load Noto Sans JP across Roboto, Ahem (flutter_test fallback used by FilledButton),
  // and NotoSansJP so ZERO tofu boxes ever appear in golden captures.
  final jpReg = File('/tmp/fonts/NotoSansJP-Regular.ttf');
  final jpBold = File('/tmp/fonts/NotoSansJP-Bold.ttf');
  if (jpReg.existsSync()) {
    final regBytes = jpReg.readAsBytesSync();
    final boldBytes = jpBold.existsSync() ? jpBold.readAsBytesSync() : null;
    for (final family in const ['Roboto', 'Ahem', 'NotoSansJP', '.SF UI Text', '.SF UI Display']) {
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(regBytes)));
      if (boldBytes != null) {
        loader.addFont(Future.value(ByteData.sublistView(boldBytes)));
      }
      await loader.load();
    }
  }
}

Future<void> _seedJaRecords(RecordStore store) async {
  final now = DateTime.now();
  final y = now.year;
  final m = now.month;
  final d = (int day) => DateTime(y, m, day.clamp(1, 28), 19, 0);

  final samples = [
    PlayRecord(
      id: 's1',
      date: d(4),
      category: GameCategory.horseRacing,
      invest: 12000,
      returnAmount: 38400,
      venue: '東京競馬場',
      raceNumber: '11R',
      raceName: 'メインレース',
      betType: '三連複',
      selectedNumbers: const [2, 7, 14],
      participants: const ['C.ルメール（騎手・JRA）'],
      durationMinutes: 180,
      memo: '枠順と展開が完璧に噛み合った',
    ),
    PlayRecord(
      id: 's2',
      date: d(8),
      category: GameCategory.mahjong,
      invest: 2000,
      returnAmount: 14500,
      venue: '渋谷の雀荘A',
      tableFee: 2000,
      ranks: const [1, 2, 1, 1],
      opponents: const [
        OpponentEntry(name: '田中さん', netAmount: 8500),
        OpponentEntry(name: '佐藤さん', netAmount: 6000),
      ],
      durationMinutes: 240,
      memo: '押し引きが安定していた半荘',
    ),
    PlayRecord(
      id: 's3',
      date: d(12),
      category: GameCategory.boatRace,
      invest: 8000,
      returnAmount: 19600,
      venue: 'ボートレース平和島',
      raceNumber: '12R',
      raceName: '優勝戦',
      betType: '3連単',
      selectedNumbers: const [1, 4, 2],
      participants: const ['4320 峰 竜太（佐賀・A1）'],
      durationMinutes: 120,
      memo: 'イン逃げから差しケア的中',
    ),
    PlayRecord(
      id: 's4',
      date: d(15),
      category: GameCategory.slot,
      invest: 22000,
      returnAmount: 9500,
      venue: '新宿ホール',
      machineName: 'スマスロ北斗の拳',
      rate: '20スロ',
      machineNumber: '312',
      durationMinutes: 180,
      memo: '初当たりは軽いが伸びず撤退',
    ),
    PlayRecord(
      id: 's5',
      date: d(19),
      category: GameCategory.poker,
      invest: 15000,
      returnAmount: 31000,
      venue: 'オンラインポーカー',
      pokerFormat: PokerFormat.cash,
      blinds: '100/200',
      durationMinutes: 210,
      tableTags: const ['タイト卓'],
      memo: 'ポジション重視で堅実にプラス',
    ),
    PlayRecord(
      id: 's6',
      date: d(23),
      category: GameCategory.mahjong,
      invest: 5000,
      returnAmount: 0,
      venue: '池袋クラブ',
      tableFee: 1500,
      ranks: const [3, 4, 2],
      opponents: const [
        OpponentEntry(name: '田中さん', netAmount: -3500),
      ],
      durationMinutes: 180,
      memo: '放銃2回が響いた',
    ),
    PlayRecord(
      id: 's7',
      date: d(26),
      category: GameCategory.keirin,
      invest: 6000,
      returnAmount: 16200,
      venue: '京王閣競輪場',
      raceNumber: '11R',
      betType: '3連複',
      selectedNumbers: const [1, 3, 7],
      durationMinutes: 90,
      memo: 'ライン決着を読み切り的中',
    ),
  ];
  for (final r in samples) {
    await store.addOrUpdateRecord(r);
  }
}

Future<void> _seedEnRecords(RecordStore store) async {
  final now = DateTime.now();
  final y = now.year;
  final m = now.month;
  final d = (int day) => DateTime(y, m, day.clamp(1, 28), 20, 0);

  await store.setDefaultCurrency('USD');
  await store.setMonthlyBudget(1500);
  await store.setLocaleCode('en');

  final samples = [
    PlayRecord(
      id: 'e1',
      date: d(3),
      category: GameCategory.poker,
      invest: 300,
      returnAmount: 780,
      currency: 'USD',
      venue: 'Downtown Poker Room',
      pokerFormat: PokerFormat.cash,
      blinds: '1/3',
      durationMinutes: 240,
      tableTags: const ['Loose Table'],
      memo: 'Patient preflop range paid off',
    ),
    PlayRecord(
      id: 'e2',
      date: d(9),
      category: GameCategory.sportsBetting,
      invest: 120,
      returnAmount: 245,
      currency: 'USD',
      venue: 'Home',
      durationMinutes: 90,
      memo: 'Weekend match value pick',
    ),
    PlayRecord(
      id: 'e3',
      date: d(14),
      category: GameCategory.mahjong,
      invest: 80,
      returnAmount: 0,
      currency: 'USD',
      venue: 'Club East',
      ranks: const [3, 2, 4],
      opponents: const [
        OpponentEntry(name: 'Alex', netAmount: -80),
      ],
      durationMinutes: 180,
    ),
    PlayRecord(
      id: 'e4',
      date: d(20),
      category: GameCategory.poker,
      invest: 250,
      returnAmount: 640,
      currency: 'USD',
      venue: 'Online Poker',
      pokerFormat: PokerFormat.tournament,
      blinds: 'MTT',
      durationMinutes: 270,
      memo: 'Final table 3rd place finish',
    ),
    PlayRecord(
      id: 'e5',
      date: d(25),
      category: GameCategory.horseRacing,
      invest: 100,
      returnAmount: 220,
      currency: 'USD',
      venue: 'Trackside',
      raceNumber: '9R',
      betType: 'Exacta',
      selectedNumbers: const [2, 6],
      durationMinutes: 120,
    ),
  ];
  for (final r in samples) {
    await store.addOrUpdateRecord(r);
  }
}

void _setupPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1290, 2796);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('capture ja screenshots', (tester) async {
    _setupPhoneViewport(tester);

    final store = RecordStore();
    await store.init();
    await store.setLocaleCode('ja');
    await store.setMonthlyBudget(100000);
    await _seedJaRecords(store);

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

    // 1. Home
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/ja/01_home.png'),
    );

    // 2. Calendar (select day 12 so the rich Boat Race card is visible)
    await tester.tap(find.text('カレンダー'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/ja/03_calendar.png'),
    );

    // 3. Analytics
    await tester.tap(find.text('分析'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/ja/04_analytics.png'),
    );

    // 4. Settings
    await tester.tap(find.text('設定'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/ja/05_settings.png'),
    );

    // 5. IAP Pro Review Sheet
    await tester.tap(find.text('勝負ノート Pro（買い切り）'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/iap_review_pro.png'),
    );
    Navigator.of(tester.element(find.text('購入を復元する'))).pop();
    await tester.pumpAndSettle();

    // 6. Entry sheet (Mahjong — scoped inside EntrySheet!)
    await tester.tap(find.text('ホーム'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final sheet = find.byType(EntrySheet);
    final categoryRow = find
        .descendant(
          of: sheet,
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
          ),
        )
        .first;
    final mahjongChip = find.descendant(
      of: sheet,
      matching: find.text('麻雀'),
    );
    await tester.scrollUntilVisible(mahjongChip, 160, scrollable: categoryRow);
    await tester.tap(mahjongChip);
    await tester.pumpAndSettle();

    // Add 1 sample opponent and 2 finish ranks so the screen looks rich & authentic
    await tester.tap(find.text('+ 相手を追加'));
    await tester.pumpAndSettle();
    final opName = find.descendant(
      of: sheet,
      matching: find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == '相手の名前',
      ),
    );
    if (opName.evaluate().isNotEmpty) {
      await tester.enterText(opName.first, '田中さん');
      await tester.pumpAndSettle();
    }
    final verticalList = find
        .descendant(
          of: sheet,
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        )
        .first;
    final rank1 = find.descendant(of: sheet, matching: find.text('1位'));
    await tester.scrollUntilVisible(rank1, 200, scrollable: verticalList);
    await tester.tap(rank1);
    await tester.tap(find.descendant(of: sheet, matching: find.text('2位')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('今日の収支'),
      -260,
      scrollable: verticalList,
    );
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/ja/02_entry_mahjong.png'),
    );
  });

  testWidgets('capture en-US screenshots', (tester) async {
    _setupPhoneViewport(tester);

    final store = RecordStore();
    await store.init();
    await _seedEnRecords(store);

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

    // 1. Home
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/en-US/01_home.png'),
    );

    // 2. Calendar (select day 3 so Poker card shows)
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/en-US/03_calendar.png'),
    );

    // 3. Analytics
    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/en-US/04_analytics.png'),
    );

    // 4. Settings
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/en-US/05_settings.png'),
    );

    // 5. Entry sheet (Poker)
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/en-US/02_entry_poker.png'),
    );
  });
}
