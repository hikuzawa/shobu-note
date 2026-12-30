import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/play_record.dart';
import '../services/record_store.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.selectedMonth,
    required this.onChangeMonth,
    required this.onOpenEntry,
    required this.onSeeAllAnalytics,
    required this.onToggleTheme,
  });

  final DateTime selectedMonth;
  final ValueChanged<DateTime> onChangeMonth;
  final ValueChanged<PlayRecord?> onOpenEntry;
  final VoidCallback onSeeAllAnalytics;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecordStore>();
    final l10n = AppL10n.of(context, overrideCode: store.localeCode);
    final c = ShobuColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final monthRecords =
        store.recordsForMonth(selectedMonth.year, selectedMonth.month);
    final net = store.totalNet(monthRecords);
    final invest = store.totalInvest(monthRecords);
    final ret = store.totalReturn(monthRecords);
    final roi = store.overallRecoveryRate(monthRecords);
    final wl = store.winLossStats(monthRecords);
    final hourly = store.overallHourlyRate(monthRecords);
    final byCat = store.summarizeByCategory(monthRecords);

    final budgetLimit = store.monthlyBudget;
    final budgetRatio =
        budgetLimit > 0 ? (invest / budgetLimit).clamp(0.0, 1.0) : 0.0;
    final remaining = budgetLimit - invest;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
        children: [
          // Single-line clean top bar (never wraps or truncates)
          Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 22, color: c.primary),
              const SizedBox(width: 6),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.appTitle,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _MonthSelectorPill(
                label: l10n.formatMonthHeader(selectedMonth),
                onPrev: () => onChangeMonth(
                  DateTime(selectedMonth.year, selectedMonth.month - 1),
                ),
                onNext: () => onChangeMonth(
                  DateTime(selectedMonth.year, selectedMonth.month + 1),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: onToggleTheme,
                tooltip: l10n.appearanceLabel,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 21,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Hero summary card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l10n.monthlyNetTitle,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: c.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: net >= 0 ? c.winSoft : c.lossSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l10n.isEn
                              ? '${monthRecords.length} plays · ${wl.wins}W'
                              : '${monthRecords.length}戦${wl.wins}勝',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: net >= 0 ? c.win : c.loss,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.formatSigned(net, currency: store.defaultCurrency),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: net > 0
                            ? c.win
                            : (net < 0 ? c.loss : c.textPrimary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Divider(color: c.border, height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCell(
                          label: l10n.recoveryRate,
                          value: roi != null ? '${roi.toStringAsFixed(1)}%' : '—',
                          valueColor: c.textPrimary,
                        ),
                      ),
                      Container(width: 1, height: 32, color: c.border),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: _MetricCell(
                            label: l10n.winRate,
                            value: monthRecords.isEmpty
                                ? '—'
                                : '${wl.winRate.round()}%',
                            sub: monthRecords.isEmpty
                                ? null
                                : (l10n.isEn
                                    ? '${wl.wins}W ${wl.losses}L'
                                    : '${wl.wins}勝${wl.losses}敗'),
                            valueColor: c.textPrimary,
                          ),
                        ),
                      ),
                      Container(width: 1, height: 32, color: c.border),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 10),
                          child: _MetricCell(
                            label: l10n.hourlyRate,
                            value: hourly != null
                                ? '${l10n.formatSigned(hourly.round(), currency: store.defaultCurrency)}/h'
                                : '—',
                            valueColor: hourly == null
                                ? c.textPrimary
                                : (hourly >= 0 ? c.win : c.loss),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        '${l10n.investLabel} ${l10n.formatMoney(invest, currency: store.defaultCurrency)}',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: c.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${l10n.returnLabel} ${l10n.formatMoney(ret, currency: store.defaultCurrency)}',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (budgetLimit > 0) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 18,
                          color: remaining < 0 ? c.loss : c.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.budgetTitle,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: remaining < 0
                                ? c.lossSoft
                                : c.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            remaining >= 0
                                ? (l10n.isEn
                                    ? 'Left ${l10n.formatMoney(remaining, currency: store.defaultCurrency)}'
                                    : '残り ${l10n.formatMoney(remaining, currency: store.defaultCurrency)}')
                                : (l10n.isEn
                                    ? 'Over ${l10n.formatMoney(remaining.abs(), currency: store.defaultCurrency)}'
                                    : '超過 ${l10n.formatMoney(remaining.abs(), currency: store.defaultCurrency)}'),
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: remaining < 0 ? c.loss : c.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: budgetRatio,
                        minHeight: 8,
                        backgroundColor: c.border,
                        valueColor: AlwaysStoppedAnimation(
                          remaining < 0
                              ? c.loss
                              : (budgetRatio >= 0.8 ? c.loss : c.primary),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.isEn
                          ? 'Used ${l10n.formatMoney(invest, currency: store.defaultCurrency)} of ${l10n.formatMoney(budgetLimit, currency: store.defaultCurrency)} monthly limit'
                          : '月間投資上限 ${l10n.formatMoney(budgetLimit, currency: store.defaultCurrency)} のうち ${l10n.formatMoney(invest, currency: store.defaultCurrency)} 使用',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                l10n.byCategory,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onSeeAllAnalytics,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.seeAll,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.primary,
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 16, color: c.primary),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (byCat.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  l10n.noRecordsYet,
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < byCat.length; i++) ...[
                    if (i > 0) Divider(color: c.border, height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: c.chipBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              byCat[i].category.icon,
                              size: 19,
                              color: c.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  byCat[i].category.label(isEnglish: l10n.isEn),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                                Text(
                                  l10n.isEn
                                      ? '${byCat[i].sessions} sessions'
                                      : '${byCat[i].sessions}回',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                l10n.formatSigned(
                                  byCat[i].netProfit,
                                  currency: store.defaultCurrency,
                                ),
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: byCat[i].netProfit >= 0
                                      ? c.win
                                      : c.loss,
                                ),
                              ),
                              Text(
                                byCat[i].recoveryRate != null
                                    ? '(${byCat[i].recoveryRate!.round()}%)'
                                    : '(—)',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

          if (monthRecords.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              l10n.recentSessions,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            for (final rec in monthRecords.take(5)) ...[
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onOpenEntry(rec),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rec.venue.isNotEmpty
                                    ? rec.venue
                                    : rec.category.label(isEnglish: l10n.isEn),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _subtitleFor(rec, l10n),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          l10n.formatSigned(
                            rec.netProfit,
                            currency: rec.currency,
                          ),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: rec.netProfit >= 0 ? c.win : c.loss,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }

  String _subtitleFor(PlayRecord rec, AppL10n l10n) {
    final cat = rec.category.label(isEnglish: l10n.isEn);
    final date = '${rec.date.month}/${rec.date.day}';
    if (rec.machineName.isNotEmpty) {
      return '$cat（${rec.machineName}）・$date';
    }
    if (rec.raceNumber.isNotEmpty || rec.selectedNumbers.isNotEmpty) {
      final extra = [
        if (rec.raceNumber.isNotEmpty) rec.raceNumber,
        if (rec.selectedNumbers.isNotEmpty) rec.selectedNumbers.join('-'),
      ].join(' ');
      return '$cat・$extra・$date';
    }
    if (rec.opponents.isNotEmpty) {
      return '$cat（${rec.opponents.map((o) => o.name).take(2).join('・')}）・$date';
    }
    return '$cat・$date';
  }
}

class _MonthSelectorPill extends StatelessWidget {
  const _MonthSelectorPill({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onPrev,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(Icons.chevron_left, size: 18, color: c.textSecondary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ),
          InkWell(
            onTap: onNext,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(Icons.chevron_right, size: 18, color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    required this.valueColor,
    this.sub,
  });

  final String label;
  final String value;
  final Color valueColor;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: c.textSecondary),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: valueColor,
                ),
              ),
              if (sub != null) ...[
                const SizedBox(width: 4),
                Text(
                  '($sub)',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(fontSize: 10.5, color: c.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
