import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_l10n.dart';

/// Handles App Store review link in Settings and periodic non-intrusive
/// review requests for users who haven't reviewed yet.
class ReviewService {
  ReviewService._();

  static const String appStoreId = '6854074565';

  static const String _keyHasReviewed = 'shobu_review_has_reviewed';
  static const String _keyLastPromptMs = 'shobu_review_last_prompt_ms';
  static const String _keyTotalSaves = 'shobu_review_total_saves';
  static const String _keySavesAtLastPrompt = 'shobu_review_saves_at_last_prompt';

  /// Pure decision logic for periodic review prompting (unit-testable).
  static bool shouldPrompt({
    required bool hasReviewed,
    required int totalSaves,
    required int savesAtLastPrompt,
    required DateTime? lastPromptAt,
    required DateTime now,
  }) {
    if (hasReviewed) return false;
    if (lastPromptAt == null) {
      return totalSaves >= 3;
    }
    return now.difference(lastPromptAt).inDays >= 14 &&
        (totalSaves - savesAtLastPrompt) >= 5;
  }

  /// Increments saved record counter and returns whether to prompt now.
  static Future<bool> recordSaveAndCheckPrompt({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final total = (prefs.getInt(_keyTotalSaves) ?? 0) + 1;
    await prefs.setInt(_keyTotalSaves, total);

    final hasReviewed = prefs.getBool(_keyHasReviewed) ?? false;
    final lastMs = prefs.getInt(_keyLastPromptMs);
    final savesAtLast = prefs.getInt(_keySavesAtLastPrompt) ?? 0;

    return shouldPrompt(
      hasReviewed: hasReviewed,
      totalSaves: total,
      savesAtLastPrompt: savesAtLast,
      lastPromptAt:
          lastMs != null ? DateTime.fromMillisecondsSinceEpoch(lastMs) : null,
      now: now ?? DateTime.now(),
    );
  }

  static Future<void> _markPromptedLater() async {
    final prefs = await SharedPreferences.getInstance();
    final total = prefs.getInt(_keyTotalSaves) ?? 0;
    await prefs.setInt(_keyLastPromptMs, DateTime.now().millisecondsSinceEpoch);
    await prefs.setInt(_keySavesAtLastPrompt, total);
  }

  static Future<void> _markReviewed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasReviewed, true);
    await prefs.setInt(_keyLastPromptMs, DateTime.now().millisecondsSinceEpoch);
  }

  /// Opens the App Store listing directly for Settings "Rate App" action.
  static Future<void> openStoreReview() async {
    await _markReviewed();
    try {
      await InAppReview.instance.openStoreListing(appStoreId: appStoreId);
    } catch (_) {
      // Safe no-op in tests or unsupported environments.
    }
  }

  /// Shows a gentle review dialog if user has not reviewed yet.
  static Future<void> showReviewDialogIfEligible(
    BuildContext context,
    AppL10n l10n,
  ) async {
    final action = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.reviewDialogTitle),
        content: Text(l10n.reviewDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.reviewLater),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.reviewNow),
          ),
        ],
      ),
    );
    if (action == true) {
      await _markReviewed();
      try {
        final inAppReview = InAppReview.instance;
        if (await inAppReview.isAvailable()) {
          await inAppReview.requestReview();
        } else {
          await inAppReview.openStoreListing(appStoreId: appStoreId);
        }
      } catch (_) {
        // Safe no-op in tests or unsupported environments.
      }
    } else if (action == false) {
      await _markPromptedLater();
    }
  }
}
