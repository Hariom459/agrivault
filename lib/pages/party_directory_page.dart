import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:agrivault/widgets/shimmer_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class PartyDirectoryPage extends StatefulWidget {
  final bool showBackButton;
  final ValueListenable<int>? refreshNotifier;

  const PartyDirectoryPage({
    super.key,
    this.showBackButton = true,
    this.refreshNotifier,
  });

  @override
  State<PartyDirectoryPage> createState() => _PartyDirectoryPageState();
}

class _PartyDirectoryPageState extends State<PartyDirectoryPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final TextEditingController _searchController = TextEditingController();
  List<Party> _parties = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadParties();
    _searchController.addListener(_loadParties);
    widget.refreshNotifier?.addListener(_onExternalRefresh);
  }

  void _onExternalRefresh() {
    if (mounted) _loadParties();
  }

  @override
  void dispose() {
    widget.refreshNotifier?.removeListener(_onExternalRefresh);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadParties() async {
    final data = await _dbHelper.getParties(query: _searchController.text);
    if (mounted) {
      setState(() {
        _parties = data;
        _isLoading = false;
      });
    }
  }

  // Computed stats
  double get _totalVolume =>
      _parties.fold(0.0, (sum, p) => sum + p.totalAmount);

  double get _avgPerParty =>
      _parties.isEmpty ? 0.0 : _totalVolume / _parties.length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: widget.showBackButton,
        title: Text(strings.peopleLedgerTitle),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          children: [
            // ── Stats banner ──────────────────────────────
            if (!_isLoading && _parties.isNotEmpty) ...[
              AgriCard(
                radius: 12,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    _StatBadge(
                      label: strings.partiesCountLabel,
                      value: '${_parties.length}',
                    ),
                    _VerticalDivider(),
                    _StatBadge(
                      label: strings.totalVolumeLabel,
                      value: '₹${_formatAmount(_totalVolume)}',
                    ),
                    _VerticalDivider(),
                    _StatBadge(
                      label: strings.avgDealLabel,
                      value: '₹${_formatAmount(_avgPerParty)}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Search field ──────────────────────────────
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                boxShadow: theme.brightness == Brightness.dark
                    ? []
                    : [kShadowSm],
              ),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.inter(
                  color: theme.colorScheme.onSurface,
                  fontSize: 14.5,
                ),
                decoration: InputDecoration(
                  hintText: strings.searchPeopleHint,
                  hintStyle: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.38),
                    fontSize: 14,
                  ),
                  prefixIcon:
                      const Icon(Icons.search, color: kPrimary, size: 22),
                  filled: true,
                  fillColor: theme.cardColor,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 15),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide:
                        BorderSide(color: kPrimary.withValues(alpha: 0.20)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide:
                        const BorderSide(color: kPrimary, width: 1.5),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide:
                        BorderSide(color: kPrimary.withValues(alpha: 0.20)),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ── List ──────────────────────────────────────
            Expanded(
              child: _isLoading
                  ? const ShimmerList(count: 5, cardHeight: 76)
                  : _parties.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.people_outline,
                                  size: 44,
                                  color: kPrimary.withValues(alpha: 0.3)),
                              const SizedBox(height: 10),
                              Text(
                                strings.noPeopleFound,
                                style: GoogleFonts.inter(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.45),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: _parties.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final party = _parties[index];
                            return PartyCard(
                              party: party,
                              onReturn: _loadParties,
                            )
                                .animate()
                                .fade(duration: 300.ms, delay: (50 * index.clamp(0, 8)).ms)
                                .slideY(begin: 0.1, curve: Curves.easeOutQuad);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    }
    return amount.toStringAsFixed(0);
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: kPrimary.withValues(alpha: 0.14),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;

  const _StatBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: kPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.45),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Party card ────────────────────────────────────────────────────
class PartyCard extends StatefulWidget {
  final Party party;
  final VoidCallback? onReturn;

  const PartyCard({super.key, required this.party, this.onReturn});

  @override
  State<PartyCard> createState() => _PartyCardState();
}

class _PartyCardState extends State<PartyCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) async {
        setState(() => _pressed = false);
        await Navigator.pushNamed(context, '/party_ledger',
            arguments: widget.party);
        widget.onReturn?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : kPrimary.withValues(alpha: 0.18)),
            borderRadius: BorderRadius.circular(13),
            boxShadow: isDark ? [] : [kShadowSm],
          ),
          child: Row(
            children: [
              // Gradient avatar
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kPrimary, kPrimaryDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    widget.party.name.isNotEmpty
                        ? widget.party.name[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.party.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (widget.party.hasGrainTrade)
                          _PartyServiceChip(
                            label: strings.grainTradeTitle,
                            color: kPrimary,
                          ),
                        if (widget.party.hasCleaningWork)
                          _PartyServiceChip(
                            label: strings.cleaningWorkTitle,
                            color: kSuccessGreen,
                          ),
                        if (!widget.party.hasGrainTrade &&
                            !widget.party.hasCleaningWork)
                          _PartyServiceChip(
                            label: strings.partyTypeLabel(widget.party.type),
                            color: kPrimary,
                          ),
                        Text(
                          '· ${strings.entriesCount(widget.party.transactionCount)}',
                          style: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.45),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Amount + label
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${widget.party.totalAmount.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                      color: kPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    strings.total,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.38),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.28)),
            ],
          ),
        ),
      ),
    );
  }
}

