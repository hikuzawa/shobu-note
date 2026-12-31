// Golden-based store screenshot generator (1290x2796, APP_IPHONE_67).
// Run only via .github/workflows/screenshots.yml:
//   flutter test --update-goldens tool/screenshots/capture_store_screenshots_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shobu_note/main.dart';
import 'package:shobu_note/models/play_record.dart';
import 'package:shobu_note/screens/entry_sheet.dart';
import 'package:shobu_note/screens/settings_screen.dart';
import 'package:shobu_note/services/catalog_service.dart';
import 'package:shobu_note/services/pro_controller.dart';
import 'package:shobu_note/services/record_store.dart';
import 'package:shobu_note/theme/app_theme.dart';

ThemeData _screenshotTheme() {
  final base = AppTheme.buildLight();
  return base.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ShobuColors.light.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontFamily: 'NotoSansJP',
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    ),
  );
}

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

  // Load Noto Sans JP across Roboto, FlutterTest, Ahem, and NotoSansJP
  // so ZERO tofu boxes ever appear in golden captures (including FilledButton).
  final jpReg = File('/tmp/fonts/NotoSansJP-Regular.ttf');
  final jpBold = File('/tmp/fonts/NotoSansJP-Bold.ttf');
  if (jpReg.existsSync()) {
    final regBytes = jpReg.readAsBytesSync();
    final boldBytes = jpBold.existsSync() ? jpBold.readAsBytesSync() : null;
    for (final family in const [
      'Roboto',
      'FlutterTest',
      'Ahem',
      'NotoSansJP',
      '.SF UI Text',
      '.SF UI Display',
    ]) {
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

    // 5. IAP Pro Review Sheet (pump SettingsScreen with explicit NotoSansJP FilledButtonTheme)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider.value(value: catalog),
          ChangeNotifierProvider.value(value: pro),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _screenshotTheme(),
          locale: const Locale('ja'),
          supportedLocales: const [Locale('ja'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('勝負ノート Pro（買い切り）'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/iap_review_pro.png'),
    );
    Navigator.of(tester.element(find.text('購入を復元する'))).pop();
    await tester.pumpAndSettle();

    // 6. Entry sheet (Mahjong — open with explicit NotoSansJP FilledButtonTheme!)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider.value(value: catalog),
          ChangeNotifierProvider.value(value: pro),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _screenshotTheme(),
          locale: const Locale('ja'),
          supportedLocales: const [Locale('ja'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: EntrySheet(
              existing: PlayRecord(
                id: 'preview-mj',
                date: DateTime(
                  DateTime.now().year,
                  DateTime.now().month,
                  12,
                  19,
                  0,
                ),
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
            ),
          ),
        ),
      ),
    );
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

    // 5. Entry sheet (Poker — rich sample record with explicit NotoSansJP FilledButtonTheme)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider.value(value: catalog),
          ChangeNotifierProvider.value(value: pro),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _screenshotTheme(),
          locale: const Locale('en'),
          supportedLocales: const [Locale('ja'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: EntrySheet(
              existing: PlayRecord(
                id: 'preview-pk',
                date: DateTime(
                  DateTime.now().year,
                  DateTime.now().month,
                  3,
                  20,
                  0,
                ),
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
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/en-US/02_entry_poker.png'),
    );
  });
}
