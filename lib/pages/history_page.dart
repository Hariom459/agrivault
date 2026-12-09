import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/app_back_button.dart';
import 'package:agrivault/widgets/shimmer_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HistoryFilterOptions {
  final DateTime? fromDate;
  final DateTime? toDate;
  final TransactionMode? mode;
  final TradeDirection? tradeDirection;
  final String? grainType;
  final PaymentStatus? paymentStatus;

  const HistoryFilterOptions({
    this.fromDate,
    this.toDate,
    this.mode,
    this.tradeDirection,
    this.grainType,
    this.paymentStatus,
  });

  bool get hasAny =>
      fromDate != null ||
      toDate != null ||
      mode != null ||
      tradeDirection != null ||
      (grainType != null && grainType!.isNotEmpty) ||
      paymentStatus != null;

  HistoryFilterOptions copyWith({
    DateTime? fromDate,
    bool clearFromDate = false,
    DateTime? toDate,
    bool clearToDate = false,
    TransactionMode? mode,
    bool clearMode = false,
    TradeDirection? tradeDirection,
    bool clearTradeDirection = false,
    String? grainType,
    bool clearGrainType = false,
    PaymentStatus? paymentStatus,
    bool clearPaymentStatus = false,
  }) {
    return HistoryFilterOptions(
      fromDate: clearFromDate ? null : (fromDate ?? this.fromDate),
      toDate: clearToDate ? null : (toDate ?? this.toDate),
      mode: clearMode ? null : (mode ?? this.mode),
      tradeDirection: clearTradeDirection
          ? null
          : (tradeDirection ?? this.tradeDirection),
      grainType: clearGrainType ? null : (grainType ?? this.grainType),
      paymentStatus:
          clearPaymentStatus ? null : (paymentStatus ?? this.paymentStatus),
    );
  }
}

List<Transaction> applyHistoryFilters(
  List<Transaction> transactions,
  HistoryFilterOptions filters,
) {
  return transactions.where((t) {
    if (filters.fromDate != null && t.date.isBefore(filters.fromDate!)) {
      return false;
    }
    if (filters.toDate != null) {
      final inclusive = filters.toDate!.add(const Duration(days: 1));
      if (!t.date.isBefore(inclusive)) return false;
    }
    if (filters.mode != null && t.mode != filters.mode) {
      return false;
    }
    if (filters.tradeDirection != null) {
      if (t.mode != TransactionMode.grainTrade ||
          t.tradeDirection != filters.tradeDirection) {
        return false;
      }
    }
    if (filters.grainType != null &&
        filters.grainType!.isNotEmpty &&
        t.grainType != filters.grainType) {
      return false;
    }
    if (filters.paymentStatus != null &&
        t.paymentStatus != filters.paymentStatus) {
      return false;
    }
    return true;
  }).toList();
}

class HistoryPage extends StatefulWidget {
  final bool showBackButton;
  final ValueListenable<int>? refreshNotifier;

  const HistoryPage({
    super.key,
    this.showBackButton = true,
    this.refreshNotifier,
  });

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  static const List<String> _defaultGrains = [
    'Wheat (गेहूँ)',
    'Toor Dal (तुअर दाल)',
    'Sorghum (ज्वार)',
    'Chickpeas (चना)',
    'Pearl Millet (बाजरा)',
    'Maize (मक्का)',
    'Soybean (सोयाबीन)',
  ];

  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Transaction> _filteredTransactions = [];
  List<String> _availableGrains = _defaultGrains;
  bool _isLoading = true;
  Timer? _debounce;

  final TextEditingController _searchController = TextEditingController();
  HistoryFilterOptions _filters = const HistoryFilterOptions();

  @override
  void initState() {
    super.initState();
    _filterTransactions();
    widget.refreshNotifier?.addListener(_onExternalRefresh);
  }

  void _onExternalRefresh() {
    if (mounted) _filterTransactions();
  }

