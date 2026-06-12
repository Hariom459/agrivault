import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/models/payment_event_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:flutter/foundation.dart';

/// Represents the data structure of an exported workbook.
class WorkbookData {
  final List<Map<String, String>> summarySheet;
  final List<Map<String, String>> transactionsSheet;
  final List<Map<String, String>> paymentLedgerSheet;

  WorkbookData({
    required this.summarySheet,
    required this.transactionsSheet,
    required this.paymentLedgerSheet,
  });
}

/// Defines the filter criteria for transaction export.
class ExportFilter {
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? clientName;
  final String? grainType;
  final PaymentStatus? paymentStatus;
  
  // Ledger-specific filters
  final DateTime? paymentFromDate;
  final DateTime? paymentToDate;
  final String? paymentMethod;
  final String? paymentReference;

  const ExportFilter({
    this.fromDate,
    this.toDate,
    this.clientName,
    this.grainType,
    this.paymentStatus,
    this.paymentFromDate,
    this.paymentToDate,
    this.paymentMethod,
    this.paymentReference,
  });

  bool get hasAnyFilter =>
      fromDate != null ||
      toDate != null ||
      (clientName?.isNotEmpty ?? false) ||
      (grainType?.isNotEmpty ?? false) ||
      paymentStatus != null ||
      paymentFromDate != null ||
      paymentToDate != null ||
      (paymentMethod?.isNotEmpty ?? false) ||
      (paymentReference?.isNotEmpty ?? false);
}

// Internal data container for the Isolate
class _IsolateData {
  final List<Transaction> transactions;
  final List<PaymentEvent> events;
  final ExportFilter filter;

  _IsolateData(this.transactions, this.events, this.filter);
}

// ── ISOLATE FUNCTION ────────────────────────────────────────────────────────
WorkbookData _buildWorkbook(_IsolateData data) {
  final transactions = data.transactions;
  final events = data.events;
  final filter = data.filter;

  // 1. Map events by transactionId ONCE for O(1) lookups
  final Map<int, List<PaymentEvent>> eventsByTransaction = {};
  for (var t in transactions) {
    if (t.id != null) {
      eventsByTransaction[t.id!] = [];
    }
  }
  for (var e in events) {
    if (eventsByTransaction.containsKey(e.transactionId)) {
      eventsByTransaction[e.transactionId]!.add(e);
    }
  }

  // 2. Filter Transactions Sheet
  final filteredTransactions = transactions.where((t) {
    if (filter.fromDate != null && t.date.isBefore(filter.fromDate!)) return false;
    if (filter.toDate != null) {
      final toInclusive = filter.toDate!.add(const Duration(days: 1));
      if (!t.date.isBefore(toInclusive)) return false;
    }
    if (filter.clientName != null && filter.clientName!.isNotEmpty) {
      if (!t.customerName.toLowerCase().contains(filter.clientName!.toLowerCase())) return false;
    }
    if (filter.grainType != null && filter.grainType!.isNotEmpty) {
      if (t.grainType != filter.grainType) return false;
    }
    if (filter.paymentStatus != null) {
      if (t.paymentStatus != filter.paymentStatus) return false;
    }
    return true;
  }).toList();
  filteredTransactions.sort((a, b) => b.date.compareTo(a.date));

  // 3. Filter Payment Events Ledger
  final Set<int> filteredTxIds = { for (var t in filteredTransactions) if (t.id != null) t.id! };
  final filteredEvents = events.where((e) {
    // Only include events belonging to transactions that survived the transaction filter
    // This ensures Reconciliation matches. (If a user searches for client "A", 
    // they shouldn't see Client "B" events in the ledger).
    if (!filteredTxIds.contains(e.transactionId)) return false;

    // Apply ledger specific filters
    if (filter.paymentFromDate != null && e.paymentDate.isBefore(filter.paymentFromDate!)) return false;
    if (filter.paymentToDate != null) {
      final toInclusive = filter.paymentToDate!.add(const Duration(days: 1));
      if (!e.paymentDate.isBefore(toInclusive)) return false;
    }
    if (filter.paymentMethod != null && filter.paymentMethod!.isNotEmpty) {
      if (!e.paymentMethod.toLowerCase().contains(filter.paymentMethod!.toLowerCase())) return false;
    }
    if (filter.paymentReference != null && filter.paymentReference!.isNotEmpty) {
      if (e.paymentReference == null) return false;
      if (!e.paymentReference!.toLowerCase().contains(filter.paymentReference!.toLowerCase())) return false;
    }
    return true;
  }).toList();
  filteredEvents.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));

  // 4. Build Transactions Sheet
  double totalTrade = 0;
  double totalOutstanding = 0;
  double totalCollected = 0;
  double legacyCash = 0;

  final List<Map<String, String>> txSheet = [];
  for (var t in filteredTransactions) {
    totalTrade += t.totalAmount;
    totalCollected += (t.amountPaid ?? 0);
    totalOutstanding += (t.outstandingAmount ?? 0);
    legacyCash += (t.legacyPaidBaseline ?? 0);

    final eventCount = eventsByTransaction[t.id!]?.length ?? 0;

    txSheet.add({
      'Txn ID': t.id?.toString() ?? '',
      'Date': _formatDate(t.date),
      'Client Name': t.customerName,
      'Operation Type': t.mode.label,
      'Grain Type': t.grainType,
      'Total Amount': t.totalAmount.toStringAsFixed(2),
      'Amount Paid': t.amountPaid?.toStringAsFixed(2) ?? '0.00',
      'Outstanding Amount': t.outstandingAmount?.toStringAsFixed(2) ?? '0.00',
      'Payment Status': t.paymentStatus?.label ?? 'Unknown',
      'Legacy Baseline': (t.legacyPaidBaseline ?? 0).toStringAsFixed(2),
      'Event Count': eventCount.toString(),
      'Transaction Note': t.transactionNote ?? '',
    });
  }

  // 5. Build Payment Ledger Sheet
  double ledgerCash = 0;
  final List<Map<String, String>> ledgerSheet = [];
  for (var e in filteredEvents) {
    ledgerCash += e.amount;
    final parentTx = transactions.firstWhere((tx) => tx.id == e.transactionId);

    ledgerSheet.add({
      'Txn ID': e.transactionId.toString(),
      'Client Name': parentTx.customerName,
      'Payment Date': _formatDate(e.paymentDate),
      'Amount': e.amount.toStringAsFixed(2),
      'Payment Method': e.paymentMethod,
      'Payment Reference': e.paymentReference ?? '',
      'Payment Note': e.paymentNote ?? '',
    });
  }

  // 6. Build Summary Sheet
  final double discrepancy = (totalCollected - (legacyCash + ledgerCash)).abs();
  final bool hasLedgerFilters = filter.paymentFromDate != null || 
                                filter.paymentToDate != null || 
                                (filter.paymentMethod != null && filter.paymentMethod!.isNotEmpty) || 
                                (filter.paymentReference != null && filter.paymentReference!.isNotEmpty);
  
  final String reconciliationStatus;
  if (hasLedgerFilters) {
    reconciliationStatus = 'FILTERED DATASET';
  } else {
    reconciliationStatus = discrepancy < 0.01 ? 'PASS' : 'FAIL';
  }

  final List<Map<String, String>> summarySheet = [
    {'Metric': 'Total Trade Value', 'Value': totalTrade.toStringAsFixed(2)},
    {'Metric': 'Total Collected', 'Value': totalCollected.toStringAsFixed(2)},
    {'Metric': 'Total Outstanding', 'Value': totalOutstanding.toStringAsFixed(2)},
    {'Metric': 'Legacy Cash Baseline', 'Value': legacyCash.toStringAsFixed(2)},
    {'Metric': 'Ledger Cash Flow', 'Value': ledgerCash.toStringAsFixed(2)},
    {'Metric': '', 'Value': ''},
    {'Metric': 'RECONCILIATION VALIDATION', 'Value': ''},
    {'Metric': 'Legacy Cash + Ledger Cash', 'Value': (legacyCash + ledgerCash).toStringAsFixed(2)},
    {'Metric': 'Equals Total Collected', 'Value': totalCollected.toStringAsFixed(2)},
    {'Metric': 'Status', 'Value': reconciliationStatus},
  ];

  return WorkbookData(
    summarySheet: summarySheet,
    transactionsSheet: txSheet,
    paymentLedgerSheet: ledgerSheet,
  );
}

