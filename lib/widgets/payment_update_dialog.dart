import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/payment_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

/// A dialog for recording or updating payment information on a transaction.
///
/// Supports two modes via [initialMode]:
/// - [PaymentUpdateMode.fullPayment] — marks transaction as fully paid
/// - [PaymentUpdateMode.partialPayment] — records a partial amount received
///
/// R4: Payment notes are always a free-text field. No dropdowns or categories.
class PaymentUpdateDialog extends StatefulWidget {
  final Transaction transaction;
  final PaymentUpdateMode initialMode;
  final VoidCallback onSaved;

  const PaymentUpdateDialog({
    super.key,
    required this.transaction,
    required this.onSaved,
    this.initialMode = PaymentUpdateMode.fullPayment,
  });

  static Future<void> show({
    required BuildContext context,
    required Transaction transaction,
    required VoidCallback onSaved,
    PaymentUpdateMode mode = PaymentUpdateMode.fullPayment,
  }) {
    return showDialog(
      context: context,
      builder: (_) => PaymentUpdateDialog(
        transaction: transaction,
        onSaved: onSaved,
        initialMode: mode,
      ),
    );
  }

  @override
  State<PaymentUpdateDialog> createState() => _PaymentUpdateDialogState();
}

enum PaymentUpdateMode { fullPayment, partialPayment }

class _PaymentUpdateDialogState extends State<PaymentUpdateDialog> {
  late PaymentUpdateMode _mode;
  final _paymentService = PaymentService();

  String _selectedMethod = 'Cash';
  final List<String> _methods = ['Cash', 'Cheque', 'Online'];

  DateTime _receivedDate = DateTime.now();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _amountPaidController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();

  bool _isSaving = false;
  double _outstandingPreview = 0;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    // If existing payment method is non-credit, pre-select it
    final existing = widget.transaction.paymentMethod;
    if (_methods.contains(existing)) _selectedMethod = existing;

