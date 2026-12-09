import 'dart:io';

import 'package:agrivault/models/payment_event_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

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

List<Transaction> _applyTransactionFilters(
  List<Transaction> transactions,
  ExportFilter filter,
) {
  return transactions.where((t) {
    if (filter.fromDate != null && t.date.isBefore(filter.fromDate!)) {
      return false;
    }
    if (filter.toDate != null) {
      final toInclusive = filter.toDate!.add(const Duration(days: 1));
      if (!t.date.isBefore(toInclusive)) return false;
    }
    if (filter.clientName != null && filter.clientName!.isNotEmpty) {
      if (!t.customerName
          .toLowerCase()
          .contains(filter.clientName!.toLowerCase())) {
        return false;
      }
    }
    if (filter.grainType != null && filter.grainType!.isNotEmpty) {
      if (t.grainType != filter.grainType) return false;
    }
    if (filter.paymentStatus != null) {
      if (t.paymentStatus != filter.paymentStatus) return false;
    }
    if (filter.paymentMethod != null && filter.paymentMethod!.isNotEmpty) {
      if (!t.paymentMethod
          .toLowerCase()
          .contains(filter.paymentMethod!.toLowerCase())) {
        return false;
      }
    }
    return true;
  }).toList();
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
  final filteredTransactions = _applyTransactionFilters(transactions, filter);
  filteredTransactions.sort((a, b) => b.date.compareTo(a.date));

  // 3. Filter Payment Events Ledger
  final Set<int> filteredTxIds = {
    for (var t in filteredTransactions)
      if (t.id != null) t.id!,
  };
  final filteredEvents = events.where((e) {
    if (!filteredTxIds.contains(e.transactionId)) return false;

    if (filter.paymentFromDate != null &&
        e.paymentDate.isBefore(filter.paymentFromDate!)) {
      return false;
    }
    if (filter.paymentToDate != null) {
      final toInclusive = filter.paymentToDate!.add(const Duration(days: 1));
      if (!e.paymentDate.isBefore(toInclusive)) return false;
    }
    if (filter.paymentMethod != null && filter.paymentMethod!.isNotEmpty) {
      if (!e.paymentMethod
          .toLowerCase()
          .contains(filter.paymentMethod!.toLowerCase())) {
        return false;
      }
    }
    if (filter.paymentReference != null &&
        filter.paymentReference!.isNotEmpty) {
      if (e.paymentReference == null) return false;
      if (!e.paymentReference!
          .toLowerCase()
          .contains(filter.paymentReference!.toLowerCase())) {
        return false;
      }
    }
    return true;
  }).toList();
  filteredEvents.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));

  // 4. Build Transactions Sheet
  double totalSalesTrade = 0;
  double totalPurchaseTrade = 0;
  double collectedInflow = 0;
  double paidOutflow = 0;
  double receivableOutstanding = 0;
  double payableOutstanding = 0;
  double legacyCash = 0;
  double directEntryCash = 0;

  final List<Map<String, String>> txSheet = [];
  for (var t in filteredTransactions) {
    final paid = t.amountPaid ?? 0;
    final due = t.outstandingAmount ?? 0;
    final baseline = t.legacyPaidBaseline ?? 0;
    if (t.isPurchase) {
      totalPurchaseTrade += t.totalAmount;
      paidOutflow += paid;
      payableOutstanding += due;
    } else {
      totalSalesTrade += t.totalAmount;
      collectedInflow += paid;
      receivableOutstanding += due;
    }
    legacyCash += baseline;

    final eventCount = t.id != null ? (eventsByTransaction[t.id!]?.length ?? 0) : 0;
    if (eventCount == 0 && baseline <= 0 && paid > 0) {
      directEntryCash += paid;
    }
    final opLabel = t.tradeDirection != null
        ? '${t.mode.label} (${t.tradeDirection!.label})'
        : t.mode.label;

    txSheet.add({
      'Txn ID': t.id?.toString() ?? '',
      'Date': _formatDate(t.date),
      'Client Name': t.customerName,
      'Operation Type': opLabel,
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
    final parentTx = transactions.cast<Transaction?>().firstWhere(
          (tx) => tx?.id == e.transactionId,
          orElse: () => null,
        );

    ledgerSheet.add({
      'Txn ID': e.transactionId.toString(),
      'Client Name': parentTx?.customerName ?? 'Unknown Client',
      'Payment Date': _formatDate(e.paymentDate),
      'Amount': e.amount.toStringAsFixed(2),
      'Payment Method': e.paymentMethod,
      'Payment Reference': e.paymentReference ?? '',
      'Payment Note': e.paymentNote ?? '',
    });
  }

  // 6. Build Summary Sheet
  final double totalTrade = totalSalesTrade + totalPurchaseTrade;
  final double totalSettledAll = collectedInflow + paidOutflow;
  final double accountedCollected = legacyCash + ledgerCash + directEntryCash;
  final double discrepancy = (totalSettledAll - accountedCollected).abs();
  final bool hasLedgerFilters = filter.paymentFromDate != null ||
      filter.paymentToDate != null ||
      (filter.paymentMethod != null && filter.paymentMethod!.isNotEmpty) ||
      (filter.paymentReference != null && filter.paymentReference!.isNotEmpty);

  final String reconciliationStatus;
  if (hasLedgerFilters) {
    reconciliationStatus = 'FILTERED DATASET';
  } else {
    reconciliationStatus = discrepancy < 0.01 ? 'PASS (Matched)' : 'FAIL';
  }

  final List<Map<String, String>> summarySheet = [
    {'Metric': 'Total Trade Value', 'Value': totalTrade.toStringAsFixed(2)},
    if (totalPurchaseTrade > 0.009)
      {
        'Metric': 'Sales & Cleaning Revenue (Inflow)',
        'Value': totalSalesTrade.toStringAsFixed(2),
      },
    {'Metric': 'Total Collected', 'Value': collectedInflow.toStringAsFixed(2)},
    {
      'Metric': 'Total Outstanding',
      'Value': receivableOutstanding.toStringAsFixed(2),
    },
    if (totalPurchaseTrade > 0.009) ...[
      {'Metric': '', 'Value': ''},
      {'Metric': 'PURCHASES & PAYABLES (CASH OUT)', 'Value': ''},
      {
        'Metric': 'Grain Purchases Value',
        'Value': totalPurchaseTrade.toStringAsFixed(2),
      },
      {
        'Metric': 'Cash Paid Out (Purchases)',
        'Value': paidOutflow.toStringAsFixed(2),
      },
      {
        'Metric': 'Outstanding Payable (To Pay)',
        'Value': payableOutstanding.toStringAsFixed(2),
      },
      {
        'Metric': 'Net Cash Flow (Collected - Paid Out)',
        'Value': (collectedInflow - paidOutflow).toStringAsFixed(2),
      },
    ],
    {'Metric': '', 'Value': ''},
    {'Metric': 'COLLECTION BREAKDOWN & AUDIT', 'Value': ''},
    {
      'Metric': 'Recorded Payment Ledger',
      'Value': ledgerCash.toStringAsFixed(2),
    },
    if (directEntryCash > 0.009)
      {
        'Metric': 'Direct Upfront Payments (No Ledger Row)',
        'Value': directEntryCash.toStringAsFixed(2),
      },
    if (legacyCash > 0.009)
      {
        'Metric': 'Pre-Ledger Historical Paid',
        'Value': legacyCash.toStringAsFixed(2),
      },
    {
      'Metric': 'Verified Collections Total',
      'Value': accountedCollected.toStringAsFixed(2),
    },
    {'Metric': 'Audit Cross-Check Status', 'Value': reconciliationStatus},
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

/// Sanitizes text for PDF's built-in Helvetica font so Unicode symbols
/// (such as Hindi grain names or ₹) never cause missing-glyph crashes.
String _pdfSafeText(String input) {
  var cleaned = input.replaceAll('₹', 'Rs. ');
  cleaned = cleaned.replaceAll(RegExp(r'[^\x20-\x7E]'), '');
  cleaned = cleaned.replaceAll(RegExp(r'\(\s*\)'), '').trim();
  return cleaned.replaceAll(RegExp(r'\s+'), ' ');
}

/// Provides export functionality for AgriVault transactions.
class ExportService {
  final DatabaseHelper _db = DatabaseHelper();

  /// Generates the full 3-sheet workbook data asynchronously using an Isolate.
  Future<WorkbookData> generateWorkbook(ExportFilter filter) async {
    final transactions = await _db.getTransactions();
    final events = await _db.getAllPaymentEvents();

    return await compute(
      _buildWorkbook,
      _IsolateData(transactions, events, filter),
    );
  }

  /// Generates a workbook directly from supplied transactions & events (useful for testing).
  @visibleForTesting
  static WorkbookData buildWorkbookFromLists(
    List<Transaction> transactions,
    List<PaymentEvent> events, {
    ExportFilter filter = const ExportFilter(),
  }) {
    return _buildWorkbook(_IsolateData(transactions, events, filter));
  }

  /// Fetches transactions matching the given filter.
  /// Used by Export UI for live preview counts.
  Future<List<Transaction>> getFilteredTransactions(ExportFilter filter) async {
    final transactions = await _db.getTransactions();
    return _applyTransactionFilters(transactions, filter);
  }

  /// Builds PDF document bytes from [workbook]. Exposed for unit testing.
  static Future<Uint8List> buildPdfBytes(WorkbookData workbook) async {
    final pdf = pw.Document();
    final amber = PdfColor.fromHex('#DB944B');
    final lightTint = PdfColor.fromHex('#FFF8F0');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'AgriVault Business Report',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: amber,
                  ),
                ),
                pw.Text(
                  'Generated: ${_formatDate(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Divider(color: amber, thickness: 1),
            pw.SizedBox(height: 8),
          ],
        ),
        build: (ctx) => [
          pw.Text(
            'Summary',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(color: amber),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
            oddRowDecoration: pw.BoxDecoration(color: lightTint),
            headers: const ['Metric', 'Value'],
            data: workbook.summarySheet
                .where((r) => (r['Metric'] ?? '').isNotEmpty)
                .map((r) => [
                      _pdfSafeText(r['Metric'] ?? ''),
                      _pdfSafeText(r['Value'] ?? ''),
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Transactions (${workbook.transactionsSheet.length})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (workbook.transactionsSheet.isEmpty)
            pw.Text(
              'No transactions matched the selected filters.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 8.5,
              ),
              headerDecoration: pw.BoxDecoration(color: amber),
              cellStyle: const pw.TextStyle(fontSize: 8),
              oddRowDecoration: pw.BoxDecoration(color: lightTint),
              headers: const [
                'Date',
                'Client',
                'Type',
                'Grain',
                'Total',
                'Paid',
                'Due',
                'Status',
              ],
              data: workbook.transactionsSheet
                  .map((r) => [
                        _pdfSafeText(r['Date'] ?? ''),
                        _pdfSafeText(r['Client Name'] ?? ''),
                        _pdfSafeText(r['Operation Type'] ?? ''),
                        _pdfSafeText(r['Grain Type'] ?? ''),
                        _pdfSafeText(r['Total Amount'] ?? ''),
                        _pdfSafeText(r['Amount Paid'] ?? ''),
                        _pdfSafeText(r['Outstanding Amount'] ?? ''),
                        _pdfSafeText(r['Payment Status'] ?? ''),
                      ])
                  .toList(),
            ),
          if (workbook.paymentLedgerSheet.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Payment Ledger (${workbook.paymentLedgerSheet.length})',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 8.5,
              ),
              headerDecoration: pw.BoxDecoration(color: amber),
              cellStyle: const pw.TextStyle(fontSize: 8),
              oddRowDecoration: pw.BoxDecoration(color: lightTint),
              headers: const [
                'Txn ID',
                'Client',
                'Payment Date',
                'Amount',
                'Method',
                'Reference',
              ],
              data: workbook.paymentLedgerSheet
                  .map((r) => [
                        _pdfSafeText(r['Txn ID'] ?? ''),
                        _pdfSafeText(r['Client Name'] ?? ''),
                        _pdfSafeText(r['Payment Date'] ?? ''),
                        _pdfSafeText(r['Amount'] ?? ''),
                        _pdfSafeText(r['Payment Method'] ?? ''),
                        _pdfSafeText(r['Payment Reference'] ?? ''),
                      ])
                  .toList(),
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  /// Builds `.xlsx` bytes from [workbook]. Exposed for unit testing.
  static Uint8List buildExcelBytes(WorkbookData workbook) {
    final excel = Excel.createExcel();
    const summaryName = 'Summary';
    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != summaryName) {
      excel.rename(defaultSheet, summaryName);
    }

    void writeSheet(String name, List<Map<String, String>> rows) {
      final sheet = excel[name];
      if (rows.isEmpty) return;
      final headers = rows.first.keys.toList();
      sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
      for (final row in rows) {
        sheet.appendRow(
          headers.map((h) => TextCellValue(row[h] ?? '')).toList(),
        );
      }
    }

    writeSheet(summaryName, workbook.summarySheet);
    writeSheet('Transactions', workbook.transactionsSheet);
    writeSheet('Payment Ledger', workbook.paymentLedgerSheet);

    final bytes = excel.save();
    return Uint8List.fromList(bytes ?? <int>[]);
  }

  Future<File> exportToPdf(ExportFilter filter) async {
    final workbook = await generateWorkbook(filter);
    final bytes = await buildPdfBytes(workbook);
    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/agrivault_report_$ts.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<File> exportToExcel(ExportFilter filter) async {
    final workbook = await generateWorkbook(filter);
    final bytes = buildExcelBytes(workbook);
    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/agrivault_report_$ts.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
