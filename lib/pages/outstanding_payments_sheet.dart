import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/payment_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/payment_update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

/// A draggable bottom sheet displaying all transactions requiring payment attention.
///
/// R5: Shows pending + partially_paid transactions.
/// Legacy/NULL status transactions are NOT shown here — they require explicit
/// user action to classify (e.g., from Transaction Details page).
class OutstandingPaymentsSheet extends StatefulWidget {
  final VoidCallback onPaymentUpdated;

  const OutstandingPaymentsSheet({
    super.key,
    required this.onPaymentUpdated,
  });

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onPaymentUpdated,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OutstandingPaymentsSheet(
        onPaymentUpdated: onPaymentUpdated,
      ),
    );
  }

  @override
  State<OutstandingPaymentsSheet> createState() =>
      _OutstandingPaymentsSheetState();
}

class _OutstandingPaymentsSheetState extends State<OutstandingPaymentsSheet> {
  final _paymentService = PaymentService();
  List<Transaction> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _paymentService.getPendingAndPartialTransactions();
    if (mounted) {
      setState(() {
        _transactions = data;
        _isLoading = false;
      });
    }
  }

  void _onPaymentSaved() {
    _load(); // Refresh list
    widget.onPaymentUpdated(); // Update bell badge on home
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      builder: (_, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [kShadowMd],
          ),
          child: Column(
            children: [
              // ── Drag handle ───────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),

              // ── Header ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: kPrimary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.notifications_outlined,
                          color: kPrimary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.outstandingPaymentsTitle,
                            style: GoogleFonts.inter(
                              color: theme.colorScheme.onSurface,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!_isLoading)
                            Text(
                              _transactions.isEmpty
                                  ? strings.noOutstandingAtThisTime
                                  : strings.txNeedAttentionCount(_transactions.length),
                              style: GoogleFonts.inter(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.50),
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!_isLoading && _transactions.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: kDangerRed.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_transactions.length}',
                          style: GoogleFonts.inter(
                            color: kDangerRed,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // ── Content ───────────────────────────────────────
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: kPrimary))
                    : _transactions.isEmpty
                        ? _EmptyState()
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            itemCount: _transactions.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              return _OutstandingCard(
                                transaction: _transactions[index],
                                onPaymentSaved: _onPaymentSaved,
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: kSuccessGreen.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_outline,
                color: kSuccessGreen, size: 36),
          ),
          const SizedBox(height: 14),
          Text(
            strings.allCaughtUp,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: kSuccessGreen,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            strings.noOutstandingAtThisTime,
            style: GoogleFonts.inter(
              fontSize: 13,
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _OutstandingCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onPaymentSaved;

  const _OutstandingCard({
    required this.transaction,
    required this.onPaymentSaved,
  });

  Color get _statusColor {
    if (transaction.isPurchase) {
      return const Color(0xFF1E88E5);
    }
    if (transaction.paymentStatus == PaymentStatus.partiallyPaid) {
      return const Color(0xFFE65100); // deep orange
    }
    return const Color(0xFFF59E0B); // amber for pending
  }

  String _localizedStatusLabel(AppStrings strings) {
    if (transaction.paymentStatus == PaymentStatus.partiallyPaid) {
      return '◑ ${strings.paymentStatusLabel(PaymentStatus.partiallyPaid)}';
    }
    return '⏳ ${strings.paymentStatusLabel(PaymentStatus.pending)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);
    final bool isPurchase = transaction.isPurchase;
    final outstanding = transaction.outstandingAmount ?? transaction.totalAmount;
    final Color amountColor = isPurchase ? const Color(0xFF1E88E5) : kDangerRed;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(13),
        border: Border(
          left: BorderSide(color: _statusColor, width: 3.5),
        ),
        boxShadow: isDark ? [] : [kShadowSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top row ──────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.customerName,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: theme.colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Direction chip (Receivable vs Payable)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: amountColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isPurchase ? strings.payableTag : strings.receivableTag,
                            style: GoogleFonts.inter(
                              color: amountColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        // Status chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _localizedStatusLabel(strings),
                            style: GoogleFonts.inter(
                              color: _statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          DateFormat('dd MMM yyyy').format(transaction.date),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.40),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Outstanding amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${outstanding.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: amountColor,
                    ),
                  ),
                  Text(
                    isPurchase
                        ? strings.payableDueShortLabel
                        : strings.balanceDueLabel,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.38),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ── Partial payment info ──────────────────────────────
          if (transaction.paymentStatus == PaymentStatus.partiallyPaid &&
              transaction.amountPaid != null) ...[
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: kSuccessGreen.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${strings.total}: ₹${transaction.totalAmount.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                  ),
                  Text(
                    '${isPurchase ? strings.paidOutLabel : strings.paidLabel}: ₹${transaction.amountPaid!.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: kSuccessGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // ── Action buttons ────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: strings.markAsPaidBtn,
                  icon: Icons.check_circle_outline,
                  primary: true,
                  onTap: () => PaymentUpdateDialog.show(
                    context: context,
                    transaction: transaction,
                    onSaved: onPaymentSaved,
                    mode: PaymentUpdateMode.fullPayment,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionButton(
                  label: strings.partialPaymentBtn,
                  icon: Icons.pie_chart_outline,
                  primary: false,
                  onTap: () => PaymentUpdateDialog.show(
                    context: context,
                    transaction: transaction,
                    onSaved: onPaymentSaved,
                    mode: PaymentUpdateMode.partialPayment,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool primary;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: primary ? kPrimary : Colors.transparent,
          border: Border.all(
            color: primary ? kPrimary : kPrimary.withValues(alpha: 0.30),
          ),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 14,
                color: primary
                    ? Colors.white
                    : kPrimary.withValues(alpha: 0.70)),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: primary ? Colors.white : kPrimary.withValues(alpha: 0.80),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
