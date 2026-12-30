import 'package:flutter/material.dart';

import '../models/play_record.dart';
import '../theme/app_theme.dart';

/// Race number (1R–12R) & color-coded runner number tap picker for public racing
/// (Boat Race 1–6, Auto Race 1–8, Keirin 1–9, Horse Racing 1–18).
class NumberBetPicker extends StatelessWidget {
  const NumberBetPicker({
    super.key,
    required this.category,
    required this.selectedRaceNumber,
    required this.selectedNumbers,
    required this.onRaceChanged,
    required this.onToggleNumber,
    required this.onClearNumbers,
    required this.raceLabel,
    required this.pickerLabel,
    required this.isEn,
  });

  final GameCategory category;
  final String selectedRaceNumber;
  final List<int> selectedNumbers;
  final ValueChanged<String> onRaceChanged;
  final ValueChanged<int> onToggleNumber;
  final VoidCallback onClearNumbers;
  final String raceLabel;
  final String pickerLabel;
  final bool isEn;

  /// Official-style runner colors for quick visual recognition.
  static ({Color bg, Color fg, Color border}) numberStyle(
    GameCategory category,
    int number,
    ShobuColors c,
  ) {
    if (category == GameCategory.boatRace) {
      return switch (number) {
        1 => (
            bg: Colors.white,
            fg: const Color(0xFF111827),
            border: const Color(0xFF9CA3AF),
          ),
        2 => (
            bg: const Color(0xFF1F2937),
            fg: Colors.white,
            border: const Color(0xFF1F2937),
          ),
        3 => (
            bg: const Color(0xFFDC2626),
            fg: Colors.white,
            border: const Color(0xFFDC2626),
          ),
        4 => (
            bg: const Color(0xFF2563EB),
            fg: Colors.white,
            border: const Color(0xFF2563EB),
          ),
        5 => (
            bg: const Color(0xFFEAB308),
            fg: const Color(0xFF111827),
            border: const Color(0xFFCA8A04),
          ),
        6 => (
            bg: const Color(0xFF16A34A),
            fg: Colors.white,
            border: const Color(0xFF16A34A),
          ),
        _ => (bg: c.chipBg, fg: c.textPrimary, border: c.border),
      };
    }
    if (category == GameCategory.keirin || category == GameCategory.autoRace) {
      return switch (number) {
        1 => (
            bg: Colors.white,
            fg: const Color(0xFF111827),
            border: const Color(0xFF9CA3AF),
          ),
        2 => (
            bg: const Color(0xFF1F2937),
            fg: Colors.white,
            border: const Color(0xFF1F2937),
          ),
        3 => (
            bg: const Color(0xFFDC2626),
            fg: Colors.white,
            border: const Color(0xFFDC2626),
          ),
        4 => (
            bg: const Color(0xFF2563EB),
            fg: Colors.white,
            border: const Color(0xFF2563EB),
          ),
        5 => (
            bg: const Color(0xFFEAB308),
            fg: const Color(0xFF111827),
            border: const Color(0xFFCA8A04),
          ),
        6 => (
            bg: const Color(0xFF16A34A),
            fg: Colors.white,
            border: const Color(0xFF16A34A),
          ),
        7 => (
            bg: const Color(0xFFEA580C),
            fg: Colors.white,
            border: const Color(0xFFEA580C),
          ),
        8 => (
            bg: const Color(0xFFEC4899),
            fg: Colors.white,
            border: const Color(0xFFEC4899),
          ),
        9 => (
            bg: const Color(0xFF7C3AED),
            fg: Colors.white,
            border: const Color(0xFF7C3AED),
          ),
        _ => (bg: c.chipBg, fg: c.textPrimary, border: c.border),
      };
    }
    // Horse racing 1–18 (clean neutral slate, selected gets primary highlight)
    return (bg: c.chipBg, fg: c.textPrimary, border: c.border);
  }

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    final maxNum = category.maxRunnerNumber;
    if (maxNum <= 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          raceLabel,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 12,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, index) {
              final label = '${index + 1}R';
              final selected = selectedRaceNumber == label;
              return InkWell(
                onTap: () => onRaceChanged(selected ? '' : label),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? c.primary : c.chipBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? c.primary : c.border,
                    ),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : c.textPrimary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                selectedNumbers.isEmpty
                    ? pickerLabel
                    : '$pickerLabel: ${selectedNumbers.join('-')}',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selectedNumbers.isEmpty ? c.textSecondary : c.primary,
                ),
              ),
            ),
            if (selectedNumbers.isNotEmpty)
              TextButton(
                onPressed: onClearNumbers,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  isEn ? 'Clear' : 'クリア',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var n = 1; n <= maxNum; n++) _buildNumberButton(n, maxNum, c),
          ],
        ),
      ],
    );
  }

  Widget _buildNumberButton(int number, int maxNum, ShobuColors c) {
    final selected = selectedNumbers.contains(number);
    final isHorse = category == GameCategory.horseRacing;
    final palette = numberStyle(category, number, c);
    final bg = isHorse
        ? (selected ? c.primary : c.chipBg)
        : palette.bg;
    final fg = isHorse
        ? (selected ? Colors.white : c.textPrimary)
        : palette.fg;

    return InkWell(
      key: ValueKey('runner-num-$number'),
      onTap: () => onToggleNumber(number),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: maxNum <= 9 ? 44 : 40,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg.withValues(alpha: selected || isHorse ? 1.0 : 0.72),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? c.primary : palette.border,
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: c.primary.withValues(alpha: 0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          '$number',
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: fg,
          ),
        ),
      ),
    );
  }
}
