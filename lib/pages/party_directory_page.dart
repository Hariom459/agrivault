import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:agrivault/widgets/shimmer_card.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
class PartyDirectoryPage extends StatefulWidget {
  const PartyDirectoryPage({super.key});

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
  }

  @override
  void dispose() {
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
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('People Ledger'),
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
                      label: 'Parties',
                      value: '${_parties.length}',
                    ),
                    _VerticalDivider(),
                    _StatBadge(
                      label: 'Total Volume',
                      value: '₹${_formatAmount(_totalVolume)}',
                    ),
                    _VerticalDivider(),
                    _StatBadge(
                      label: 'Avg Deal',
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
                  hintText: 'Search Ram, Gopal, supplier, farmer...',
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
                                'No people found',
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
                            return PartyCard(party: party)
                                .animate()
                                .fade(duration: 300.ms, delay: (50 * index).ms)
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

  const PartyCard({super.key, required this.party});

  @override
  State<PartyCard> createState() => _PartyCardState();
}

class _PartyCardState extends State<PartyCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        Navigator.pushNamed(context, '/party_ledger',
            arguments: widget.party);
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
                    Row(
                      children: [
                        // Type chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: kPrimary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            widget.party.type.label,
                            style: GoogleFonts.inter(
                              color: kPrimary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '· ${widget.party.transactionCount} entries',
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
                    'Total',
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

// ── Party Ledger Page ─────────────────────────────────────────────
class PartyLedgerPage extends StatefulWidget {
  final Party party;

  const PartyLedgerPage({super.key, required this.party});

  @override
  State<PartyLedgerPage> createState() => _PartyLedgerPageState();
}

class _PartyLedgerPageState extends State<PartyLedgerPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Transaction> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    final partyId = widget.party.id;
    if (partyId == null) return;
    final data = await _dbHelper.getTransactionsForParty(partyId);
    if (mounted) {
      setState(() {
        _transactions = data;
        _isLoading = false;
      });
    }
  }

  // ── Computed stats ──────────────────────────────────────
  double get _totalOutstanding => _transactions.fold<double>(
        0,
        (sum, t) => sum + (t.outstandingAmount ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final total = _transactions.fold<double>(
        0, (sum, t) => sum + t.totalAmount);
    final avg = _transactions.isEmpty ? 0.0 : total / _transactions.length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(widget.party.name),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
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
                          label: 'Entries',
                          value: _isLoading
                              ? '—'
                              : _transactions.length.toString(),
                        ),
                      ),
                      Container(
                          width: 1,
                          height: 36,
                          color: kPrimary.withValues(alpha: 0.14)),
                      Expanded(
                        child: _LedgerStat(
                          label: 'Total',
                          value: _isLoading
                              ? '—'
                              : '₹${total.toStringAsFixed(0)}',
                        ),
                      ),
                      Container(
                          width: 1,
                          height: 36,
                          color: kPrimary.withValues(alpha: 0.14)),
                      Expanded(
                        child: _LedgerStat(
                          label: 'Avg',
                          value: _isLoading
                              ? '—'
                              : '₹${avg.toStringAsFixed(0)}',
                        ),
                      ),
                    ],
                  ),
                  // Outstanding balance warning — shown only when > 0
                  if (!_isLoading && _totalOutstanding > 0) ...[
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
                          Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded,
                                  color: kDangerRed, size: 15),
                              const SizedBox(width: 6),
                              Text(
                                'Outstanding Balance',
                                style: GoogleFonts.inter(
                                  color: kDangerRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '₹${_totalOutstanding.toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              color: kDangerRed,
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
            const SizedBox(height: 16),
            
            // ── Customer Intelligence ────────────────────────────────
            GestureDetector(
              onTap: () => Navigator.pushNamed(
                context,
                '/customer_intelligence',
                arguments: widget.party.id,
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
                            'Customer Intelligence',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            'View health score and risk factors',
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
            const SizedBox(height: 16),

            // ── Transaction list ──────────────────────────────────────
            Expanded(
              child: _isLoading
                  ? const ShimmerList(count: 4, cardHeight: 80)
                  : _transactions.isEmpty
                      ? Center(
                          child: Text(
                            'No transactions found.',
                            style: GoogleFonts.inter(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _transactions.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final t = _transactions[index];
                            final modeColor =
                                t.mode == TransactionMode.grainTrade
                                    ? kPrimary
                                    : kSuccessGreen;
                            final outstanding =
                                t.outstandingAmount != null &&
                                        t.outstandingAmount! > 0
                                    ? t.outstandingAmount!
                                    : null;
                            return GestureDetector(
                              onTap: () => Navigator.pushNamed(
                                context,
                                '/transaction_details',
                                arguments: t,
                              ),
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
                                            t.mode.label,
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
                                          '₹${t.totalAmount.toStringAsFixed(0)}',
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        if (outstanding != null)
                                          Text(
                                            '₹${outstanding.toStringAsFixed(0)} due',
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: kDangerRed,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ).animate().fade(duration: 300.ms, delay: (40 * index).ms).slideX(begin: 0.05, curve: Curves.easeOutQuad);
                           },
                        ),
            ),
          ],
        ),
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
