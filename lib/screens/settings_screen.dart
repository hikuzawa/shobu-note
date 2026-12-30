import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_l10n.dart';
import '../models/play_record.dart';
import '../services/catalog_service.dart';
import '../services/csv_service.dart';
import '../services/native_bridge.dart';
import '../services/pro_controller.dart';
import '../services/record_store.dart';
import '../services/review_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editBudget(
    BuildContext context,
    RecordStore store,
    AppL10n l10n,
  ) async {
    final ctrl = TextEditingController(text: '${store.monthlyBudget}');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.budgetSettingLabel),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofocus: true,
          onSubmitted: (raw) {
            final val = int.tryParse(raw.replaceAll(',', '').trim()) ?? 0;
            Navigator.pop(ctx, val);
          },
          decoration: InputDecoration(
            prefixText: '${l10n.currencySymbol(store.defaultCurrency)} ',
            helperText: l10n.isEn ? 'Set 0 to hide guardrail' : '0 で非表示',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.replaceAll(',', '').trim()) ?? 0;
              Navigator.pop(ctx, val);
            },
            child: Text(l10n.isEn ? 'Save' : '保存'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null) {
      await store.setMonthlyBudget(result);
    }
  }

  Future<void> _editCategories(
    BuildContext context,
    RecordStore store,
    AppL10n l10n,
  ) async {
    final selected = store.visibleCategories(isEnglish: l10n.isEn).toSet();
    final updated = await showDialog<List<GameCategory>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(l10n.visibleCategoriesLabel),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final cat in GameCategory.values)
                  CheckboxListTile(
                    dense: true,
                    value: selected.contains(cat),
                    title: Text(
                      cat.label(isEnglish: l10n.isEn),
                      maxLines: 1,
                      softWrap: false,
                    ),
                    onChanged: (on) {
                      setModalState(() {
                        if (on == true) {
                          selected.add(cat);
                        } else if (selected.length > 1) {
                          selected.remove(cat);
                        }
                      });
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                ctx,
                [
                  for (final cat in GameCategory.values)
                    if (selected.contains(cat)) cat,
                ],
              ),
              child: Text(l10n.isEn ? 'Save' : '保存'),
            ),
          ],
        ),
      ),
    );
    if (updated != null && updated.isNotEmpty) {
      await store.setVisibleCategories(updated);
    }
  }

  Future<void> _exportCsv(
    BuildContext context,
    RecordStore store,
    ProController pro,
    AppL10n l10n,
  ) async {
    if (!pro.isPro) {
      await _showProSheet(context, pro, l10n);
      return;
    }
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 100, 100);
      final dir = await getTemporaryDirectory();
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
      final file = File('${dir.path}/shobu_note_$stamp.csv');
      await file.writeAsString(CsvService.exportRecords(store.records));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: l10n.isEn ? 'PlayLedger CSV Backup' : '勝負ノート CSVバックアップ',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isEn ? 'Failed to export CSV.' : 'CSV の書き出しに失敗しました。',
            ),
          ),
        );
      }
    }
  }

  Future<void> _importCsv(
    BuildContext context,
    RecordStore store,
    AppL10n l10n,
  ) async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (picked == null || picked.files.isEmpty) return;
      final path = picked.files.single.path;
      if (path == null) return;
      final raw = await File(path).readAsString();
      final parsed = CsvService.parseCsv(raw);
      final added = await store.importRecords(parsed);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isEn ? 'Imported $added records.' : '$added 件の記録を復元しました。',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isEn ? 'Could not parse CSV file.' : 'CSV ファイルの読み込みに失敗しました。',
            ),
          ),
        );
      }
    }
  }

  Future<void> _toggleFaceId(
    BuildContext context,
    RecordStore store,
    AppL10n l10n,
    bool value,
  ) async {
    if (value) {
      final ok = await NativeBridge.authenticate(reason: l10n.lockedSubtitle);
      if (!ok) return;
    }
    await store.setFaceIdEnabled(value);
  }

  Future<void> _showProSheet(
    BuildContext context,
    ProController pro,
    AppL10n l10n,
  ) async {
    final c = ShobuColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer<ProController>(
        builder: (ctx, ctrl, _) {
          final price = ctrl.priceLabelFor(isEnglish: l10n.isEn);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.proTitle,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.proBenefitLine1,
                    style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.proBenefitLine2,
                    style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                  ),
                  if (ctrl.statusCode != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _statusMessage(ctrl.statusCode!, l10n),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ctrl.isPro ? c.win : c.loss,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: ctrl.isBusy || ctrl.isPro ? null : ctrl.buyPro,
                      child: Text(
                        ctrl.isPro
                            ? l10n.proUnlockedTitle
                            : (l10n.isEn
                                ? 'Unlock Pro ($price)'
                                : 'Pro にアップグレード（$price・買い切り）'),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: ctrl.isBusy ? null : ctrl.restorePurchases,
                      child: Text(
                        l10n.restorePurchase,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _statusMessage(ProStatusCode code, AppL10n l10n) => switch (code) {
        ProStatusCode.purchasedThanks =>
          l10n.isEn ? 'Thank you! Pro unlocked.' : 'ご購入ありがとうございます！Pro が解放されました。',
        ProStatusCode.restoredThanks || ProStatusCode.restored =>
          l10n.isEn ? 'Purchase restored.' : '購入を復元しました。',
        ProStatusCode.noPurchaseFound =>
          l10n.isEn ? 'No previous purchase found.' : '復元できる購入履歴が見つかりませんでした。',
        ProStatusCode.purchaseCanceled =>
          l10n.isEn ? 'Purchase canceled.' : '購入をキャンセルしました。',
        _ => l10n.isEn
            ? 'Store is currently unavailable. Please try again.'
            : 'ストアに接続できませんでした。しばらくしてからお試しください。',
      };

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecordStore>();
    final pro = context.watch<ProController>();
    final catalog = context.watch<CatalogService>();
    final l10n = AppL10n.of(context, overrideCode: store.localeCode);
    final c = ShobuColors.of(context);

    final langDisplay = switch (store.localeCode) {
      'ja' => '日本語',
      'en' => 'English',
      _ => l10n.isEn ? 'Auto' : '自動（端末設定）',
    };

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
        children: [
          Text(
            l10n.settingsTitle,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 14),

          Card(
            child: Column(
              children: [
                // Appearance segmented control (strictly single-line)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.appearanceLabel,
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
                      _ThemeSegmented(
                        current: store.themePreference,
                        l10n: l10n,
                        onChanged: store.setThemePreference,
                      ),
                    ],
                  ),
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // Language
                ListTile(
                  dense: true,
                  title: Text(
                    l10n.languageLabel,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        langDisplay,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                      Icon(Icons.chevron_right, size: 18, color: c.textSecondary),
                    ],
                  ),
                  onTap: () async {
                    final next = switch (store.localeCode) {
                      'auto' => 'ja',
                      'ja' => 'en',
                      _ => 'auto',
                    };
                    await store.setLocaleCode(next);
                  },
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // Monthly budget
                ListTile(
                  dense: true,
                  title: Text(
                    l10n.budgetSettingLabel,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        store.monthlyBudget > 0
                            ? l10n.formatMoney(
                                store.monthlyBudget,
                                currency: store.defaultCurrency,
                              )
                            : (l10n.isEn ? 'Off' : 'オフ'),
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                      Icon(Icons.chevron_right, size: 18, color: c.textSecondary),
                    ],
                  ),
                  onTap: () => _editBudget(context, store, l10n),
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // Active categories
                ListTile(
                  dense: true,
                  title: Text(
                    l10n.visibleCategoriesLabel,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${store.visibleCategories(isEnglish: l10n.isEn).length}',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                      Icon(Icons.chevron_right, size: 18, color: c.textSecondary),
                    ],
                  ),
                  onTap: () => _editCategories(context, store, l10n),
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // Face ID Lock (free for all users)
                SwitchListTile(
                  dense: true,
                  value: store.faceIdEnabled,
                  activeTrackColor: c.primary,
                  title: Text(
                    l10n.faceIdLabel,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  onChanged: (v) => _toggleFaceId(context, store, l10n, v),
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // Catalog update
                ListTile(
                  dense: true,
                  title: Text(
                    l10n.catalogRefreshLabel,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: catalog.isRefreshing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'v${catalog.catalogVersion}',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                  onTap: () async {
                    final ok = await catalog.refreshFromRemote();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? (l10n.isEn
                                    ? 'Catalog updated (v${catalog.catalogVersion}).'
                                    : '最新リストへ更新しました（v${catalog.catalogVersion}）。')
                                : (l10n.isEn
                                    ? 'Using offline catalog (v${catalog.catalogVersion}).'
                                    : 'オフライン同梱リストを使用中です（v${catalog.catalogVersion}）。'),
                          ),
                        ),
                      );
                    }
                  },
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // CSV Export
                ListTile(
                  dense: true,
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          l10n.csvExportLabel,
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
                      if (!pro.isPro) ...[
                        const SizedBox(width: 6),
                        _ProBadge(c: c),
                      ],
                    ],
                  ),
                  trailing: Icon(
                    Icons.ios_share_rounded,
                    size: 18,
                    color: c.textSecondary,
                  ),
                  onTap: () => _exportCsv(context, store, pro, l10n),
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // CSV Import (free)
                ListTile(
                  dense: true,
                  title: Text(
                    l10n.csvImportLabel,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.file_open_outlined,
                    size: 18,
                    color: c.textSecondary,
                  ),
                  onTap: () => _importCsv(context, store, l10n),
                ),
                Divider(color: c.border, height: 1, indent: 14, endIndent: 14),

                // Rate / Review App
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.star_outline_rounded,
                    size: 20,
                    color: c.primary,
                  ),
                  title: Text(
                    l10n.rateAppLabel,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: c.textSecondary,
                  ),
                  onTap: ReviewService.openStoreReview,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Pro upgrade banner card (clean intentional 2-line bullets, zero mid-word wrap)
          InkWell(
            onTap: () => _showProSheet(context, pro, l10n),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pro.isPro ? l10n.proUnlockedTitle : l10n.proTitle,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.proBenefitLine1,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.proBenefitLine2,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          Center(
            child: Text(
              l10n.isEn
                  ? 'All records are stored locally on your device.'
                  : 'すべての収支記録はお使いの端末内にのみ保存されます。',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeSegmented extends StatelessWidget {
  const _ThemeSegmented({
    required this.current,
    required this.l10n,
    required this.onChanged,
  });

  final AppThemePreference current;
  final AppL10n l10n;
  final ValueChanged<AppThemePreference> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    final options = [
      (AppThemePreference.light, l10n.themeLight),
      (AppThemePreference.dark, l10n.themeDark),
      (AppThemePreference.system, l10n.themeAuto),
    ];
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.chipBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (pref, label) in options)
            InkWell(
              onTap: () => onChanged(pref),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: current == pref ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: current == pref ? Colors.white : c.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge({required this.c});

  final ShobuColors c;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Pro',
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: c.primary,
        ),
      ),
    );
  }
}