String _formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

/// Provides export functionality for AgriVault transactions.
class ExportService {
  final DatabaseHelper _db = DatabaseHelper();

  /// Generates the full 3-sheet workbook data asynchronously using an Isolate.
  Future<WorkbookData> generateWorkbook(ExportFilter filter) async {
    final transactions = await _db.getTransactions();
    final events = await _db.getAllPaymentEvents();

    // Spawns a background isolate to prevent UI freezing on massive datasets.
    return await compute(_buildWorkbook, _IsolateData(transactions, events, filter));
  }

  /// Fetches transactions matching the given filter.
  /// Used by Export UI for live preview counts.
  Future<List<Transaction>> getFilteredTransactions(ExportFilter filter) async {
    final transactions = await _db.getTransactions();
    return transactions.where((t) {
      if (filter.fromDate != null && t.date.isBefore(filter.fromDate!)) return false;
      if (filter.toDate != null) {
        final toInclusive = filter.toDate!.add(const Duration(days: 1));
        if (!t.date.isBefore(toInclusive)) return false;
      }
      if (filter.clientName != null && filter.clientName!.isNotEmpty) {
        if (!t.customerName.toLowerCase().contains(filter.clientName!.toLowerCase())) return false;
      }
      if (filter.grainType != null && filter.grainType!.isNotEmpty) {
        if (t.grainType != filter.grainType) return false;
      }
      if (filter.paymentStatus != null) {
        if (t.paymentStatus != filter.paymentStatus) return false;
      }
      return true;
    }).toList();
  }

  // ── STUB: PDF Export ──────────────────────────────────────────────
  Future<void> exportToPdf(ExportFilter filter) async {
    throw UnimplementedError('PDF export is coming in the next release.');
  }

  // ── STUB: Excel Export ────────────────────────────────────────────
  Future<void> exportToExcel(ExportFilter filter) async {
    throw UnimplementedError('Excel export is coming in the next release.');
  }
}
