import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/play_record.dart';
import '../services/record_store.dart';
import '../theme/app_theme.dart';
import '../widgets/trend_chart.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.anchorMonth});

  final DateTime anchorMonth;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.all;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecordStore>();
    final l10n = AppL10n.of(context, overrideCode: store.localeCode);
    final c = ShobuColors.of(context);

    final list = store.recordsForPeriod(_period, widget.anchorMonth);
    final totalNet = store.totalNet(list);
    final trend = store.buildCumulativeTrend(list);
    final byCat = store.summarizeByCategory(list);
    final opponents = store.summarizeMahjongOpponents(list);
    final venues = store.summarizeByVenue(list);
    final machines = store.summarizeByMachine(list);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.analyticsTitle,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _PeriodSegmented(
                period: _period,
                l10n: l10n,
                onChanged: (p) => setState(() => _period = p),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Cumulative trend card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l10n.cumulativeTrend,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        l10n.formatSigned(
                          totalNet,
                          currency: store.defaultCurrency,
                        ),
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: totalNet >= 0 ? c.win : c.loss,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CumulativeTrendChart(points: trend, isEn: l10n.isEn),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ROI by category
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.categoryRoi,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (byCat.isEmpty)
                    Text(
                      l10n.noRecordsYet,
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    )
                  else
                    for (final item in byCat) ...[
                      _CategoryBarRow(
                        summary: item,
                        l10n: l10n,
                        currency: store.defaultCurrency,
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ),

          if (opponents.isNotEmpty) ...[
            const SizedBox(height: 12),
            _LeaderboardCard(
              title: l10n.mahjongLeaderboard,
              items: opponents,
              l10n: l10n,
              currency: store.defaultCurrency,
            ),
          ],

          if (venues.isNotEmpty) ...[
            const SizedBox(height: 12),
            _LeaderboardCard(
              title: l10n.venueLeaderboard,
              items: venues.take(6).toList(),
              l10n: l10n,
              currency: store.defaultCurrency,
            ),
          ],

          if (machines.isNotEmpty) ...[
            const SizedBox(height: 12),
            _LeaderboardCard(
              title: l10n.machineLeaderboard,
              items: machines.take(6).toList(),
              l10n: l10n,
              currency: store.defaultCurrency,
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodSegmented extends StatelessWidget {
  const _PeriodSegmented({
    required this.period,
    required this.l10n,
    required this.onChanged,
  });

  final AnalyticsPeriod period;
  final AppL10n l10n;
  final ValueChanged<AnalyticsPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    final entries = [
      (AnalyticsPeriod.month, l10n.periodMonth),
      (AnalyticsPeriod.year, l10n.periodYear),
      (AnalyticsPeriod.all, l10n.periodAll),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (p, label) in entries)
            InkWell(
              onTap: () => onChanged(p),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: period == p ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: period == p ? Colors.white : c.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryBarRow extends StatelessWidget {
  const _CategoryBarRow({
    required this.summary,
    required this.l10n,
    required this.currency,
  });

  final CategorySummary summary;
  final AppL10n l10n;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    final positive = summary.netProfit >= 0;
    final barRatio = summary.recoveryRate != null
        ? (summary.recoveryRate! / 200.0).clamp(0.08, 1.0)
        : (positive ? 0.65 : 0.35);
    final rightLabel = summary.recoveryRate != null
        ? '${summary.recoveryRate!.round()}% (${l10n.formatSigned(summary.netProfit, currency: currency)})'
        : '(${l10n.formatSigned(summary.netProfit, currency: currency)})';

    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            summary.category.label(isEnglish: l10n.isEn),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: math.max(0.08, barRatio),
              minHeight: 8,
              backgroundColor: c.chipBg,
              valueColor: AlwaysStoppedAnimation(positive ? c.win : c.loss),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          rightLabel,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: positive ? c.win : c.loss,
          ),
        ),
      ],
    );
  }
}

class _LeaderboardCard extends StatelessWidget {
  const _LeaderboardCard({
    required this.title,
    required this.items,
    required this.l10n,
    required this.currency,
  });

  final String title;
  final List<NamedSummary> items;
  final AppL10n l10n;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(color: c.border, height: 14),
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.chipBg,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: c.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      items[i].name,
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
                  Text(
                    l10n.isEn ? '${items[i].sessions}x' : '${items[i].sessions}回',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l10n.formatSigned(items[i].netProfit, currency: currency),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: items[i].netProfit >= 0 ? c.win : c.loss,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