enum LedgerSegment {
  all,
  grainTrade,
  cleaningWork,
}

List<Transaction> filterLedgerTransactions(
  List<Transaction> transactions,
  LedgerSegment segment,
) {
  switch (segment) {
    case LedgerSegment.all:
      return transactions;
    case LedgerSegment.grainTrade:
      return transactions
          .where((t) => t.mode == TransactionMode.grainTrade)
          .toList();
    case LedgerSegment.cleaningWork:
      return transactions
          .where((t) => t.mode == TransactionMode.cleaningPackaging)
          .toList();
  }
}

class _PartyServiceChip extends StatelessWidget {
  final String label;
  final Color color;

  const _PartyServiceChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Party Ledger Page ─────────────────────────────────────────────
class PartyLedgerPage extends StatefulWidget {
  final Party party;

  const PartyLedgerPage({super.key, required this.party});

  @override
  State<PartyLedgerPage> createState() => _PartyLedgerPageState();
}

class _PartyLedgerPageState extends State<PartyLedgerPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  late Party _party;
  List<Transaction> _transactions = [];
  bool _isLoading = true;
  LedgerSegment _selectedSegment = LedgerSegment.all;

  @override
  void initState() {
    super.initState();
    _party = widget.party;
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    final partyId = _party.id;
    if (partyId == null) return;
    final data = await _dbHelper.getTransactionsForParty(partyId);
    final refreshedParty = await _dbHelper.getPartyById(partyId);
    if (mounted) {
      setState(() {
        _transactions = data;
        if (refreshedParty != null) _party = refreshedParty;
        _isLoading = false;
      });
    }
  }

  Future<void> _showEditContactSheet() async {
    final partyId = _party.id;
    if (partyId == null) return;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => EditPartyContactDialog(
        party: _party,
        onSave: (phone, address, notes) => _dbHelper.updatePartyDetails(
          partyId,
          phone: phone,
          address: address,
          notes: notes,
        ),
      ),
    );

