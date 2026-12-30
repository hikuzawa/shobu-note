import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/play_record.dart';
import '../services/record_store.dart';
import '../theme/app_theme.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.selectedMonth,
    required this.selectedDay,
    required this.onSelectDay,
    required this.onChangeMonth,
    required this.onOpenEntry,
  });

  final DateTime selectedMonth;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelectDay;
  final ValueChanged<DateTime> onChangeMonth;
  final ValueChanged<PlayRecord?> onOpenEntry;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  GameCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecordStore>();
    final l10n = AppL10n.of(context, overrideCode: store.localeCode);
    final c = ShobuColors.of(context);
    final visible = store.visibleCategories(isEnglish: l10n.isEn);

    final year = widget.selectedMonth.year;
    final month = widget.selectedMonth.month;
    final monthRecords = store.recordsForMonth(year, month, filter: _filter);
    final monthNet = store.totalNet(monthRecords);

    // Build daily totals
    final dayNets = <int, int>{};
    for (final r in monthRecords) {
      dayNets[r.date.day] = (dayNets[r.date.day] ?? 0) + r.netProfit;
    }
    final winDays = dayNets.values.where((v) => v > 0).length;
    final lossDays = dayNets.values.where((v) => v < 0).length;

    final firstOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1; // Mon=0..Sun=6
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final activeDay =
        (widget.selectedDay.year == year && widget.selectedDay.month == month)
            ? widget.selectedDay
            : DateTime(year, month, 1);
    final dayRecords = store.recordsForDay(activeDay, filter: _filter);
    final dayTotal = store.totalNet(dayRecords);

    final weekdayLabels = l10n.isEn
        ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        : const ['月', '火', '水', '木', '金', '土', '日'];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
        children: [
          Row(
            children: [
              Text(
                l10n.navCalendar,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 32,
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
                      onTap: () => widget.onChangeMonth(DateTime(year, month - 1)),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(Icons.chevron_left, size: 17, color: c.textSecondary),
                      ),
                    ),
                    Text(
                      l10n.formatMonthHeader(widget.selectedMonth),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    InkWell(
                      onTap: () => widget.onChangeMonth(DateTime(year, month + 1)),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(Icons.chevron_right, size: 17, color: c.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: monthNet >= 0 ? c.winSoft : c.lossSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l10n.formatSigned(monthNet, currency: store.defaultCurrency),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: monthNet >= 0 ? c.win : c.loss,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Category filter chips
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _FilterChip(
                  label: l10n.allLabel,
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                for (final cat in visible) ...[
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: cat.label(isEnglish: l10n.isEn),
                    selected: _filter == cat,
                    onTap: () => setState(() => _filter = cat),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Calendar card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: Center(
                            child: Text(
                              weekdayLabels[i],
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: i == 5
                                    ? c.primary
                                    : (i == 6 ? c.loss : c.textSecondary),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: totalCells,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      childAspectRatio: 0.92,
                    ),
                    itemBuilder: (_, idx) {
                      final dayNum = idx - leadingBlanks + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) {
                        return const SizedBox.shrink();
                      }
                      final net = dayNets[dayNum];
                      final isSelected = activeDay.day == dayNum;
                      return InkWell(
                        onTap: () => widget.onSelectDay(
                          DateTime(year, month, dayNum),
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? c.primary.withValues(alpha: 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: isSelected
                                ? Border.all(color: c.primary, width: 1.6)
                                : null,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNum',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: c.textPrimary,
                                ),
                              ),
                              if (net != null) ...[
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    l10n.formatCompactSigned(net),
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: net > 0
                                          ? c.win
                                          : (net < 0 ? c.loss : c.textSecondary),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Divider(color: c.border, height: 1),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendDot(
                        color: c.win,
                        label: l10n.isEn ? 'Win $winDays' : '勝ち $winDays日',
                      ),
                      const SizedBox(width: 16),
                      _LegendDot(
                        color: c.loss,
                        label: l10n.isEn ? 'Loss $lossDays' : '負け $lossDays日',
                      ),
                      const SizedBox(width: 16),
                      Text(
                        l10n.isEn
                            ? 'Active ${dayNets.length}d'
                            : '稼働 ${dayNets.length}日',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Text(
                l10n.isEn
                    ? l10n.formatDatePill(activeDay)
                    : '${activeDay.month}月${activeDay.day}日の記録',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              if (dayRecords.isNotEmpty)
                Text(
                  l10n.formatSigned(dayTotal, currency: store.defaultCurrency),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: dayTotal >= 0 ? c.win : c.loss,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (dayRecords.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l10n.isEn ? 'No sessions on this day.' : 'この日の記録はありません。',
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
              ),
            )
          else
            for (final rec in dayRecords) ...[
              _SessionDetailCard(
                record: rec,
                l10n: l10n,
                onTap: () => widget.onOpenEntry(rec),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.primary : c.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : c.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(fontSize: 11.5, color: c.textSecondary),
        ),
      ],
    );
  }
}

class _SessionDetailCard extends StatelessWidget {
  const _SessionDetailCard({
    required this.record,
    required this.l10n,
    required this.onTap,
  });

  final PlayRecord record;
  final AppL10n l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    final details = <String>[
      if (record.machineName.isNotEmpty) record.machineName,
      if (record.machineNumber.isNotEmpty)
        l10n.isEn ? '#${record.machineNumber}' : '${record.machineNumber}番台',
      if (record.raceNumber.isNotEmpty) record.raceNumber,
      if (record.raceName.isNotEmpty) record.raceName,
      if (record.betType.isNotEmpty) record.betType,
      if (record.selectedNumbers.isNotEmpty) record.selectedNumbers.join('-'),
      if (record.blinds.isNotEmpty) record.blinds,
      if (record.durationMinutes > 0)
        '${(record.durationMinutes / 60).toStringAsFixed(1)}h',
      if (record.tableFee > 0)
        '${l10n.tableFeeLabel} ${l10n.formatMoney(record.tableFee, currency: record.currency)}',
    ];

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      record.category.label(isEnglish: l10n.isEn),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: c.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      record.venue.isNotEmpty
                          ? record.venue
                          : record.category.label(isEnglish: l10n.isEn),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.formatSigned(
                      record.netProfit,
                      currency: record.currency,
                    ),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: record.netProfit >= 0 ? c.win : c.loss,
                    ),
                  ),
                ],
              ),
              if (details.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  details.join('・'),
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
              if (record.opponents.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final op in record.opponents)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: op.netAmount >= 0 ? c.winSoft : c.lossSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${op.name} ${l10n.formatSigned(op.netAmount, currency: record.currency)}',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: op.netAmount >= 0 ? c.win : c.loss,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (record.participants.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final p in record.participants)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.chipBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          p,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 11,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (record.memo.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: c.chipBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    record.memo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
