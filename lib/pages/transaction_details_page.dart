import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/models/payment_event_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/payment_update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agrivault/utils/app_constants.dart';

class TransactionDetailsPage extends StatefulWidget {
  final Transaction transaction;

  const TransactionDetailsPage({super.key, required this.transaction});

  @override
  State<TransactionDetailsPage> createState() => _TransactionDetailsPageState();
}

class _TransactionDetailsPageState extends State<TransactionDetailsPage>
    with SingleTickerProviderStateMixin {
  final GlobalKey _globalKey = GlobalKey();
  bool _entranceComplete = false;
  bool _auditExpanded = false;
  bool _didUpdatePayment = false;
  bool _capturingReceipt = false;
  late Transaction _transaction; // mutable for payment updates

  late AnimationController _fabController;
  late Animation<double> _fabScale;

  @override
  void initState() {
    super.initState();
    _transaction = widget.transaction;
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fabScale = CurvedAnimation(
      parent: _fabController,
      curve: Curves.elasticOut,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _entranceComplete = true);
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) _fabController.forward();
        });
      }
    });
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  Future<void> _editTransaction() async {
    final result = await Navigator.pushNamed(
      context,
      '/edit_transaction',
      arguments: _transaction,
    );
    if (result == true && mounted && _transaction.id != null) {
      final updated =
          await DatabaseHelper().getTransactionById(_transaction.id!);
      if (mounted && updated != null) {
        setState(() {
          _transaction = updated;
          _didUpdatePayment = true;
        });
      }
    }
  }

  Future<void> _shareTransactionDetails() async {
    try {
      setState(() => _capturingReceipt = true);
      await WidgetsBinding.instance.endOfFrame;

      RenderRepaintBoundary boundary = _globalKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      if (mounted) setState(() => _capturingReceipt = false);

      final directory = await getTemporaryDirectory();
      final imagePath =
          await File('${directory.path}/transaction_receipt.png').create();
      await imagePath.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(imagePath.path)],
        text: 'Receipt for ${_transaction.customerName} (₹${_transaction.totalAmount.toStringAsFixed(0)})',
      );
    } catch (e) {
      if (mounted) setState(() => _capturingReceipt = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing receipt: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final bool isPurchase = _transaction.isPurchase;
    final hasExtraCharges = (_transaction.labourQty ?? 0) > 0 ||
        (_transaction.ppBags ?? 0) > 0 ||
        (_transaction.medBalls ?? 0) > 0;
    final isPendingOrPartial = _transaction.paymentStatus == PaymentStatus.pending ||
        _transaction.paymentStatus == PaymentStatus.partiallyPaid;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_didUpdatePayment);
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back,
                color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(_didUpdatePayment),
          ),
        title: Text(
          strings.txDetailsTitle,
          style: GoogleFonts.inter(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (_transaction.id != null)
            IconButton(
              icon: Icon(Icons.edit_outlined, color: kPrimary),
              tooltip: 'Edit Entry',
              onPressed: _editTransaction,
            ),
        ],
      ),
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Mark as Paid FAB — only visible for pending/partial transactions
          if (isPendingOrPartial)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ScaleTransition(
                scale: _fabScale,
                child: FloatingActionButton.extended(
                  heroTag: 'payFab',
                  onPressed: () {
                    PaymentUpdateDialog.show(
                      context: context,
                      transaction: _transaction,
                      onSaved: () async {
                        // Reload transaction from DB after payment update
                        if (!mounted || _transaction.id == null) return;
                        final updated = await DatabaseHelper().getTransactionById(_transaction.id!);
                        if (mounted && updated != null) {
                          setState(() {
                            _transaction = updated;
                            _didUpdatePayment = true;
                          });
                        }
                      },
                    );
                  },
                  backgroundColor: isPurchase ? const Color(0xFF1E88E5) : kSuccessGreen,
                  icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                  label: Text(
                    strings.markAsPaidBtn,
                    style: GoogleFonts.inter(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ScaleTransition(
            scale: _fabScale,
            child: FloatingActionButton(
              heroTag: 'shareFab',
              onPressed: _shareTransactionDetails,
              backgroundColor: kPrimary,
              tooltip: 'Share Transaction',
              child: const Icon(Icons.share, color: Colors.white),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
        child: AnimatedOpacity(
          opacity: _entranceComplete ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: AnimatedSlide(
            offset:
                _entranceComplete ? Offset.zero : const Offset(0, 0.03),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: RepaintBoundary(
              key: _globalKey,
              child: Container(
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_capturingReceipt) ...[
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: kPrimary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${isPurchase ? strings.purchaseVoucherBadge : strings.officialReceiptBadge}${_transaction.id != null ? ' #${_transaction.id}' : ''}',
                            style: GoogleFonts.inter(
                              color: kPrimaryDeep,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                    _buildHeader(_transaction),
                    const Divider(height: 30, thickness: 1),
                    _buildDetailRow(
                        strings.entryTypeRow,
                        _transaction.tradeDirection != null
                            ? '${strings.modeLabel(_transaction.mode)} (${strings.tradeDirectionLabel(_transaction.tradeDirection!)})'
                            : strings.modeLabel(_transaction.mode)),
                    _buildDetailRow(
                        isPurchase
                            ? strings.supplierNameRow
                            : strings.customerNameRow,
                        _transaction.customerName),
                    _buildDetailRow(
                        strings.grainTypeRow, _transaction.grainType),
                    _buildDetailRow(
                        strings.quantityQuintalsRow,
                        _transaction.quantity == _transaction.quantity.toInt()
                            ? _transaction.quantity.toInt().toString()
                            : _transaction.quantity.toString()),
                    if (_transaction.chargesPerQuintal != null)
                      _buildDetailRow(strings.chargesPerQuintalRow,
                          '₹${_transaction.chargesPerQuintal == _transaction.chargesPerQuintal!.toInt() ? _transaction.chargesPerQuintal!.toInt() : _transaction.chargesPerQuintal}'),
                    _buildDetailRow(strings.paymentMethodRow,
                        strings.paymentMethodLabel(_transaction.paymentMethod)),
                    if (hasExtraCharges) ...[
                      const Divider(height: 30, thickness: 1),
                      Text(
                        strings.extraChargesTitle,
                        style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline),
                      ),
                      const SizedBox(height: 10),
                      if ((_transaction.labourQty ?? 0) > 0)
                        _buildExtraChargeRow(
                          '${strings.extraLabourLabel}:',
                          _transaction.labourQty ?? 0,
                          _transaction.labourAmt ?? 0,
                        ),
                      if ((_transaction.ppBags ?? 0) > 0)
                        _buildExtraChargeRow(
                          '${strings.ppBagsLabel}:',
                          _transaction.ppBags ?? 0,
                          _transaction.ppAmt ?? 0,
                        ),
                      if ((_transaction.medBalls ?? 0) > 0)
                        _buildExtraChargeRow(
                          '${strings.medicineBallLabel}:',
                          _transaction.medBalls ?? 0,
                          _transaction.medAmt ?? 0,
                        ),
                    ],
                    const Divider(height: 30, thickness: 1),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isPurchase
                              ? strings.totalPayableTitle
                              : strings.totalAmountTitle,
                          style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '₹${_transaction.totalAmount.toStringAsFixed(2)}',
                          style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isPurchase
                                  ? const Color(0xFF1E88E5)
                                  : kPrimary),
                        ),
                      ],
                    ),
                    if (_transaction.amountPaid != null ||
                        _transaction.outstandingAmount != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${isPurchase ? strings.paidOutLabel : strings.paidLabel}: ₹${(_transaction.amountPaid ?? 0).toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isPurchase
                                  ? const Color(0xFF1E88E5)
                                  : kSuccessGreen,
                            ),
                          ),
                          Text(
                            '${isPurchase ? strings.payableDueShortLabel : strings.balanceDueLabel}: ₹${(_transaction.outstandingAmount ?? 0).toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: (_transaction.outstandingAmount ?? 0) > 0
                                  ? (isPurchase
                                      ? const Color(0xFF1E88E5)
                                      : kDangerRed)
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ],
                    // ── Transaction Notes section ───────────────────
                    if (_transaction.transactionNote != null &&
                        _transaction.transactionNote!.isNotEmpty) ...[
                      const Divider(height: 30, thickness: 1),
                      _buildSectionTitle(strings.txNotesSection),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          _transaction.transactionNote!,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                    // ── Payment History section ───────────────────
                    if (_transaction.id != null)
                      _buildPaymentHistorySection(),
                    // ── Audit Trail section (hidden when capturing clean receipt) ──
                    if (!_capturingReceipt &&
                        (_transaction.createdAt != null ||
                            _transaction.updatedAt != null ||
                            _transaction.paymentReceivedAt != null)) ...[
                      const Divider(height: 30, thickness: 1),
                      GestureDetector(
                        onTap: () => setState(
                            () => _auditExpanded = !_auditExpanded),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildSectionTitle(strings.auditTrailSection),
                            Icon(
                              _auditExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.40),
                            ),
                          ],
                        ),
                      ),
                      if (_auditExpanded) ...[
                        const SizedBox(height: 8),
                        _buildAuditRow(
                            'Created', _transaction.createdAt),
                        _buildAuditRow(
                            'Last Updated', _transaction.updatedAt),
                        _buildAuditRow(
                            'Payment Recorded', _transaction.paymentReceivedAt),
                      ],
                    ],
                    if (_capturingReceipt) ...[
                      const Divider(height: 28, thickness: 1),
                      Center(
                        child: Text(
                          'Generated with AgriVault · Digital Grain Ledger',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildHeader(Transaction transaction) {
    ImageProvider image;
    if (transaction.userProfileImagePath != null &&
        transaction.userProfileImagePath!.isNotEmpty &&
        File(transaction.userProfileImagePath!).existsSync()) {
      image = FileImage(File(transaction.userProfileImagePath!));
    } else {
      image = const AssetImage('lib/assets/user_icon.png');
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundImage: image,
              backgroundColor: Colors.grey.shade200,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.companyName ?? 'Company Name',
                    style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction.userName ?? 'User Name',
                    style: GoogleFonts.inter(
                        fontSize: 15,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            DateFormat('EEEE, dd MMMM yyyy - hh:mm a')
                .format(transaction.date),
            style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: kPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6))),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? Theme.of(context).colorScheme.onSurface)),
          ),
        ],
      ),
    );
  }

  Widget _buildExtraChargeRow(String label, num qty, num amt) {
    String formatNum(num n) => n == n.toInt() ? n.toInt().toString() : n.toString();
    final qtyStr = formatNum(qty);
    final amtStr = formatNum(amt);
    final totalStr = formatNum(qty * amt);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6))),
          Text('$qtyStr x ₹$amtStr = ₹$totalStr',
              style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: kPrimary,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildPaymentStatusChip(PaymentStatus status) {
    Color color;
    String label;
    switch (status) {
      case PaymentStatus.paid:
        color = kSuccessGreen;
        label = '✓  Paid';
        break;
      case PaymentStatus.pending:
        color = const Color(0xFFF59E0B);
        label = '⏳  Pending';
        break;
      case PaymentStatus.partiallyPaid:
        color = const Color(0xFFE65100);
        label = '◑  Partially Paid';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildAuditRow(String label, DateTime? date) {
    final text = date != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(date)
        : '—';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.45),
            ),
          ),
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.60),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentHistorySection() {
    return FutureBuilder<List<PaymentEvent>>(
      future: DatabaseHelper().getPaymentEventsByTransactionId(_transaction.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('Error loading payment history.'),
          );
        }

        final events = snapshot.data ?? [];
        final legacyBaseline = _transaction.legacyPaidBaseline ?? 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 30, thickness: 1),
            _buildSectionTitle('Payment History'),
            const SizedBox(height: 16),
            
            // Overall status context
            if (_transaction.paymentStatus != null) ...[
              _buildPaymentStatusChip(_transaction.paymentStatus!),
              const SizedBox(height: 16),
            ],

            if (events.isEmpty && legacyBaseline > 0)
              _buildLegacyFallback()
            else if (events.isEmpty && legacyBaseline == 0)
              Text(
                'No payment history available.',
                style: GoogleFonts.inter(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  fontStyle: FontStyle.italic,
                  fontSize: 14,
                ),
              )
            else
              ...events.map((e) => _buildPaymentEventCard(e)),
          ],
        );
      },
    );
  }

  Widget _buildLegacyFallback() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kDangerRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kDangerRed.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: kDangerRed, size: 20),
              const SizedBox(width: 8),
              Text(
                'Legacy Record',
                style: GoogleFonts.inter(
                  color: kDangerRed,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Historical payment records are unavailable for this transaction because it was created before payment-event tracking was introduced.',
            style: GoogleFonts.inter(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
              height: 1.4,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          // Show the legacy paid amount so users still see total context
          _buildDetailRow('Legacy Amount Paid:', '₹${_transaction.legacyPaidBaseline?.toStringAsFixed(0)}'),
        ],
      ),
    );
  }

  Widget _buildPaymentEventCard(PaymentEvent event) {
    final theme = Theme.of(context);
    
    // Check if recorded date is different from payment date
    final pDate = event.paymentDate;
    final cDate = event.createdAt;
    final isDifferentDate = pDate.year != cDate.year || pDate.month != cDate.month || pDate.day != cDate.day;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('dd MMM yyyy').format(event.paymentDate),
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                ),
              ),
              Text(
                '₹${event.amount.toStringAsFixed(0)}',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: kSuccessGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: kPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  event.paymentMethod,
                  style: GoogleFonts.inter(
                    color: kPrimaryDeep,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (event.paymentReference != null && event.paymentReference!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ref: ${event.paymentReference}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          if (event.paymentNote != null && event.paymentNote!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Note: ${event.paymentNote}',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
          if (isDifferentDate) ...[
            const SizedBox(height: 8),
            Text(
              'Recorded On: ${DateFormat('dd MMM yyyy, hh:mm a').format(event.createdAt)}',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