    if (saved == true) {
      await _loadTransactions();
    }
  }

  Future<void> _sendPaymentReminder(double outstandingAmount) async {
    final company = context.read<ProfileProvider>().companyName;
    final sender =
        (company != null && company.trim().isNotEmpty) ? company.trim() : 'AgriVault';
    final phoneLine =
        (_party.phone != null && _party.phone!.isNotEmpty) ? ' (${_party.phone})' : '';
    final segmentLabel = _selectedSegment == LedgerSegment.grainTrade
        ? 'Grain Trade'
        : _selectedSegment == LedgerSegment.cleaningWork
            ? 'Cleaning Work'
            : 'Account';
    final msg =
        'Hello ${_party.name}$phoneLine,\n\n'
        'Friendly payment reminder from $sender: '
        'your $segmentLabel outstanding balance is ₹${outstandingAmount.toStringAsFixed(0)}.\n\n'
        'Thank you!';
    await Share.share(msg);
  }

  List<Transaction> get _visibleTransactions =>
      filterLedgerTransactions(_transactions, _selectedSegment);

  // ── Computed stats (for the active segment) ─────────────
  double _receivableFor(List<Transaction> list) => list
      .where((t) => t.isSaleOrService)
      .fold<double>(0, (sum, t) => sum + (t.outstandingAmount ?? 0));

  double _payableFor(List<Transaction> list) => list
      .where((t) => t.isPurchase)
      .fold<double>(0, (sum, t) => sum + (t.outstandingAmount ?? 0));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);
    final visible = _visibleTransactions;
    final salesTotal = visible
        .where((t) => t.isSaleOrService)
        .fold<double>(0, (sum, t) => sum + t.totalAmount);
    final purchaseTotal = visible
        .where((t) => t.isPurchase)
        .fold<double>(0, (sum, t) => sum + t.totalAmount);
    final receivableDue = _receivableFor(visible);
    final payableDue = _payableFor(visible);
    final avg = visible.isEmpty ? 0.0 : (salesTotal + purchaseTotal) / visible.length;

    final grainCount =
        filterLedgerTransactions(_transactions, LedgerSegment.grainTrade)
            .length;
    final cleaningCount =
        filterLedgerTransactions(_transactions, LedgerSegment.cleaningWork)
            .length;

    final hasContact = (_party.phone?.isNotEmpty == true) ||
        (_party.address?.isNotEmpty == true) ||
        (_party.notes?.isNotEmpty == true);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_party.name),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded, color: kPrimary),
            tooltip: 'Edit Contact Details',
            onPressed: _showEditContactSheet,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (hasContact) ...[
              AgriCard(
                radius: 12,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_party.phone?.isNotEmpty == true)
                      Row(
                        children: [
                          const Icon(Icons.phone_outlined,
                              size: 15, color: kPrimary),
                          const SizedBox(width: 6),
                          Text(
                            _party.phone!,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    if (_party.address?.isNotEmpty == true) ...[
                      if (_party.phone?.isNotEmpty == true)
                        const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 15, color: kPrimary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _party.address!,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_party.notes?.isNotEmpty == true) ...[
                      const SizedBox(height: 4),
                      Text(
                        _party.notes!,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontStyle: FontStyle.italic,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            // ── Segmented filter (All / Grain Trade / Cleaning Work) ──
            _LedgerSegmentBar(
              selected: _selectedSegment,
              allCount: _transactions.length,
              grainCount: grainCount,
              cleaningCount: cleaningCount,
              onChanged: (seg) => setState(() => _selectedSegment = seg),
            ),
            const SizedBox(height: 14),

            // ── Stats card ───────────────────────────────────────────
            AgriCard(
              radius: 14,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _LedgerStat(
                          label: strings.entries,
                          value: _isLoading
                              ? '—'
                              : visible.length.toString(),
                        ),
                      ),
                      Container(
                          width: 1,
                          height: 36,
                          color: kPrimary.withValues(alpha: 0.14)),
                      Expanded(
                        child: _LedgerStat(
                          label: (purchaseTotal > 0 && salesTotal == 0)
                              ? strings.purchasesLabel
                              : strings.salesAndWork,
                          value: _isLoading
                              ? '—'
                              : (purchaseTotal > 0 && salesTotal == 0)
                                  ? '₹${purchaseTotal.toStringAsFixed(0)}'
                                  : '₹${salesTotal.toStringAsFixed(0)}',
                        ),
                      ),
                      Container(
                          width: 1,
                          height: 36,
                          color: kPrimary.withValues(alpha: 0.14)),
                      Expanded(
                        child: _LedgerStat(
                          label: (purchaseTotal > 0 && salesTotal > 0)
                              ? strings.netBalance
                              : strings.avg,
                          value: _isLoading
                              ? '—'
                              : (purchaseTotal > 0 && salesTotal > 0)
                                  ? '${(salesTotal - purchaseTotal) < 0 ? '-' : ''}₹${(salesTotal - purchaseTotal).abs().toStringAsFixed(0)}'
                                  : '₹${avg.toStringAsFixed(0)}',
                        ),
                      ),
                    ],
                  ),
                  if (!_isLoading && purchaseTotal > 0 && salesTotal > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${strings.purchasesLabel}: ₹${purchaseTotal.toStringAsFixed(0)}  ·  ${strings.avg}: ₹${avg.toStringAsFixed(0)}',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                  // Receivable balance warning — shown only when > 0
                  if (!_isLoading && receivableDue > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: kDangerRed.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: kDangerRed.withValues(alpha: 0.20)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded,
                                    color: kDangerRed, size: 15),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    strings.receivableDueLabel,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      color: kDangerRed,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                '₹${receivableDue.toStringAsFixed(0)}',
                                style: GoogleFonts.inter(
                                  color: kDangerRed,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () =>
                                    _sendPaymentReminder(receivableDue),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: kDangerRed.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.share_rounded,
                                          size: 12, color: kDangerRed),
                                      const SizedBox(width: 4),
                                      Text(
                                        strings.remindBtn,
                                        style: GoogleFonts.inter(
                                          color: kDangerRed,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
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
                  ],
                  // Payable balance notice (credit purchases owed to supplier/farmer)
                  if (!_isLoading && payableDue > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E88E5).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: const Color(0xFF1E88E5)
                                .withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              children: [
                                const Icon(Icons.arrow_circle_up_outlined,
                                    color: Color(0xFF1E88E5), size: 15),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    strings.payableDueLabel,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFF1E88E5),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${payableDue.toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF1E88E5),
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            
            // ── Customer Intelligence ────────────────────────────────
            GestureDetector(
              onTap: () => Navigator.pushNamed(
                context,
                '/customer_intelligence',
                arguments: _party.id,
              ),
              child: AgriCard(
                radius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: kPrimary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.insights_rounded, color: kPrimary, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.customerIntelligenceTitle,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            strings.combinedHealthSub,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ── Transaction list ──────────────────────────────────────
            Expanded(
              child: _isLoading
                  ? const ShimmerList(count: 4, cardHeight: 80)
                  : visible.isEmpty
                      ? Center(
                          child: Text(
                            _selectedSegment == LedgerSegment.grainTrade
                                ? strings.noGrainEntries
                                : _selectedSegment == LedgerSegment.cleaningWork
                                    ? strings.noCleaningEntries
                                    : strings.noTransactionsFound,
                            style: GoogleFonts.inter(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: visible.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final t = visible[index];
                            final modeColor = t.isPurchase
                                ? const Color(0xFF1E88E5)
                                : t.mode == TransactionMode.grainTrade
                                    ? kPrimary
                                    : kSuccessGreen;
                            final outstanding =
                                t.outstandingAmount != null &&
                                        t.outstandingAmount! > 0
                                    ? t.outstandingAmount!
                                    : null;
                            final opLabel = t.tradeDirection != null
                                ? '${strings.modeLabel(t.mode)} · ${strings.tradeDirectionLabel(t.tradeDirection!)}'
                                : strings.modeLabel(t.mode);
                            return GestureDetector(
                              onTap: () async {
                                final result = await Navigator.pushNamed(
                                  context,
                                  '/transaction_details',
                                  arguments: t,
                                );
                                if (result == true) {
                                  _loadTransactions();
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: theme.cardColor,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border(
                                    left: BorderSide(
                                        color: modeColor, width: 3.5),
                                  ),
                                  boxShadow: isDark ? [] : [kShadowSm],
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            opLabel,
                                            style: GoogleFonts.inter(
                                              color: modeColor,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            t.grainType,
                                            style: GoogleFonts.inter(
                                              color: theme.colorScheme.onSurface,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          Text(
                                            DateFormat('dd MMM yyyy')
                                                .format(t.date),
                                            style: GoogleFonts.inter(
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.45),
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${t.isPurchase ? '-' : ''}₹${t.totalAmount.toStringAsFixed(0)}',
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: t.isPurchase
                                                ? const Color(0xFF1E88E5)
                                                : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        if (outstanding != null)
                                          Text(
                                            t.isPurchase
                                                ? '${strings.payableDueShortLabel}: ₹${outstanding.toStringAsFixed(0)}'
                                                : '₹${outstanding.toStringAsFixed(0)} ${strings.balanceDueLabel}',
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: t.isPurchase
                                                  ? const Color(0xFF1E88E5)
                                                  : kDangerRed,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ).animate().fade(duration: 300.ms, delay: (40 * index.clamp(0, 8)).ms).slideX(begin: 0.05, curve: Curves.easeOutQuad);
                           },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditPartyContactDialog extends StatefulWidget {
  final Party party;
  final Future<void> Function(String phone, String address, String notes) onSave;

  const EditPartyContactDialog({
    super.key,
    required this.party,
    required this.onSave,
  });

  @override
  State<EditPartyContactDialog> createState() =>
      _EditPartyContactDialogState();
}

class _EditPartyContactDialogState extends State<EditPartyContactDialog> {
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _notesCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _phoneCtrl = TextEditingController(text: widget.party.phone ?? '');
    _addressCtrl = TextEditingController(text: widget.party.address ?? '');
    _notesCtrl = TextEditingController(text: widget.party.notes ?? '');
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        _phoneCtrl.text,
        _addressCtrl.text,
        _notesCtrl.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save contact details: $e'),
          backgroundColor: kDangerRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kPrimary.withValues(alpha: 0.20)),
          boxShadow: const [kShadowMd],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${strings.editContactDetails} — ${widget.party.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: kPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(false),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: strings.phoneNumberLabel,
                  hintText: 'e.g. 9876543210',
                  prefixIcon: const Icon(Icons.phone_outlined, color: kPrimary),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _addressCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: strings.addressLabel,
                  hintText: 'e.g. Village Rampur, Tehsil...',
                  prefixIcon: const Icon(Icons.location_on_outlined, color: kPrimary),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: strings.notesLabel,
                  hintText: 'Optional account notes...',
                  prefixIcon: const Icon(Icons.note_outlined, color: kPrimary),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          strings.saveDetailsBtn,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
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
}

class _LedgerSegmentBar extends StatelessWidget {
  final LedgerSegment selected;
  final int allCount;
  final int grainCount;
  final int cleaningCount;
  final ValueChanged<LedgerSegment> onChanged;

  const _LedgerSegmentBar({
    required this.selected,
    required this.allCount,
    required this.grainCount,
    required this.cleaningCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget buildTab({
      required LedgerSegment segment,
      required String label,
      required int count,
      required Color accent,
    }) {
      final isSelected = selected == segment;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(segment),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
            decoration: BoxDecoration(
              color: isSelected ? accent : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$label ($count)',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected
                    ? Colors.white
                    : theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : kPrimary.withValues(alpha: 0.18),
        ),
        boxShadow: isDark ? [] : [kShadowSm],
      ),
      child: Row(
        children: [
          buildTab(
            segment: LedgerSegment.all,
            label: AppStrings.of(context).allSegment,
            count: allCount,
            accent: kPrimaryDeep,
          ),
          buildTab(
            segment: LedgerSegment.grainTrade,
            label: AppStrings.of(context).grainTradeShort,
            count: grainCount,
            accent: kPrimary,
          ),
          buildTab(
            segment: LedgerSegment.cleaningWork,
            label: AppStrings.of(context).cleaningShort,
            count: cleaningCount,
            accent: kSuccessGreen,
          ),
        ],
      ),
    );
  }
}

class _LedgerStat extends StatelessWidget {
  final String label;
  final String value;

  const _LedgerStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: GoogleFonts.inter(
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.45),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
