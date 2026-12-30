import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/play_record.dart';
import '../services/catalog_service.dart';
import '../services/native_bridge.dart';
import '../services/record_store.dart';
import '../theme/app_theme.dart';
import '../widgets/number_bet_picker.dart';

class _OpponentRowState {
  _OpponentRowState({
    String name = '',
    int amount = 0,
  })  : nameCtrl = TextEditingController(text: name),
        amountCtrl = TextEditingController(
          text: amount == 0 ? '' : amount.abs().toString(),
        ),
        isPositive = amount >= 0;

  final TextEditingController nameCtrl;
  final TextEditingController amountCtrl;
  bool isPositive;

  int get signedAmount {
    final absVal = int.tryParse(amountCtrl.text.replaceAll(',', '').trim()) ?? 0;
    return isPositive ? absVal : -absVal;
  }

  void dispose() {
    nameCtrl.dispose();
    amountCtrl.dispose();
  }
}

class EntrySheet extends StatefulWidget {
  const EntrySheet({
    super.key,
    this.existing,
    this.initialCategory,
    this.initialDate,
  });

  final PlayRecord? existing;
  final GameCategory? initialCategory;
  final DateTime? initialDate;

  @override
  State<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<EntrySheet> {
  late DateTime _date;
  late GameCategory _category;
  late String _currency;
  late PokerFormat _pokerFormat;

  final _investCtrl = TextEditingController();
  final _returnCtrl = TextEditingController();
  final _mahjongNetCtrl = TextEditingController();
  bool _mahjongIsPositive = true;
  final _venueCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  final _memoCtrl = TextEditingController();

  // Pachinko / Slot
  final _machineCtrl = TextEditingController();
  final _machineNumberCtrl = TextEditingController();
  String _rate = '20スロ';

  // Public Racing
  String _raceNumber = '';
  final _raceNameCtrl = TextEditingController();
  String _betType = '';
  final List<int> _selectedNumbers = [];
  final _participantCtrl = TextEditingController();
  final List<String> _participants = [];

  // Mahjong
  final _tableFeeCtrl = TextEditingController();
  final List<int> _ranks = [];
  final List<_OpponentRowState> _opponentRows = [];

  // Poker
  final _blindsCtrl = TextEditingController();
  final _rebuyCtrl = TextEditingController();
  final List<String> _tableTags = [];

  // Photos & Nearby GPS
  final List<String> _photoPaths = [];
  List<NearbyVenueOption> _nearbyVenues = const [];
  bool _searchingGps = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<RecordStore>();
    final ex = widget.existing;
    _date = ex?.date ?? widget.initialDate ?? DateTime.now();
    _category = ex?.category ??
        widget.initialCategory ??
        store.visibleCategories(isEnglish: store.localeCode == 'en').first;
    _currency = ex?.currency ?? store.defaultCurrency;
    _pokerFormat = ex?.pokerFormat ?? PokerFormat.cash;

    if (ex != null) {
      if (ex.invest > 0) _investCtrl.text = ex.invest.toString();
      if (ex.returnAmount > 0) _returnCtrl.text = ex.returnAmount.toString();
      if (ex.category.isMahjong) {
        _mahjongIsPositive = ex.netProfit >= 0;
        if (ex.netProfit != 0) {
          _mahjongNetCtrl.text = ex.netProfit.abs().toString();
        }
      }
      _venueCtrl.text = ex.venue;
      if (ex.durationMinutes > 0) {
        _durationCtrl.text = (ex.durationMinutes / 60.0).toStringAsFixed(1);
      }
      _memoCtrl.text = ex.memo;
      _photoPaths.addAll(ex.photoPaths);
      _machineCtrl.text = ex.machineName;
      _machineNumberCtrl.text = ex.machineNumber;
      if (ex.rate.isNotEmpty) _rate = ex.rate;
      _raceNumber = ex.raceNumber;
      _raceNameCtrl.text = ex.raceName;
      _betType = ex.betType;
      _selectedNumbers.addAll(ex.selectedNumbers);
      _participants.addAll(ex.participants);
      if (ex.tableFee > 0) _tableFeeCtrl.text = ex.tableFee.toString();
      _ranks.addAll(ex.ranks);
      for (final op in ex.opponents) {
        _opponentRows.add(_OpponentRowState(name: op.name, amount: op.netAmount));
      }
      _blindsCtrl.text = ex.blinds;
      if (ex.rebuyCount > 0) _rebuyCtrl.text = ex.rebuyCount.toString();
      _tableTags.addAll(ex.tableTags);
    } else if (_category == GameCategory.pachinko) {
      _rate = '4パチ';
    }
    _refreshOfflineVenues();
  }

