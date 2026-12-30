import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppL10n {
  const AppL10n({required this.isEn});

  final bool isEn;

  static AppL10n of(BuildContext context, {String overrideCode = 'auto'}) {
    if (overrideCode == 'en') return const AppL10n(isEn: true);
    if (overrideCode == 'ja') return const AppL10n(isEn: false);
    final code = Localizations.localeOf(context).languageCode;
    return AppL10n(isEn: code != 'ja');
  }

  static final NumberFormat _intFmt = NumberFormat('#,###');

  String currencySymbol(String currency) => currency == 'USD' ? '\$' : '¥';

  String formatMoney(int amount, {String currency = 'JPY'}) {
    final abs = _intFmt.format(amount.abs());
    final sym = currencySymbol(currency);
    return amount < 0 ? '-$sym$abs' : '$sym$abs';
  }

  String formatSigned(int amount, {String currency = 'JPY'}) {
    final abs = _intFmt.format(amount.abs());
    final sym = currencySymbol(currency);
    if (amount > 0) return '+$sym$abs';
    if (amount < 0) return '-$sym$abs';
    return '${sym}0';
  }

  String formatCompactSigned(int amount) {
    final sign = amount > 0 ? '+' : (amount < 0 ? '-' : '');
    final abs = amount.abs();
    if (abs >= 10000) {
      final k = abs / 1000.0;
      final str = k % 1 == 0 ? k.toStringAsFixed(0) : k.toStringAsFixed(1);
      return '$sign${str}k';
    }
    if (abs >= 1000) {
      final k = abs / 1000.0;
      final str = k % 1 == 0 ? k.toStringAsFixed(0) : k.toStringAsFixed(1);
      return '$sign${str}k';
    }
    return '$sign$abs';
  }

  String get appTitle => isEn ? 'PlayLedger' : '勝負ノート';
  String get navHome => isEn ? 'Home' : 'ホーム';
  String get navCalendar => isEn ? 'Calendar' : 'カレンダー';
  String get navAnalytics => isEn ? 'Analytics' : '分析';
  String get navSettings => isEn ? 'Settings' : '設定';
  String get addEntry => isEn ? '+ Log' : '+ 記録';
  String get addEntryTitle => isEn ? 'Log Session' : '記録を追加';
  String get editEntryTitle => isEn ? 'Edit Session' : '記録を編集';
  String get saveEntry => isEn ? 'Save Session' : '記録を保存する';
  String get deleteEntry => isEn ? 'Delete' : '削除';
  String get cancel => isEn ? 'Cancel' : 'キャンセル';
  String get allLabel => isEn ? 'All' : 'すべて';
  String get seeAll => isEn ? 'See all' : 'すべて見る';

  // Home
  String get monthlyNetTitle => isEn ? 'Monthly Net' : '今月の純収支';
  String get recoveryRate => isEn ? 'ROI' : '回収率';
  String get winRate => isEn ? 'Win Rate' : '勝率';
  String get hourlyRate => isEn ? 'Hourly' : '稼働時給';
  String get investLabel => isEn ? 'Invest' : '投資';
  String get returnLabel => isEn ? 'Return' : '回収';
  String get budgetTitle => isEn ? 'Monthly Budget Guardrail' : '今月の予算ガードレール';
  String get byCategory => isEn ? 'By Category' : '種目別の収支';
  String get recentSessions => isEn ? 'Recent Sessions' : '最近の記録';
  String get noRecordsYet =>
      isEn ? 'No sessions logged yet. Tap "+ Log" to add your first entry.' : 'まだ記録がありません。右下の「+ 記録」から追加しましょう。';

  // Entry fields
  String get venueLabel => isEn ? 'Venue / Location' : '会場・店舗';
  String get searchNearby => isEn ? 'Nearby GPS' : '現在地から検索';
  String get searchingNearby => isEn ? 'Searching...' : '検索中...';
  String get venueHint => isEn ? 'Venue name' : '会場名を入力';
  String get memoLabel => isEn ? 'Memo' : 'メモ';
  String get memoHint =>
      isEn ? 'Notes, strategy, reflections...' : '狙い台や展開メモなど';
  String get doneLabel => isEn ? 'Done' : '完了';
  String get addPhoto => isEn ? '+ Add Photo' : '+ 写真を追加';
  String get durationHours => isEn ? 'Hours' : '稼働時間 (h)';
  String get catalogUpdatedBadge => isEn ? 'Catalog synced' : '最新リスト対応';

  // Mahjong
  String get mahjongNetLabel => isEn ? 'Session Net' : '今日の収支';
  String get mahjongNetHelper => isEn
      ? 'Enter total directly or apply from opponent breakdown'
      : '合計を直接入力、または下の相手別内訳から反映';
  String get mahjongOpponentsTitle =>
      isEn ? 'Opponent Breakdown' : '対戦相手ごとの収支内訳';
  String get addOpponent => isEn ? '+ Opponent' : '+ 相手を追加';
  String get tableFeeLabel => isEn ? 'Table / Venue Fee' : '場代・卓代';
  String get frequentOpponents => isEn ? 'Recent:' : 'よく打つ相手:';
  String get mahjongRanksLabel => isEn ? 'Finishes (1st–4th)' : '着順（半荘ごと）';

  // Public Racing
  String get raceNumberLabel => isEn ? 'Race No.' : 'レース番号';
  String get raceNameLabel => isEn ? 'Race Name' : 'レース名（任意）';
  String get betTypeLabel => isEn ? 'Bet Type' : '券種';
  String get numberPickerLabel => isEn ? 'Tap Numbers' : '番号タップで選択';
  String get participantsLabel => isEn ? 'Horses / Jockeys / Racers' : '馬名・騎手・選手';

  // Poker
  String get pokerCash => isEn ? 'Cash Game' : 'キャッシュゲーム';
  String get pokerTournament => isEn ? 'Tournament (MTT)' : 'トーナメント (MTT)';
  String get blindsLabel => isEn ? 'Blinds' : 'ブラインド';
  String get rebuysLabel => isEn ? 'Rebuys' : 'リバイ';
  String get currencyLabel => isEn ? 'Currency' : '通貨';
  String get buyInLabel => isEn ? 'Buy-in' : 'バイイン（投資）';
  String get cashOutLabel => isEn ? 'Cash-out' : 'キャッシュアウト（回収）';

  // Analytics
  String get analyticsTitle => isEn ? 'Analytics' : '分析レポート';
  String get periodMonth => isEn ? 'Month' : '今月';
  String get periodYear => isEn ? 'Year' : '今年';
  String get periodAll => isEn ? 'All' : '通算';
  String get cumulativeTrend => isEn ? 'Cumulative Profit' : '累計収支推移';
  String get categoryRoi => isEn ? 'ROI by Category' : '種目別の回収率';
  String get mahjongLeaderboard =>
      isEn ? 'Mahjong Opponent Ledger' : '対戦相手別の通算収支・麻雀';
  String get venueLeaderboard => isEn ? 'By Venue' : '会場別の通算収支';
  String get machineLeaderboard => isEn ? 'By Machine' : '機種別の通算収支';

  // Settings
  String get settingsTitle => isEn ? 'Settings' : '設定';
  String get appearanceLabel => isEn ? 'Appearance' : '外観テーマ';
  String get themeLight => isEn ? 'Light' : 'ライト';
  String get themeDark => isEn ? 'Dark' : 'ダーク';
  String get themeAuto => isEn ? 'Auto' : '自動';
  String get languageLabel => isEn ? 'Language' : '表示言語';
  String get budgetSettingLabel => isEn ? 'Monthly Budget Limit' : '月間予算上限';
  String get visibleCategoriesLabel => isEn ? 'Active Categories' : '表示する種目';
  String get faceIdLabel => isEn ? 'Face ID / Passcode Lock' : 'Face ID ロック';
  String get catalogRefreshLabel =>
      isEn ? 'Update Machine & Racer List' : '最新機種・選手リストを更新';
  String get csvExportLabel => isEn ? 'Export CSV Backup' : 'CSV バックアップ書き出し';
  String get csvImportLabel => isEn ? 'Restore from CSV' : 'CSV から復元';
  String get rateAppLabel => isEn ? 'Rate PlayLedger' : 'アプリをレビューして応援する';
  String get reviewDialogTitle =>
      isEn ? 'Enjoying PlayLedger?' : '「勝負ノート」のご利用ありがとうございます';
  String get reviewDialogBody => isEn
      ? 'If you find it helpful, would you mind leaving a rating or review on the App Store?'
      : 'よろしければ App Store で評価・レビューをお聞かせください。';
  String get reviewNow => isEn ? 'Rate Now' : 'レビューする';
  String get reviewLater => isEn ? 'Later' : 'あとで';
  String get proTitle =>
      isEn ? 'PlayLedger Pro (One-Time)' : '勝負ノート Pro（買い切り）';
  String get proUnlockedTitle =>
      isEn ? 'PlayLedger Pro Active' : '勝負ノート Pro 利用中';
  String get proBenefitLine1 => isEn
      ? '• Remove all banner & full-screen video ads'
      : '・バナー・全画面動画広告をすべて永久非表示';
  String get proBenefitLine2 => isEn
      ? '• CSV backup export & restore'
      : '・CSV バックアップ書き出し＆復元に対応';
  String get restorePurchase => isEn ? 'Restore Purchases' : '購入を復元する';
  String get unlockNow => isEn ? 'Unlock' : 'ロック解除';
  String get lockedSubtitle =>
      isEn ? 'Authenticate to view your ledger' : '認証して勝負ノートを開く';

  String formatMonthHeader(DateTime month) =>
      isEn ? DateFormat('MMM yyyy').format(month) : '${month.year}年${month.month}月';

  String formatDatePill(DateTime date) {
    if (isEn) return DateFormat('yyyy/MM/dd (E)').format(date);
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];
    final wd = weekdays[date.weekday - 1];
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}/$m/$d ($wd)';
  }
}