  @override
  void dispose() {
    widget.refreshNotifier?.removeListener(_onExternalRefresh);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _filterTransactions();
    });
  }

  Future<void> _filterTransactions() async {
    if (mounted) setState(() => _isLoading = true);
    final query = _searchController.text.toLowerCase();
    final raw = await _dbHelper.searchTransactions(query);

    final grainSet = <String>{..._defaultGrains};
    for (final t in raw) {
      if (t.grainType.trim().isNotEmpty) {
        grainSet.add(t.grainType.trim());
      }
    }

    final filtered = applyHistoryFilters(raw, _filters);
    if (mounted) {
      setState(() {
        _availableGrains = grainSet.toList();
        _filteredTransactions = filtered;
        _isLoading = false;
      });
    }
  }

  Future<void> _showFilterDialog() async {
    final selected = await showDialog<HistoryFilterOptions>(
      context: context,
      builder: (context) => FilterDialog(
        initialFilters: _filters,
        availableGrains: _availableGrains,
      ),
    );
    if (selected != null) {
      setState(() => _filters = selected);
      _filterTransactions();
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _filters = const HistoryFilterOptions();
    });
    _filterTransactions();
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    if (transaction.id != null) {
      await _dbHelper.deleteTransactionById(transaction.id!);
    } else {
      await _dbHelper.deleteTransaction(transaction.date);
    }
    _filterTransactions();
  }

  bool get _isFilterActive =>
      _searchController.text.isNotEmpty || _filters.hasAny;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            children: [
              // ── Custom header ──────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 16.0, bottom: 14.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (widget.showBackButton)
                      const AppBackButton()
                    else
                      const SizedBox(width: 40),
                    Text(
                      strings.historyTitle,
                      style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: theme.colorScheme.onSurface),
                    ),
                    const UserIcon(),
                  ],
                ),
              ),

              // ── Search + filter row ────────────────────────
              Row(
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: theme.brightness == Brightness.dark
                            ? []
                            : [kShadowSm],
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        style: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface,
                            fontSize: 14.5),
                        decoration: InputDecoration(
                          hintText: strings.searchRecordsHint,
                          hintStyle: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.38),
                            fontSize: 14,
                          ),
                          filled: true,
                          fillColor: theme.cardColor,
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 15),
                          prefixIcon: const Icon(Icons.search,
                              color: kPrimary, size: 22),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide(
                                color: kPrimary.withValues(alpha: 0.20)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                                color: kPrimary, width: 1.5),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide(
                                color: kPrimary.withValues(alpha: 0.20)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Filter button with active badge
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GestureDetector(
                        onTap: _showFilterDialog,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: _isFilterActive
                                ? kPrimary.withValues(alpha: 0.12)
                                : theme.cardColor,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: _isFilterActive
                                  ? kPrimary
                                  : kPrimary.withValues(alpha: 0.20),
                            ),
                            boxShadow: theme.brightness == Brightness.dark
                                ? []
                                : [kShadowSm],
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: kPrimary
                                .withValues(alpha: _isFilterActive ? 1.0 : 0.6),
                            size: 24,
                          ),
                        ),
                      ),
                      // Active badge dot
                      if (_isFilterActive)
                        Positioned(
                          top: -3,
                          right: -3,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: kDangerRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),

              // ── Active filter chips + Clear filter ─────────
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                child: _isFilterActive
                    ? Padding(
                        padding: const EdgeInsets.only(top: 10.0),
                        child: SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.end,
                            children: [
                              if (_filters.mode != null)
                                InputChip(
                                  label: Text(strings.modeLabel(_filters.mode!)),
                                  onDeleted: () {
                                    setState(() {
                                      _filters = _filters.copyWith(
                                        clearMode: true,
                                        clearTradeDirection:
                                            _filters.mode ==
                                                TransactionMode.grainTrade,
                                      );
                                    });
                                    _filterTransactions();
                                  },
                                ),
                              if (_filters.tradeDirection != null)
                                InputChip(
                                  label: Text(
                                      '${strings.grainTradeShort} · ${strings.tradeDirectionLabel(_filters.tradeDirection!)}'),
                                  onDeleted: () {
                                    setState(() {
                                      _filters = _filters.copyWith(
                                          clearTradeDirection: true);
                                    });
                                    _filterTransactions();
                                  },
                                ),
                              if (_filters.grainType != null)
                                InputChip(
                                  label: Text(_filters.grainType!),
                                  onDeleted: () {
                                    setState(() {
                                      _filters = _filters.copyWith(
                                          clearGrainType: true);
                                    });
                                    _filterTransactions();
                                  },
                                ),
                              if (_filters.paymentStatus != null)
                                InputChip(
                                  label: Text(strings.paymentStatusLabel(
                                      _filters.paymentStatus!)),
                                  onDeleted: () {
                                    setState(() {
                                      _filters = _filters.copyWith(
                                          clearPaymentStatus: true);
                                    });
                                    _filterTransactions();
                                  },
                                ),
                              if (_filters.fromDate != null ||
                                  _filters.toDate != null)
                                InputChip(
                                  label: Text(
                                    '${_filters.fromDate != null ? DateFormat('dd MMM').format(_filters.fromDate!) : '...'} - ${_filters.toDate != null ? DateFormat('dd MMM').format(_filters.toDate!) : '...'}',
                                  ),
                                  onDeleted: () {
                                    setState(() {
                                      _filters = _filters.copyWith(
                                        clearFromDate: true,
                                        clearToDate: true,
                                      );
                                    });
                                    _filterTransactions();
                                  },
                                ),
                              ActionChip(
                                avatar: const Icon(Icons.clear, size: 14),
                                label: Text(strings.clearFilters),
                                onPressed: _clearFilters,
                              ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              const SizedBox(height: 14),

              // ── List container ────────────────────────────
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: kPrimary.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                        child: Text(
                          strings.entries,
                          style: GoogleFonts.inter(
                              color: kPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(
                        child: _isLoading
                            ? Padding(
                                padding: const EdgeInsets.all(16),
                                child: const ShimmerList(
                                    count: 5, cardHeight: 80),
                              )
                            : _filteredTransactions.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.receipt_long_outlined,
                                            size: 44,
                                            color: kPrimary
                                                .withValues(alpha: 0.28)),
                                        const SizedBox(height: 10),
                                        Text(
                                          strings.noMatchingRecords,
                                          style: GoogleFonts.inter(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: theme
                                                  .colorScheme.onSurface
                                                  .withValues(alpha: 0.40)),
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 4),
                                    itemCount:
                                        _filteredTransactions.length,
                                    itemBuilder: (context, index) {
                                      final t =
                                          _filteredTransactions[index];
                                      return Padding(
                                          padding: const EdgeInsets.only(
                                              bottom: 10.0),
                                          child: HistoryCard(
                                            transaction: t,
                                            onDelete: () =>
                                                _deleteTransaction(t),
                                            onReturn: (updated) {
                                              if (updated) _filterTransactions();
                                            },
                                          ).animate().fade(duration: 300.ms, delay: (40 * index.clamp(0, 8)).ms).slideY(begin: 0.1, curve: Curves.easeOutQuad),
                                        );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// ── History card ──────────────────────────────────────────────────
class HistoryCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onDelete;
  final ValueChanged<bool>? onReturn;

  const HistoryCard({
    super.key,
    required this.transaction,
    required this.onDelete,
    this.onReturn,
  });

  void _confirmDelete(BuildContext context) {
    final strings = AppStrings.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.deleteTxTitle),
        content: Text(strings.deleteTxMessage),
        actions: [
          TextButton(
              child: Text(strings.cancel),
              onPressed: () => Navigator.of(ctx).pop()),
          TextButton(
            child: Text(strings.delete, style: TextStyle(color: kDangerRed)),
            onPressed: () {
              onDelete();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  Color get _modeColor {
    if (transaction.isPurchase) return const Color(0xFF1E88E5);
    return transaction.mode == TransactionMode.grainTrade
        ? kPrimary
        : kSuccessGreen;
  }

  /// Returns chip color for payment status.
  /// Returns null for legacy records (paymentStatus == null) — no chip shown.
  Color? get _paymentChipColor {
    switch (transaction.paymentStatus) {
      case PaymentStatus.paid:
        return kSuccessGreen;
      case PaymentStatus.pending:
        return const Color(0xFFF59E0B);
      case PaymentStatus.partiallyPaid:
        return const Color(0xFFE65100);
      case null:
        return null; // Legacy record — no chip
    }
  }

  String? _localizedPaymentLabel(AppStrings strings) {
    switch (transaction.paymentStatus) {
      case PaymentStatus.paid:
        return '✓ ${strings.paymentStatusLabel(PaymentStatus.paid)}';
      case PaymentStatus.pending:
        return '⏳ ${strings.paymentStatusLabel(PaymentStatus.pending)}';
      case PaymentStatus.partiallyPaid:
        return '◑ ${strings.paymentStatusLabel(PaymentStatus.partiallyPaid)}';
      case null:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);
    final paymentLabel = _localizedPaymentLabel(strings);

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.pushNamed(
            context, '/transaction_details',
            arguments: transaction);
        onReturn?.call(result == true);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardColor,
          border: Border(
            left: BorderSide(color: _modeColor, width: 3.5),
          ),
          borderRadius: BorderRadius.circular(11),
          boxShadow: isDark ? [] : [kShadowSm],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.customerName,
                    style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      // Mode chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: _modeColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          transaction.tradeDirection != null
                              ? '${strings.modeLabel(transaction.mode)} · ${strings.tradeDirectionLabel(transaction.tradeDirection!)}'
                              : strings.modeLabel(transaction.mode),
                          style: GoogleFonts.inter(
                              color: _modeColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          transaction.grainType,
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.55)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Payment status chip — only shown for new records (non-null)
                  if (_paymentChipColor != null && paymentLabel != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: _paymentChipColor!.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          paymentLabel,
                          style: GoogleFonts.inter(
                            color: _paymentChipColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  Text(
                    DateFormat('dd MMM yyyy, hh:mm a')
                        .format(transaction.date),
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.38)),
                  ),
                  if (transaction.matchedType != null && transaction.matchedValue != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '🔍 Matched ${transaction.matchedType}: ${transaction.matchedValue}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: kPrimary.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${transaction.isPurchase ? '-' : ''}₹${transaction.totalAmount.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: transaction.isPurchase
                          ? const Color(0xFF1E88E5)
                          : kPrimary),
                ),
                // Outstanding badge for partial/pending
                if (transaction.outstandingAmount != null &&
                    transaction.outstandingAmount! > 0)
                  Text(
                    '₹${transaction.outstandingAmount!.toStringAsFixed(0)} due',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: kDangerRed,
                    ),
                  ),
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      color: kDangerRed.withValues(alpha: 0.60), size: 18),
                  onPressed: () => _confirmDelete(context),
                  tooltip: 'Delete',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── User icon ─────────────────────────────────────────────────────
class UserIcon extends StatelessWidget {
  const UserIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        return GestureDetector(
          onTap: () =>
              Navigator.pushNamed(context, '/info', arguments: 'history'),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(width: 2, color: kPrimary),
              boxShadow: const [kShadowLg],
              image: DecorationImage(
                image: profileProvider.userImage,
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Filter dialog ─────────────────────────────────────────────────
class FilterDialog extends StatefulWidget {
  final HistoryFilterOptions initialFilters;
  final List<String> availableGrains;

  const FilterDialog({
    super.key,
    required this.initialFilters,
    required this.availableGrains,
  });

  @override
  State<FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<FilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;
  TransactionMode? _mode;
  TradeDirection? _tradeDirection;
  String? _grainType;
  PaymentStatus? _paymentStatus;

  late final TextEditingController _fromController;
  late final TextEditingController _toController;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFilters.fromDate;
    _toDate = widget.initialFilters.toDate;
    _mode = widget.initialFilters.mode;
    _tradeDirection = widget.initialFilters.tradeDirection;
    _grainType = widget.initialFilters.grainType;
    _paymentStatus = widget.initialFilters.paymentStatus;
    _fromController = TextEditingController(
      text: _fromDate != null
          ? DateFormat('dd/MM/yyyy').format(_fromDate!)
          : '',
    );
    _toController = TextEditingController(
      text: _toDate != null ? DateFormat('dd/MM/yyyy').format(_toDate!) : '',
    );
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isFromDate) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFromDate ? _fromDate : _toDate) ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        if (isFromDate) {
          _fromDate = picked;
          _fromController.text = DateFormat('dd/MM/yyyy').format(picked);
        } else {
          _toDate = picked;
          _toController.text = DateFormat('dd/MM/yyyy').format(picked);
        }
      });
    }
  }

  void _resetAll() {
    setState(() {
      _fromDate = null;
      _toDate = null;
      _mode = null;
      _tradeDirection = null;
      _grainType = null;
      _paymentStatus = null;
      _fromController.clear();
      _toController.clear();
    });
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Color accent = kPrimary,
  }) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent : theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? accent : kPrimary.withValues(alpha: 0.25),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : theme.colorScheme.onSurface.withValues(alpha: 0.72),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
          color: kPrimary, fontSize: 12.5, fontWeight: FontWeight.w700),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final showDirectionFilter =
        _mode == null || _mode == TransactionMode.grainTrade;
    final grainOptions = ['All Grains', ...widget.availableGrains];
    final currentGrainValue =
        (_grainType != null && widget.availableGrains.contains(_grainType))
            ? _grainType!
            : 'All Grains';

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kPrimary.withValues(alpha: 0.18)),
          boxShadow: const [kShadowMd],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    strings.filterTitle,
                    style: GoogleFonts.inter(
                      color: kPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: _resetAll,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          strings.reset,
                          style: GoogleFonts.inter(
                            color: kPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        icon: Icon(Icons.close,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5)),
                        onPressed: () => Navigator.of(context).pop(),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Work Type ─────────────────────────────────
              _sectionLabel(strings.filterWorkType),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(
                    label: strings.all,
                    selected: _mode == null,
                    onTap: () => setState(() => _mode = null),
                  ),
                  _chip(
                    label: strings.grainTradeTitle,
                    selected: _mode == TransactionMode.grainTrade,
                    onTap: () =>
                        setState(() => _mode = TransactionMode.grainTrade),
                  ),
                  _chip(
                    label: strings.cleaningWorkTitle,
                    selected: _mode == TransactionMode.cleaningPackaging,
                    accent: kSuccessGreen,
                    onTap: () => setState(() {
                      _mode = TransactionMode.cleaningPackaging;
                      _tradeDirection = null;
                    }),
                  ),
                ],
              ),

              // ── Grain Purchase / Sale ─────────────────────
              if (showDirectionFilter) ...[
                const SizedBox(height: 14),
                _sectionLabel(strings.filterTradeDirection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(
                      label: strings.all,
                      selected: _tradeDirection == null,
                      onTap: () => setState(() => _tradeDirection = null),
                    ),
                    _chip(
                      label: strings.grainSalesTile,
                      selected: _tradeDirection == TradeDirection.sale,
                      accent: kSuccessGreen,
                      onTap: () => setState(() {
                        _tradeDirection = TradeDirection.sale;
                        _mode = TransactionMode.grainTrade;
                      }),
                    ),
                    _chip(
                      label: strings.grainPurchasesTile,
                      selected: _tradeDirection == TradeDirection.purchase,
                      accent: const Color(0xFF1E88E5),
                      onTap: () => setState(() {
                        _tradeDirection = TradeDirection.purchase;
                        _mode = TransactionMode.grainTrade;
                      }),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 14),

              // ── Grain Type ────────────────────────────────
              _sectionLabel(strings.filterGrainType),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kPrimary.withValues(alpha: 0.25)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currentGrainValue,
                    isExpanded: true,
                    dropdownColor: theme.cardColor,
                    style: GoogleFonts.inter(
                      color: theme.colorScheme.onSurface,
                      fontSize: 13.5,
                    ),
                    items: grainOptions
                        .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text(
                                g == 'All Grains' ? strings.allGrains : g,
                              ),
                            ))
                        .toList(),
                    onChanged: (val) {
                      setState(() {
                        _grainType =
                            (val == null || val == 'All Grains') ? null : val;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // ── Payment Status ────────────────────────────
              _sectionLabel(strings.filterPaymentStatus),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(
                    label: strings.all,
                    selected: _paymentStatus == null,
                    onTap: () => setState(() => _paymentStatus = null),
                  ),
                  _chip(
                    label: strings.paymentStatusLabel(PaymentStatus.paid),
                    selected: _paymentStatus == PaymentStatus.paid,
                    accent: kSuccessGreen,
                    onTap: () =>
                        setState(() => _paymentStatus = PaymentStatus.paid),
                  ),
                  _chip(
                    label: strings.paymentStatusLabel(PaymentStatus.pending),
                    selected: _paymentStatus == PaymentStatus.pending,
                    accent: const Color(0xFFF59E0B),
                    onTap: () =>
                        setState(() => _paymentStatus = PaymentStatus.pending),
                  ),
                  _chip(
                    label:
                        strings.paymentStatusLabel(PaymentStatus.partiallyPaid),
                    selected: _paymentStatus == PaymentStatus.partiallyPaid,
                    accent: const Color(0xFFE65100),
                    onTap: () => setState(
                        () => _paymentStatus = PaymentStatus.partiallyPaid),
                  ),
                ],
              ),

              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildDateField(
                        strings.startDate, _fromController, () => _pickDate(true)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildDateField(
                        strings.endDate, _toController, () => _pickDate(false)),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Apply button with gradient
              GestureDetector(
                onTap: () => Navigator.of(context).pop(
                  HistoryFilterOptions(
                    fromDate: _fromDate,
                    toDate: _toDate,
                    mode: _mode,
                    tradeDirection: _tradeDirection,
                    grainType: _grainType,
                    paymentStatus: _paymentStatus,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kPrimary, kPrimaryDeep],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [kShadowLg],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: Center(
                      child: Text(
                        strings.applyFilters,
                        style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateField(
      String label, TextEditingController ctrl, VoidCallback onTap) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
              color: kPrimary, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          readOnly: true,
          onTap: onTap,
          style: GoogleFonts.inter(color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'Select date',
            hintStyle: GoogleFonts.inter(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.38)),
            filled: true,
            fillColor: theme.cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  BorderSide(color: kPrimary.withValues(alpha: 0.25)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  BorderSide(color: kPrimary.withValues(alpha: 0.25)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kPrimary, width: 1.5),
            ),
            suffixIcon: const Icon(Icons.calendar_today_rounded,
                color: kPrimary, size: 18),
          ),
        ),
      ],
    );
  }
}