  @override
  void dispose() {
    _investCtrl.dispose();
    _returnCtrl.dispose();
    _mahjongNetCtrl.dispose();
    _venueCtrl.dispose();
    _durationCtrl.dispose();
    _memoCtrl.dispose();
    _machineCtrl.dispose();
    _machineNumberCtrl.dispose();
    _raceNameCtrl.dispose();
    _participantCtrl.dispose();
    _tableFeeCtrl.dispose();
    _blindsCtrl.dispose();
    _rebuyCtrl.dispose();
    for (final row in _opponentRows) {
      row.dispose();
    }
    super.dispose();
  }

  int _parseInt(TextEditingController ctrl) =>
      int.tryParse(ctrl.text.replaceAll(',', '').trim()) ?? 0;

  int get _invest => _parseInt(_investCtrl);
  int get _returnAmt => _parseInt(_returnCtrl);
  int get _tableFee => _parseInt(_tableFeeCtrl);
  int get _net {
    if (_category.isMahjong) {
      if (_mahjongNetCtrl.text.trim().isNotEmpty) {
        final absVal = _parseInt(_mahjongNetCtrl);
        return _mahjongIsPositive ? absVal : -absVal;
      }
      if (_opponentRows.isNotEmpty || _tableFee > 0) {
        return _mahjongOpponentsNet;
      }
      return 0;
    }
    return _returnAmt - _invest;
  }
  int get _durationMinutes {
    final hours = double.tryParse(_durationCtrl.text.trim()) ?? 0;
    return hours > 0 ? (hours * 60).round() : 0;
  }

  int get _mahjongOpponentsNet =>
      _opponentRows.fold<int>(0, (sum, r) => sum + r.signedAmount) - _tableFee;

  void _refreshOfflineVenues({double? lat, double? lng}) {
    final catalog = context.read<CatalogService>();
    final presets = catalog.publicVenuesFor(
      category: _category,
      latitude: lat,
      longitude: lng,
      limit: 5,
    );
    _nearbyVenues = presets;
  }

