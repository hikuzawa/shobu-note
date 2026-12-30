import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'l10n/app_l10n.dart';
import 'models/play_record.dart';
import 'screens/analytics_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/entry_sheet.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/ad_service.dart';
import 'services/catalog_service.dart';
import 'services/native_bridge.dart';
import 'services/pro_controller.dart';
import 'services/record_store.dart';
import 'services/review_service.dart';
import 'theme/app_theme.dart';
import 'widgets/lock_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = RecordStore();
  final catalog = CatalogService();
  final pro = ProController();

  await Future.wait([
    store.init(),
    catalog.init(),
    pro.init(),
  ]);
  // Background non-blocking catalog & AdMob init
  catalog.refreshFromRemote();
  AdService.init();

  runApp(
    ShobuNoteApp(
      store: store,
      catalog: catalog,
      pro: pro,
    ),
  );
}

class ShobuNoteApp extends StatelessWidget {
  const ShobuNoteApp({
    super.key,
    required this.store,
    required this.catalog,
    required this.pro,
    this.enableAds = true,
  });

  final RecordStore store;
  final CatalogService catalog;
  final ProController pro;
  final bool enableAds;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider.value(value: catalog),
        ChangeNotifierProvider.value(value: pro),
      ],
      child: Consumer<RecordStore>(
        builder: (context, s, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: '勝負ノート',
          theme: AppTheme.buildLight(),
          darkTheme: AppTheme.buildDark(),
          themeMode: s.themeMode,
          locale: s.locale,
          supportedLocales: const [Locale('ja'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _MainShell(enableAds: enableAds),
        ),
      ),
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell({required this.enableAds});

  final bool enableAds;

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime.now();
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final store = context.read<RecordStore>();
    if (store.faceIdEnabled) {
      _locked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _attemptUnlock());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final store = context.read<RecordStore>();
    if (!store.faceIdEnabled) return;
    if (state == AppLifecycleState.paused) {
      setState(() => _locked = true);
    } else if (state == AppLifecycleState.resumed && _locked) {
      _attemptUnlock();
    }
  }

  Future<void> _attemptUnlock() async {
    if (!mounted) return;
    final store = context.read<RecordStore>();
    final l10n = AppL10n.of(context, overrideCode: store.localeCode);
    final ok = await NativeBridge.authenticate(reason: l10n.lockedSubtitle);
    if (mounted && ok) {
      setState(() => _locked = false);
    }
  }

  void _changeMonth(DateTime m) {
    final now = DateTime.now();
    setState(() {
      _selectedMonth = DateTime(m.year, m.month);
      if (_selectedDay.year != m.year || _selectedDay.month != m.month) {
        _selectedDay = (m.year == now.year && m.month == now.month)
            ? now
            : DateTime(m.year, m.month, 1);
      }
    });
  }

  Future<void> _openEntry(
    PlayRecord? existing, {
    DateTime? initialDate,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EntrySheet(
        existing: existing,
        initialDate: initialDate,
      ),
    );
    if (saved == true && mounted) {
      final pro = context.read<ProController>();
      final store = context.read<RecordStore>();
      final l10n = AppL10n.of(context, overrideCode: store.localeCode);
      final shownAd = await AdService.maybeShowAfterSave(
        isPro: pro.isPro,
        enabled: widget.enableAds,
      );
      final shouldAskReview = await ReviewService.recordSaveAndCheckPrompt();
      if (shouldAskReview && !shownAd && mounted) {
        await ReviewService.showReviewDialogIfEligible(context, l10n);
      }
    }
  }

  void _toggleLightDark() {
    final store = context.read<RecordStore>();
    final isCurrentlyDark = Theme.of(context).brightness == Brightness.dark;
    store.setThemePreference(
      isCurrentlyDark ? AppThemePreference.light : AppThemePreference.dark,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecordStore>();
    final l10n = AppL10n.of(context, overrideCode: store.localeCode);
    final c = ShobuColors.of(context);

    if (_locked && store.faceIdEnabled) {
      return LockOverlay(l10n: l10n, onUnlock: _attemptUnlock);
    }

    final pages = [
      HomeScreen(
        selectedMonth: _selectedMonth,
        onChangeMonth: _changeMonth,
        onOpenEntry: _openEntry,
        onSeeAllAnalytics: () => setState(() => _tabIndex = 2),
        onToggleTheme: _toggleLightDark,
      ),
      CalendarScreen(
        selectedMonth: _selectedMonth,
        selectedDay: _selectedDay,
        onSelectDay: (d) => setState(() => _selectedDay = d),
        onChangeMonth: _changeMonth,
        onOpenEntry: _openEntry,
      ),
      AnalyticsScreen(anchorMonth: _selectedMonth),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      floatingActionButton: _tabIndex <= 1
          ? FloatingActionButton.extended(
              onPressed: () => _openEntry(
                null,
                initialDate: _tabIndex == 1 ? _selectedDay : null,
              ),
              backgroundColor: c.primary,
              foregroundColor: Colors.white,
              elevation: 2,
              label: Text(
                l10n.addEntry,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          : null,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BottomAdBanner(enabled: widget.enableAds),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (idx) {
                final switchingToAnalytics = idx == 2 && _tabIndex != 2;
                setState(() => _tabIndex = idx);
                if (switchingToAnalytics) {
                  final pro = context.read<ProController>();
                  AdService.maybeShowOnAnalyticsTab(
                    isPro: pro.isPro,
                    enabled: widget.enableAds,
                  );
                }
              },
              height: 62,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: l10n.navHome,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.calendar_today_outlined),
                  selectedIcon: const Icon(Icons.calendar_month_rounded),
                  label: l10n.navCalendar,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bar_chart_outlined),
                  selectedIcon: const Icon(Icons.bar_chart_rounded),
                  label: l10n.navAnalytics,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings_rounded),
                  label: l10n.navSettings,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