    _amountPaidController.addListener(_updateOutstandingPreview);
  }

  @override
  void dispose() {
    _referenceController.dispose();
    _notesController.dispose();
    _amountPaidController.dispose();
    super.dispose();
  }

  void _updateOutstandingPreview() {
    final sessionInput = double.tryParse(_amountPaidController.text) ?? 0;
    // Cumulative: add to whatever was already paid (0 if first partial payment)
    final alreadyPaid = widget.transaction.amountPaid ?? 0;
    final newCumulative = alreadyPaid + sessionInput;
    setState(() {
      _outstandingPreview = (widget.transaction.totalAmount - newCumulative)
          .clamp(0, widget.transaction.totalAmount);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _receivedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _receivedDate = picked);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (widget.transaction.id == null) return;
    setState(() => _isSaving = true);

    try {
      if (_mode == PaymentUpdateMode.fullPayment) {
        await _paymentService.markAsPaid(
          widget.transaction.id!,
          totalAmount: widget.transaction.totalAmount,
          paymentMethod: _selectedMethod,
          receivedDate: _receivedDate,
          paymentReference: _referenceController.text.trim().isEmpty ? null : _referenceController.text.trim(),
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(), // R4: free-text stored as-is
        );
      } else {
        final sessionInput = double.tryParse(_amountPaidController.text) ?? 0;
        final currentOutstanding = widget.transaction.outstandingAmount
            ?? widget.transaction.totalAmount;

        if (sessionInput <= 0) {
          _showError('Amount must be greater than ₹0');
          setState(() => _isSaving = false);
          return;
        }
        if (sessionInput > currentOutstanding) {
          _showError(
            'Payment of ₹${sessionInput.toStringAsFixed(0)} exceeds '
            'outstanding balance of ₹${currentOutstanding.toStringAsFixed(0)}',
          );
          setState(() => _isSaving = false);
          return;
        }
        
        // Auto-promote to fully paid when session amount equals remaining outstanding
        if (sessionInput >= currentOutstanding) {
          await _paymentService.markAsPaid(
            widget.transaction.id!,
            totalAmount: widget.transaction.totalAmount,
            paymentMethod: _selectedMethod,
            receivedDate: _receivedDate,
            paymentReference: _referenceController.text.trim().isEmpty ? null : _referenceController.text.trim(),
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
        } else {
          await _paymentService.markAsPartiallyPaid(
            widget.transaction.id!,
            sessionAmount: sessionInput, // Use session exact amount, not cumulative
            totalAmount: widget.transaction.totalAmount,
            paymentMethod: _selectedMethod,
            paymentDate: _receivedDate,
            paymentReference: _referenceController.text.trim().isEmpty ? null : _referenceController.text.trim(),
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved();
    } catch (e) {
      if (mounted) _showError('Failed to save: $e');
      setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: kDangerRed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final bool isPurchase = widget.transaction.isPurchase;
    final total = widget.transaction.totalAmount;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: kPrimary.withValues(alpha: 0.20)),
          boxShadow: [kShadowMd],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.updatePaymentTitle,
                          style: GoogleFonts.inter(
                            color: kPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          widget.transaction.customerName,
                          style: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                            fontSize: 12.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),

              const SizedBox(height: 4),

              // ── Total / Outstanding chip ──────────────────────────
              // Show outstanding (not total) when there's already a prior partial payment
              () {
                final alreadyPaid = widget.transaction.amountPaid ?? 0;
                final isPartial = alreadyPaid > 0 &&
                    widget.transaction.paymentStatus == PaymentStatus.partiallyPaid;
                final displayAmount = isPartial
                    ? (widget.transaction.outstandingAmount ?? total)
                    : total;
                final chipLabel = isPartial
                    ? 'Outstanding: ₹${displayAmount.toStringAsFixed(0)}'
                    : 'Total: ₹${displayAmount.toStringAsFixed(0)}';
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isPartial
                        ? kDangerRed.withValues(alpha: 0.08)
                        : kPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    chipLabel,
                    style: GoogleFonts.inter(
                      color: isPartial ? kDangerRed : kPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                );
              }(),

              const SizedBox(height: 18),

              // ── Mode toggle ───────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _ModeButton(
                      label: strings.fullPaymentBtn,
                      icon: Icons.check_circle_outline,
                      selected: _mode == PaymentUpdateMode.fullPayment,
                      onTap: () =>
                          setState(() => _mode = PaymentUpdateMode.fullPayment),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ModeButton(
                      label: strings.partialPaymentBtn,
                      icon: Icons.pie_chart_outline,
                      selected: _mode == PaymentUpdateMode.partialPayment,
                      onTap: () => setState(
                          () => _mode = PaymentUpdateMode.partialPayment),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // ── Partial amount field ──────────────────────────
              if (_mode == PaymentUpdateMode.partialPayment) ...[
                () {
                  final alreadyPaid = widget.transaction.amountPaid ?? 0;
                  // Show prior paid amount as context only when > 0
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Label(isPurchase
                          ? strings.amountPaidOutThisPayment
                          : strings.amountReceivedThisPayment),
                      if (alreadyPaid > 0) ...[
                        const SizedBox(height: 3),
                        Text(
                          '${isPurchase ? strings.paidOutLabel : strings.paidLabel}: ₹${alreadyPaid.toStringAsFixed(0)}',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: kSuccessGreen,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  );
                }(),
                const SizedBox(height: 6),
                TextField(
                  controller: _amountPaidController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  style: GoogleFonts.inter(
                      color: theme.colorScheme.onSurface, fontSize: 15),
                  decoration: _fieldDecoration(context, '0.00'),
                ),
                const SizedBox(height: 8),
                // Outstanding preview
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: kDangerRed.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Outstanding after this payment:',
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6)),
                      ),
                      Text(
                        '₹${_outstandingPreview.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: kDangerRed,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // ── Payment method (for both modes) ────────────
              _Label('Payment Method'),
              const SizedBox(height: 6),
              _MethodSelector(
                methods: _methods,
                selected: _selectedMethod,
                onSelected: (m) => setState(() => _selectedMethod = m),
              ),
              const SizedBox(height: 16),

              // ── Payment Reference ────────────
              _Label('Payment Reference (UTR / Cheque No.)'),
              const SizedBox(height: 6),
              TextField(
                controller: _referenceController,
                style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface, fontSize: 14),
                decoration: _fieldDecoration(context, 'Required for Online/Cheque'),
              ),
              const SizedBox(height: 16),

              // Date picker
              _Label('Payment Date'),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border.all(
                        color: kPrimary.withValues(alpha: 0.25), width: 1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          color: kPrimary, size: 18),
                      const SizedBox(width: 10),
                      Text(
                        DateFormat('dd MMM yyyy').format(_receivedDate),
                        style: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Payment Notes (R4: always free-text) ──────────
              _Label('Payment Notes (optional)'),
              const SizedBox(height: 6),
              TextField(
                controller: _notesController,
                maxLines: 3,
                style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface, fontSize: 14),
                decoration: _fieldDecoration(
                  context,
                  'e.g. Received through broker, Adjusted in settlement...',
                ).copyWith(contentPadding: const EdgeInsets.all(12)),
              ),

              const SizedBox(height: 22),

              // ── Save button ───────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 46,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kPrimary, kPrimaryDeep],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [kShadowLg],
                  ),
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child:
                                CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            _mode == PaymentUpdateMode.fullPayment
                                ? strings.markAsPaidBtn
                                : strings.savePaymentBtn,
                            style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600),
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

  InputDecoration _fieldDecoration(BuildContext context, String hint) {
    final theme = Theme.of(context);
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.38),
        fontSize: 14,
      ),
      filled: true,
      fillColor: theme.scaffoldBackgroundColor,
      isDense: true,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: kPrimary.withValues(alpha: 0.25)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kPrimary, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: kPrimary.withValues(alpha: 0.25)),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.70),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? kPrimary.withValues(alpha: 0.12)
              : Theme.of(context).scaffoldBackgroundColor,
          border: Border.all(
            color: selected ? kPrimary : kPrimary.withValues(alpha: 0.20),
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16,
                color: selected
                    ? kPrimary
                    : Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.45)),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? kPrimary
                    : Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodSelector extends StatelessWidget {
  final List<String> methods;
  final String selected;
  final ValueChanged<String> onSelected;

  const _MethodSelector({
    required this.methods,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: methods.map((m) {
        final isSelected = m == selected;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: m == methods.last ? 0 : 8),
            child: GestureDetector(
              onTap: () => onSelected(m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected
                      ? kPrimary
                      : Theme.of(context).scaffoldBackgroundColor,
                  border: Border.all(
                      color: isSelected
                          ? kPrimary
                          : kPrimary.withValues(alpha: 0.20)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  m,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