  Future<void> _searchNearbyGps(AppL10n l10n) async {
    if (_searchingGps) return;
    setState(() => _searchingGps = true);
    try {
      final loc = await NativeBridge.getCurrentLocation();
      if (!mounted) return;
      if (loc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isEn
                  ? 'Location unavailable. You can type or pick from history.'
                  : '現在地を取得できませんでした。手入力または履歴から選択できます。',
            ),
          ),
        );
        return;
      }
      final catalog = context.read<CatalogService>();
      final presets = catalog.publicVenuesFor(
        category: _category,
        latitude: loc.latitude,
        longitude: loc.longitude,
        limit: 4,
      );
      final mapKitHits = await NativeBridge.searchNearbyVenues(
        keyword: _category.nearbySearchKeyword(isEnglish: l10n.isEn),
        latitude: loc.latitude,
        longitude: loc.longitude,
      );
      if (!mounted) return;
      final seen = <String>{};
      final combined = <NearbyVenueOption>[];
      for (final item in [...mapKitHits, ...presets]) {
        if (!item.isOnline && _category.isExcludedVenueName(item.name)) {
          continue;
        }
        if (seen.add(item.name)) combined.add(item);
      }
      setState(() => _nearbyVenues = combined.take(8).toList());
    } finally {
      if (mounted) setState(() => _searchingGps = false);
    }
  }

  Future<void> _pickPhoto(AppL10n l10n) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final dir = await getApplicationDocumentsDirectory();
      final photosDir = Directory(p.join(dir.path, 'shobu_photos'));
      if (!photosDir.existsSync()) photosDir.createSync(recursive: true);
      final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
      final dest = p.join(
        photosDir.path,
        'photo_${DateTime.now().microsecondsSinceEpoch}$ext',
      );
      await File(picked.path).copy(dest);
      if (mounted) setState(() => _photoPaths.add(dest));
    } catch (_) {
      // Ignore picker errors on unsupported platforms.
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  void _syncMahjongNetToTotals() {
    final calc = _mahjongOpponentsNet;
    setState(() {
      _mahjongIsPositive = calc >= 0;
      _mahjongNetCtrl.text = calc.abs().toString();
    });
  }

  Future<void> _save() async {
    final store = context.read<RecordStore>();
    final opponents = <OpponentEntry>[
      for (final row in _opponentRows)
        if (row.nameCtrl.text.trim().isNotEmpty)
          OpponentEntry(
            name: row.nameCtrl.text.trim(),
            netAmount: row.signedAmount,
          ),
    ];

    var invest = _invest;
    var returnAmt = _returnAmt;
    if (_category.isMahjong) {
      final net = _net;
      if (net >= 0) {
        invest = _tableFee;
        returnAmt = net + _tableFee;
      } else {
        invest = net.abs();
        returnAmt = 0;
      }
    }

    final rec = PlayRecord(
      id: widget.existing?.id ??
          'rec-${DateTime.now().microsecondsSinceEpoch}',
      date: _date,
      category: _category,
      invest: invest,
      returnAmount: returnAmt,
      currency: _category.isPoker ? _currency : store.defaultCurrency,
      venue: _venueCtrl.text.trim(),
      durationMinutes: _durationMinutes,
      memo: _memoCtrl.text.trim(),
      photoPaths: List.of(_photoPaths),
      machineName: _category.isPachinkoSlot ? _machineCtrl.text.trim() : '',
      rate: _category.isPachinkoSlot ? _rate : '',
      machineNumber:
          _category.isPachinkoSlot ? _machineNumberCtrl.text.trim() : '',
      raceNumber: _category.isPublicRacing ? _raceNumber : '',
      raceName: _category.isPublicRacing ? _raceNameCtrl.text.trim() : '',
      betType: _category.isPublicRacing ? _betType : '',
      selectedNumbers:
          _category.isPublicRacing ? List.of(_selectedNumbers) : const [],
      participants:
          _category.isPublicRacing ? List.of(_participants) : const [],
      ranks: _category.isMahjong ? List.of(_ranks) : const [],
      tableFee: _category.isMahjong ? _tableFee : 0,
      opponents: _category.isMahjong ? opponents : const [],
      pokerFormat: _pokerFormat,
      blinds: _category.isPoker ? _blindsCtrl.text.trim() : '',
      rebuyCount: _category.isPoker ? _parseInt(_rebuyCtrl) : 0,
      tableTags: _category.isPoker ? List.of(_tableTags) : const [],
    );

    await store.addOrUpdateRecord(rec);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final ex = widget.existing;
    if (ex == null) return;
    await context.read<RecordStore>().deleteRecord(ex.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RecordStore>();
    final catalog = context.watch<CatalogService>();
    final l10n = AppL10n.of(context, overrideCode: store.localeCode);
    final c = ShobuColors.of(context);

    final cats = <GameCategory>[
      ...store.visibleCategories(isEnglish: l10n.isEn),
      if (!store.visibleCategories(isEnglish: l10n.isEn).contains(_category))
        _category,
    ];
    final historyVenues = store.recentVenues(category: _category, limit: 4);
    final activeCurrency = _category.isPoker ? _currency : store.defaultCurrency;

    final roi = _category.isMahjong
        ? null
        : (_invest > 0 ? (_returnAmt / _invest) * 100.0 : null);
    final hourly =
        _durationMinutes > 0 ? _net / (_durationMinutes / 60.0) : null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final keyboardOpen = bottomInset > 0;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.92,
          minChildSize: 0.6,
          maxChildSize: 0.96,
          builder: (_, scrollController) => Container(
            decoration: BoxDecoration(
              color: c.background,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
            // Drag handle + single-line header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Column(
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.close, color: c.textSecondary),
                      ),
                      Expanded(
                        child: Text(
                          widget.existing == null
                              ? l10n.addEntryTitle
                              : l10n.editEntryTitle,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: c.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.formatDatePill(_date),
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.arrow_drop_down,
                                size: 18,
                                color: c.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                controller: scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  // Category chips
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: cats.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = cats[i];
                        final selected = cat == _category;
                        return InkWell(
                          onTap: () {
                            if (cat == _category) return;
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              _category = cat;
                              _venueCtrl.clear();
                              if (cat == GameCategory.pachinko) {
                                _rate = '4パチ';
                              } else if (cat == GameCategory.slot) {
                                _rate = '20スロ';
                              }
                              _selectedNumbers.clear();
                              _betType = '';
                              _refreshOfflineVenues();
                            });
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? c.primary : c.card,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selected ? c.primary : c.border,
                              ),
                            ),
                            child: Text(
                              cat.label(isEnglish: l10n.isEn),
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
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Invest / Return live calculation card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          if (_category.isPoker) ...[
                            Row(
                              children: [
                                Text(
                                  l10n.currencyLabel,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.textSecondary,
                                  ),
                                ),
                                const Spacer(),
                                _CurrencyToggle(
                                  currency: _currency,
                                  onChanged: (v) =>
                                      setState(() => _currency = v),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (_category.isMahjong) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: _SegmentButton(
                                    label: l10n.isEn ? '+ Win' : '+ プラス',
                                    selected: _mahjongIsPositive,
                                    onTap: () => setState(
                                      () => _mahjongIsPositive = true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _SegmentButton(
                                    label: l10n.isEn ? '- Loss' : '- マイナス',
                                    selected: !_mahjongIsPositive,
                                    onTap: () => setState(
                                      () => _mahjongIsPositive = false,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _mahjongNetCtrl,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                              decoration: InputDecoration(
                                labelText: l10n.mahjongNetLabel,
                                hintText: '0',
                                prefixText:
                                    '${_mahjongIsPositive ? '+' : '-'}${l10n.currencySymbol(activeCurrency)} ',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                l10n.mahjongNetHelper,
                                maxLines: 2,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: c.textSecondary,
                                ),
                              ),
                            ),
                          ] else
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _investCtrl,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    onChanged: (_) => setState(() {}),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                    decoration: InputDecoration(
                                      labelText: _category.isPoker
                                          ? l10n.buyInLabel
                                          : (_category.isPublicRacing
                                              ? (l10n.isEn
                                                  ? 'Stake'
                                                  : '購入額（投資）')
                                              : l10n.investLabel),
                                      prefixText:
                                          '${l10n.currencySymbol(activeCurrency)} ',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _returnCtrl,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    onChanged: (_) => setState(() {}),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                    decoration: InputDecoration(
                                      labelText: _category.isPoker
                                          ? l10n.cashOutLabel
                                          : (_category.isPublicRacing
                                              ? (l10n.isEn
                                                  ? 'Payout'
                                                  : '払戻額（回収）')
                                              : l10n.returnLabel),
                                      prefixText:
                                          '${l10n.currencySymbol(activeCurrency)} ',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _net >= 0 ? c.winSoft : c.lossSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  l10n.isEn ? 'Net' : '収支',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSecondary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _buildResultText(
                                    l10n,
                                    activeCurrency,
                                    roi,
                                    hourly,
                                  ),
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: _net >= 0 ? c.win : c.loss,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Venue + GPS Nearby Suggestions
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.venueLabel,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => _searchNearbyGps(l10n),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.my_location_rounded,
                                        size: 14,
                                        color: c.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _searchingGps
                                            ? l10n.searchingNearby
                                            : l10n.searchNearby,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: c.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _venueCtrl,
                            decoration: InputDecoration(
                              hintText: l10n.venueHint,
                              prefixIcon: const Icon(
                                Icons.location_on_outlined,
                                size: 19,
                              ),
                            ),
                          ),
                          if (_nearbyVenues.isNotEmpty ||
                              historyVenues.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 32,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  for (final v in _nearbyVenues) ...[
                                    _VenueCandidateChip(
                                      label: v.distanceKm != null
                                          ? '${v.distanceKm!.toStringAsFixed(1)}km ${v.name}'
                                          : v.name,
                                      icon: v.isOnline
                                          ? Icons.smartphone_outlined
                                          : Icons.place_outlined,
                                      onTap: () => setState(
                                        () => _venueCtrl.text = v.name,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  for (final h in historyVenues)
                                    if (!_nearbyVenues
                                        .any((v) => v.name == h)) ...[
                                      _VenueCandidateChip(
                                        label: h,
                                        icon: Icons.history_rounded,
                                        onTap: () => setState(
                                          () => _venueCtrl.text = h,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Category-specific details card
                  if (_category.isPachinkoSlot)
                    _buildPachinkoSlotCard(c, l10n, store, catalog),
                  if (_category.isMahjong)
                    _buildMahjongCard(c, l10n, store),
                  if (_category.isPoker)
                    _buildPokerCard(c, l10n),
                  if (_category.isPublicRacing)
                    _buildPublicRacingCard(c, l10n, store, catalog),

                  const SizedBox(height: 12),

                  // Memo & Photo card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            key: const ValueKey('duration-hours-field'),
                            controller: _durationCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: l10n.durationHours,
                              hintText: l10n.isEn ? 'e.g. 2.5' : '例: 2.5',
                              prefixIcon: const Icon(
                                Icons.schedule_outlined,
                                size: 19,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.memoLabel,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _memoCtrl,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: l10n.memoHint,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => _pickPhoto(l10n),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 40),
                              side: BorderSide(color: c.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: Icon(
                              Icons.add_a_photo_outlined,
                              size: 18,
                              color: c.primary,
                            ),
                            label: Text(
                              l10n.addPhoto,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          if (_photoPaths.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 64,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _photoPaths.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (_, idx) {
                                  final path = _photoPaths[idx];
                                  return Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.file(
                                          File(path),
                                          width: 64,
                                          height: 64,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Container(
                                            width: 64,
                                            height: 64,
                                            color: c.chipBg,
                                            child: const Icon(
                                              Icons.image_outlined,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 2,
                                        right: 2,
                                        child: InkWell(
                                          onTap: () => setState(
                                            () => _photoPaths.removeAt(idx),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(2),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.close,
                                              size: 12,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  if (widget.existing != null) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _delete,
                      icon: Icon(Icons.delete_outline, color: c.loss, size: 18),
                      label: Text(
                        l10n.deleteEntry,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(color: c.loss, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Keyboard accessory bar when keypad is visible, otherwise sticky Save CTA
            if (keyboardOpen)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: c.card,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      key: const ValueKey('keyboard-done-btn'),
                      onPressed: () =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: Text(
                        l10n.doneLabel,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: c.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _save,
                      child: Text(
                        l10n.saveEntry,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
        ),
      ),
    );
  }

  String _buildResultText(
    AppL10n l10n,
    String currency,
    double? roi,
    double? hourly,
  ) {
    final base = l10n.formatSigned(_net, currency: currency);
    if (roi != null && hourly != null) {
      return '$base (${roi.toStringAsFixed(0)}% · ${l10n.formatSigned(hourly.round(), currency: currency)}/h)';
    }
    if (hourly != null) {
      return '$base (${l10n.formatSigned(hourly.round(), currency: currency)}/h)';
    }
    if (roi != null) {
      return '$base (${roi.toStringAsFixed(0)}%)';
    }
    return base;
  }

  Widget _buildPachinkoSlotCard(
    ShobuColors c,
    AppL10n l10n,
    RecordStore store,
    CatalogService catalog,
  ) {
    final suggestions = catalog.suggestMachines(
      category: _category,
      query: _machineCtrl.text,
      historyMachines: store.recentMachines(category: _category),
      limit: 4,
    );
    final rates = _category == GameCategory.pachinko
        ? const ['4パチ', '1パチ', '2パチ', '0.5パチ']
        : const ['20スロ', '10スロ', '5スロ', '2スロ'];
    if (!rates.contains(_rate)) _rate = rates.first;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.isEn
                        ? '${_category.label(isEnglish: true)} Details'
                        : '${_category.label(isEnglish: false)}の詳細・任意',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                Text(
                  l10n.catalogUpdatedBadge,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.win,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _machineCtrl,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l10n.isEn ? 'Machine name' : '機種名を検索',
                prefixIcon: const Icon(Icons.search, size: 19),
              ),
            ),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: c.chipBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < suggestions.length; i++) ...[
                      if (i > 0) Divider(color: c.border, height: 1),
                      InkWell(
                        onTap: () => setState(() {
                          _machineCtrl.text = suggestions[i];
                        }),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  suggestions[i],
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.north_west_rounded,
                                size: 15,
                                color: c.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('rate-${_category.key}-$_rate'),
                    initialValue: _rate,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.isEn ? 'Rate' : 'レート',
                    ),
                    items: [
                      for (final r in rates)
                        DropdownMenuItem(value: r, child: Text(r)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _rate = v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _machineNumberCtrl,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.isEn ? 'Seat #' : '台番号',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMahjongCard(
    ShobuColors c,
    AppL10n l10n,
    RecordStore store,
  ) {
    final recentOpponents = store.recentMahjongOpponents(limit: 6);
    final calcNet = _mahjongOpponentsNet;
    final balanced = _opponentRows.isEmpty || calcNet == _net;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.mahjongOpponentsTitle,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(
                    () => _opponentRows.add(_OpponentRowState()),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 30),
                  ),
                  child: Text(
                    l10n.addOpponent,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < _opponentRows.length; i++) ...[
              _buildOpponentRow(i, c, l10n, store),
              const SizedBox(height: 8),
            ],
            // Table fee row
            TextField(
              controller: _tableFeeCtrl,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.tableFeeLabel,
                prefixText: '${l10n.currencySymbol(store.defaultCurrency)} ',
              ),
            ),
            if (_opponentRows.isNotEmpty) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: balanced ? null : _syncMahjongNetToTotals,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: balanced ? c.winSoft : c.lossSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        balanced
                            ? Icons.check_circle_outline
                            : Icons.sync_rounded,
                        size: 16,
                        color: balanced ? c.win : c.loss,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          balanced
                              ? (l10n.isEn
                                  ? 'Breakdown ${l10n.formatSigned(calcNet, currency: store.defaultCurrency)} matches total'
                                  : '内訳合計 ${l10n.formatSigned(calcNet, currency: store.defaultCurrency)}（総収支と一致）')
                              : (l10n.isEn
                                  ? 'Breakdown ${l10n.formatSigned(calcNet, currency: store.defaultCurrency)} — Tap to apply'
                                  : '内訳合計 ${l10n.formatSigned(calcNet, currency: store.defaultCurrency)}（タップで総収支へ反映）'),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: balanced ? c.win : c.loss,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (recentOpponents.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.frequentOpponents,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                  ),
                  for (final name in recentOpponents)
                    ActionChip(
                      label: Text(
                        '+ $name',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        final exists = _opponentRows
                            .any((r) => r.nameCtrl.text.trim() == name);
                        if (!exists) {
                          setState(
                            () => _opponentRows.add(_OpponentRowState(name: name)),
                          );
                        }
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.mahjongRanksLabel,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                if (_ranks.isNotEmpty) ...[
                  Text(
                    l10n.isEn
                        ? '${_ranks.length} games · avg ${(_ranks.reduce((a, b) => a + b) / _ranks.length).toStringAsFixed(2)}'
                        : '全${_ranks.length}半荘・平均${(_ranks.reduce((a, b) => a + b) / _ranks.length).toStringAsFixed(2)}着',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    key: const ValueKey('ranks-clear-btn'),
                    onPressed: () => setState(_ranks.clear),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 26),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l10n.isEn ? 'Clear' : 'クリア',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: c.loss,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var r = 1; r <= 4; r++) ...[
                  if (r > 1) const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _ranks.length >= 20
                          ? null
                          : () => setState(() => _ranks.add(r)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 34),
                        side: BorderSide(color: c.border),
                      ),
                      child: Text(
                        l10n.isEn ? '#$r' : '$r位',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (_ranks.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _ranks.length; i++)
                    InputChip(
                      label: Text(
                        l10n.isEn
                            ? 'G${i + 1}: #${_ranks[i]}'
                            : '${i + 1}半荘: ${_ranks[i]}位',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      visualDensity: VisualDensity.compact,
                      onDeleted: () => setState(() => _ranks.removeAt(i)),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOpponentRow(
    int idx,
    ShobuColors c,
    AppL10n l10n,
    RecordStore store,
  ) {
    final row = _opponentRows[idx];
    final name = row.nameCtrl.text.trim();
    final histNet =
        name.isNotEmpty ? store.cumulativeNetAgainstOpponent(name) : null;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.chipBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: row.nameCtrl,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.isEn ? 'Name' : '相手の名前',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => setState(() => row.isPositive = !row.isPositive),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 34,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: row.isPositive ? c.winSoft : c.lossSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: row.isPositive ? c.win : c.loss,
                    ),
                  ),
                  child: Text(
                    row.isPositive ? '+' : '-',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: row.isPositive ? c.win : c.loss,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: row.amountCtrl,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: '0',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    row.dispose();
                    _opponentRows.removeAt(idx);
                  });
                },
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close, size: 17, color: c.textSecondary),
              ),
            ],
          ),
          if (histNet != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.isEn
                  ? 'All-time vs $name: ${l10n.formatSigned(histNet, currency: store.defaultCurrency)}'
                  : '通算あなた ${l10n.formatSigned(histNet, currency: store.defaultCurrency)}',
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: histNet >= 0 ? c.win : c.loss,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPokerCard(ShobuColors c, AppL10n l10n) {
    final tagOptions = l10n.isEn
        ? const ['Tight Table', 'Loose Table', 'Deep Stack', 'Home Game']
        : const ['タイト卓', 'ルース卓', 'ディープ', 'ホームゲーム'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.isEn ? 'Poker Details (Optional)' : 'ポーカーの詳細・任意',
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _SegmentButton(
                    label: l10n.pokerCash,
                    selected: _pokerFormat == PokerFormat.cash,
                    onTap: () =>
                        setState(() => _pokerFormat = PokerFormat.cash),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegmentButton(
                    label: l10n.pokerTournament,
                    selected: _pokerFormat == PokerFormat.tournament,
                    onTap: () =>
                        setState(() => _pokerFormat = PokerFormat.tournament),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _blindsCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.blindsLabel,
                      hintText: '100/200',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _rebuyCtrl,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.rebuysLabel,
                      hintText: '0',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in tagOptions)
                  FilterChip(
                    label: Text(
                      tag,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _tableTags.contains(tag),
                    visualDensity: VisualDensity.compact,
                    onSelected: (on) {
                      setState(() {
                        if (on) {
                          _tableTags.add(tag);
                        } else {
                          _tableTags.remove(tag);
                        }
                      });
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPublicRacingCard(
    ShobuColors c,
    AppL10n l10n,
    RecordStore store,
    CatalogService catalog,
  ) {
    final betTypes = _category.betTypes(isEnglish: l10n.isEn);
    final suggestions = catalog.suggestParticipants(
      category: _category,
      query: _participantCtrl.text,
      historyParticipants: store.recentParticipants(category: _category),
      limit: 4,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.isEn
                        ? '${_category.label(isEnglish: true)} Details'
                        : '${_category.label(isEnglish: false)}の詳細・任意',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                Text(
                  l10n.catalogUpdatedBadge,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.win,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            NumberBetPicker(
              category: _category,
              selectedRaceNumber: _raceNumber,
              selectedNumbers: _selectedNumbers,
              onRaceChanged: (r) => setState(() => _raceNumber = r),
              onToggleNumber: (n) {
                setState(() {
                  if (_selectedNumbers.contains(n)) {
                    _selectedNumbers.remove(n);
                  } else {
                    _selectedNumbers.add(n);
                  }
                });
              },
              onClearNumbers: () => setState(_selectedNumbers.clear),
              raceLabel: l10n.raceNumberLabel,
              pickerLabel: l10n.numberPickerLabel,
              isEn: l10n.isEn,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _raceNameCtrl,
              decoration: InputDecoration(
                labelText: l10n.raceNameLabel,
                hintText: l10n.isEn ? 'e.g. G1 Championship' : '例: 有馬記念 / 優勝戦',
              ),
            ),
            if (betTypes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l10n.betTypeLabel,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final bt in betTypes)
                    ChoiceChip(
                      label: Text(
                        bt,
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      selected: _betType == bt,
                      visualDensity: VisualDensity.compact,
                      onSelected: (on) => setState(() => _betType = on ? bt : ''),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Text(
              l10n.participantsLabel,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _participantCtrl,
              onChanged: (_) => setState(() {}),
              onSubmitted: (val) {
                final clean = val.trim();
                if (clean.isNotEmpty && !_participants.contains(clean)) {
                  setState(() {
                    _participants.add(clean);
                    _participantCtrl.clear();
                  });
                }
              },
              decoration: InputDecoration(
                hintText: l10n.isEn
                    ? 'Search or type name & press enter'
                    : '名前を検索または入力して追加',
                prefixIcon: const Icon(Icons.search, size: 19),
              ),
            ),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: c.chipBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < suggestions.length; i++) ...[
                      if (i > 0) Divider(color: c.border, height: 1),
                      InkWell(
                        onTap: () {
                          final val = suggestions[i];
                          if (!_participants.contains(val)) {
                            setState(() {
                              _participants.add(val);
                              _participantCtrl.clear();
                            });
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  suggestions[i],
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(Icons.add, size: 16, color: c.primary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (_participants.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in _participants)
                    InputChip(
                      label: Text(
                        p,
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      visualDensity: VisualDensity.compact,
                      onDeleted: () => setState(() => _participants.remove(p)),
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

class _VenueCandidateChip extends StatelessWidget {
  const _VenueCandidateChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.chipBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: c.loss),
            const SizedBox(width: 4),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(fontSize: 11.5, color: c.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyToggle extends StatelessWidget {
  const _CurrencyToggle({required this.currency, required this.onChanged});

  final String currency;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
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
          for (final item in const [('JPY', 'JPY ¥'), ('USD', 'USD \$')])
            InkWell(
              onTap: () => onChanged(item.$1),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: currency == item.$1 ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.$2,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: currency == item.$1 ? Colors.white : c.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? c.primary : c.chipBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : c.textPrimary,
          ),
        ),
      ),
    );
  }
}
