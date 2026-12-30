import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../theme/app_theme.dart';

class LockOverlay extends StatelessWidget {
  const LockOverlay({
    super.key,
    required this.l10n,
    required this.onUnlock,
  });

  final AppL10n l10n;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: c.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(Icons.lock_outline_rounded, size: 34, color: c.primary),
                ),
                const SizedBox(height: 18),
                Text(
                  l10n.appTitle,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.lockedSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onUnlock,
                  icon: const Icon(Icons.face_retouching_natural_rounded, size: 18),
                  label: Text(
                    l10n.unlockNow,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
