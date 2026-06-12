import 'package:agrivault/models/payment_event_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';

/// Manages the payment lifecycle for transactions.
///
/// Enforces business rules:
/// - Credit payment → pending status
/// - Cash/Cheque/Online → paid status
/// - R5: Badge count includes pending AND partially_paid
/// - R4: Payment notes are always free-text — no validation or categories
class PaymentService {
  final DatabaseHelper _db = DatabaseHelper();

  /// R5: Returns count of transactions requiring attention.
  /// Includes: pending + partially_paid.
  /// Excludes: paid, and NULL/legacy records.
  Future<int> getPendingCount() => _db.getPendingCount();

  /// R5: Returns list of transactions requiring attention.
  /// Includes: pending + partially_paid, ordered by date descending.
  Future<List<Transaction>> getPendingAndPartialTransactions() =>
      _db.getPendingAndPartialTransactions();

  /// Marks a transaction as fully paid.
  ///
  /// Sets:
  /// - paymentStatus = paid
  /// - amountPaid = totalAmount
  /// - outstandingAmount = 0
  /// - paymentReceivedDate = receivedDate ?? DateTime.now()
  /// - paymentNotes = notes (R4: free-text, stored as-is)
  /// - paymentReceivedAt = DateTime.now() (audit)
  /// - updatedAt = DateTime.now() (audit)
  Future<void> markAsPaid(
    int id, {
    required double totalAmount,
    required String paymentMethod,
    DateTime? receivedDate,
    String? paymentReference,
    String? notes, 
  }) async {
    final transaction = await _db.getTransactionById(id);
    if (transaction == null) throw Exception('Transaction not found');

    final sessionAmount = transaction.outstandingAmount ?? transaction.totalAmount;

    // If already fully paid, do nothing
    if (sessionAmount <= 0) return;

    await _recordPayment(
      transactionId: id,
      amount: sessionAmount,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      paymentDate: receivedDate ?? DateTime.now(),
      paymentReference: paymentReference,
      paymentNote: notes,
    );
  }

  Future<void> markAsPartiallyPaid(
    int id, {
    required double sessionAmount, // Exact amount received this session
    required double totalAmount,
    required String paymentMethod, // Enforced by UI and validation
    required DateTime paymentDate,
    String? paymentReference,
    String? notes,
  }) async {
    final transaction = await _db.getTransactionById(id);
    if (transaction == null) throw Exception('Transaction not found');

    await _recordPayment(
      transactionId: id,
      amount: sessionAmount,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      paymentDate: paymentDate,
      paymentReference: paymentReference,
      paymentNote: notes,
    );
  }

  Future<void> markAsPending(int id) async {
    final transaction = await _db.getTransactionById(id);
    if (transaction == null) return;

    // Delete all payment events to revert to pending
    final events = await _db.getPaymentEventsByTransactionId(id);
    for (final e in events) {
      if (e.id != null) await _db.deletePaymentEvent(e.id!);
    }

    // Also zero out legacy baseline since the transaction is explicitly marked pending
    if ((transaction.legacyPaidBaseline ?? 0) > 0) {
      await _db.database.then((db) {
        db.update(
          'transactions',
          {'legacyPaidBaseline': 0.0},
          where: 'id = ?',
          whereArgs: [id],
        );
      });
    }

    await _recalculateCache(id, transaction.totalAmount);
  }

  Future<void> _recordPayment({
    required int transactionId,
    required double amount,
    required double totalAmount,
    required String paymentMethod,
    required DateTime paymentDate,
    String? paymentReference,
    String? paymentNote,
  }) async {
    // ── Part 5: Validation Rules ──
    if (transactionId <= 0) throw Exception('Invalid transaction ID.');
    if (amount <= 0) throw Exception('Payment amount must be greater than 0.');
    if (paymentMethod.trim().isEmpty) throw Exception('Payment method is required. Partial payments must specify a method.');
    
    // Payment Reference Validation
    final methodLower = paymentMethod.toLowerCase();
    if (methodLower == 'cheque' || methodLower == 'online') {
      if (paymentReference == null || paymentReference.trim().isEmpty) {
        throw Exception('Payment reference (UTR/Cheque No.) is mandatory for $paymentMethod payments.');
      }
    }
    
    final transaction = await _db.getTransactionById(transactionId);
    if (transaction == null) throw Exception('Transaction not found.');
    
    final remaining = transaction.outstandingAmount ?? transaction.totalAmount;
    if (amount > remaining + 0.01) {
      throw Exception('Payment amount (₹$amount) cannot exceed remaining balance (₹$remaining).');
    }

    // ── STEP 1: Create PaymentEvent ──
    final event = PaymentEvent(
      transactionId: transactionId,
      amount: amount,
      paymentMethod: paymentMethod,
      paymentDate: paymentDate,
      paymentReference: paymentReference?.trim(),
      paymentNote: paymentNote?.trim(),
      createdAt: DateTime.now(),
    );
    await _db.insertPaymentEvent(event);

    // ── STEP 2: Update cached transaction values ──
    await _recalculateCache(transactionId, totalAmount);
  }

  Future<void> _recalculateCache(int transactionId, double totalAmount) async {
    final events = await _db.getPaymentEventsByTransactionId(transactionId);
    final transaction = await _db.getTransactionById(transactionId);
    if (transaction == null) return;

    final legacyPaidBaseline = transaction.legacyPaidBaseline ?? 0.0;

    // ── Phase 2B.5: Cache Recalculation Rules ──
    double sumPaid = 0;
    DateTime? latestDate;

    for (final e in events) {
      sumPaid += e.amount;
      if (latestDate == null || e.paymentDate.isAfter(latestDate)) {
        latestDate = e.paymentDate;
      }
    }

    final totalPaid = legacyPaidBaseline + sumPaid;
    final outstanding = totalAmount - totalPaid;

    PaymentStatus status;
    if (totalPaid == 0) {
      status = PaymentStatus.pending;
    } else if (totalPaid >= totalAmount - 0.01) {
      status = PaymentStatus.paid;
    } else {
      status = PaymentStatus.partiallyPaid;
    }

    await _db.updatePaymentStatus(
      transactionId,
      status: status,
      amountPaid: totalPaid,
      outstandingAmount: outstanding < 0 ? 0 : outstanding,
      // If no new events exist, keep the legacy date (or null).
      paymentReceivedDate: latestDate ?? transaction.paymentReceivedDate,
    );
  }

  /// Determines initial payment status when creating a new transaction.
  ///
  /// Business rule:
  /// - Credit → pending (payment not yet received)
  /// - Cash / Cheque / Online → paid (payment received at time of entry)
  static PaymentStatus initialStatusForMethod(String paymentMethod) {
    if (paymentMethod.toLowerCase() == 'credit') {
      return PaymentStatus.pending;
    }
    return PaymentStatus.paid;
  }

  /// Computes initial amountPaid based on payment method.
  static double initialAmountPaid(String paymentMethod, double totalAmount) {
    if (paymentMethod.toLowerCase() == 'credit') return 0;
    return totalAmount;
  }

  /// Computes initial outstandingAmount based on payment method.
  static double initialOutstandingAmount(String paymentMethod, double totalAmount) {
    if (paymentMethod.toLowerCase() == 'credit') return totalAmount;
    return 0;
  }
}
