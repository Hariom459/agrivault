import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/payment_event_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/pages/history_page.dart';
import 'package:agrivault/pages/party_directory_page.dart';
import 'package:agrivault/services/customer_intelligence_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/services/export_service.dart';
import 'package:agrivault/services/market_insights_service.dart';
import 'package:agrivault/services/sync_service.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/grain_refresh_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Business model labels', () {
    test('transaction modes have stable labels and storage values', () {
      expect(TransactionMode.grainTrade.label, 'Grain Purchase/Sale');
      expect(TransactionMode.grainTrade.storageValue, 'grain_trade');
      expect(TransactionMode.cleaningPackaging.label, 'Cleaning & Packaging');
      expect(
        transactionModeFromStorage('cleaning_packaging'),
        TransactionMode.cleaningPackaging,
      );
    });

    test('party types have stable labels and storage values', () {
      expect(PartyType.farmer.label, 'Farmer');
      expect(PartyType.farmer.storageValue, 'farmer');
      expect(partyTypeFromStorage('dalal'), PartyType.dalal);
      expect(partyTypeFromStorage(null), PartyType.customer);
    });

    test('transaction JSON round-trip preserves transactionNote and payment fields', () {
      final now = DateTime(2026, 5, 1, 10, 30);
      final tx = Transaction(
        id: 42,
        partyId: 7,
        mode: TransactionMode.grainTrade,
        customerName: 'R.K. Traders 2',
        grainType: 'Wheat (गेहूँ)',
        quantity: 12.5,
        paymentMethod: 'Credit',
        totalAmount: 15000.0,
        date: now,
        paymentStatus: PaymentStatus.pending,
        amountPaid: 0.0,
        outstandingAmount: 15000.0,
        transactionNote: 'Settled via mandi broker',
      );

      final roundTripped = Transaction.fromJsonMap(tx.toJsonMap());
      expect(roundTripped.customerName, 'R.K. Traders 2');
      expect(roundTripped.quantity, 12.5);
      expect(roundTripped.transactionNote, 'Settled via mandi broker');
      expect(roundTripped.paymentStatus, PaymentStatus.pending);
      expect(roundTripped.outstandingAmount, 15000.0);
    });
  });

  group('GrainRefreshLoader', () {
    testWidgets('renders custom painter and message inside overlay',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GrainRefreshOverlay(
              visible: true,
              message: 'Updating records...',
            ),
          ),
        ),
      );

      expect(find.byType(GrainRefreshLoader), findsOneWidget);
      expect(find.text('Updating records...'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);

      // Advance animation frames cleanly
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      // Hide overlay
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GrainRefreshOverlay(
              visible: false,
              message: 'Updating records...',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
    });
  });

  group('Customer intelligence reasons', () {
    test('explains low-volume Attention Needed without blaming payment discipline', () {
      final service = CustomerIntelligenceService();
      final now = DateTime(2026, 12, 1);
      final score = service.computeHealthScore([
        Transaction(
          customerName: 'New Farmer',
          grainType: 'Wheat (गेहूँ)',
          quantity: 10,
          paymentMethod: 'Cash',
          totalAmount: 25000,
          date: now,
          paymentStatus: PaymentStatus.paid,
          amountPaid: 25000,
          outstandingAmount: 0,
        ),
      ], now: now);

      expect(score.healthStatus, 'Attention Needed');
      expect(score.paymentDisciplinePoints, 40);
      expect(score.statusReason, contains('Payments are on track'));
      expect(score.statusReason, contains('low order frequency'));
    });

    test('explains unpaid balance when outstanding pulls score down', () {
      final service = CustomerIntelligenceService();
      final now = DateTime(2026, 12, 1);
      final score = service.computeHealthScore([
        Transaction(
          customerName: 'Credit Trader',
          grainType: 'Bajra (बाजरा)',
          quantity: 50,
          paymentMethod: 'Credit',
          totalAmount: 145000,
          date: now.subtract(const Duration(days: 10)),
          paymentStatus: PaymentStatus.pending,
          amountPaid: 0,
          outstandingAmount: 145000,
        ),
      ], now: now);

      expect(score.statusReason, contains('remains unpaid'));
      expect(score.topRiskFactors.first, isNot('No significant risk factors'));
    });
  });

  group('Market insights outlook and reference data', () {
    test('detects drought watch, moisture watch, and favorable boom accurately', () {
      final drought = OpenMeteoMarketInsightsService.evaluateHarvestOutlook(
        currentTempC: 37.5,
        soilMoisture: 0.08,
        totalRain7dMm: 1.5,
        maxTemp7dC: 39.0,
      );
      expect(drought.level, HarvestOutlookLevel.droughtWatch);

      final moisture = OpenMeteoMarketInsightsService.evaluateHarvestOutlook(
        currentTempC: 27.0,
        soilMoisture: 0.42,
        totalRain7dMm: 85.0,
        maxTemp7dC: 30.0,
      );
      expect(moisture.level, HarvestOutlookLevel.moistureWatch);

      final boom = OpenMeteoMarketInsightsService.evaluateHarvestOutlook(
        currentTempC: 28.0,
        soilMoisture: 0.25,
        totalRain7dMm: 18.0,
        maxTemp7dC: 31.0,
      );
      expect(boom.level, HarvestOutlookLevel.boom);
    });

    test('includes MSP rates, EXIM policies, and government schemes', () {
      expect(OpenMeteoMarketInsightsService.indiaMspRates.length, greaterThanOrEqualTo(6));
      expect(OpenMeteoMarketInsightsService.indiaTradePolicies, isNotEmpty);
      expect(OpenMeteoMarketInsightsService.indiaSchemes, isNotEmpty);
    });
  });

  group('Unified party ledger segmentation', () {
    test('Party.fromMap reads grain trade and cleaning work capability flags', () {
      final now = DateTime(2026, 12, 1).toIso8601String();
      final party = Party.fromMap({
        'id': 1,
        'name': 'ABC',
        'normalizedName': 'abc',
        'partyType': 'farmer',
        'createdAt': now,
        'lastSeenAt': now,
        'transactionCount': 3,
        'totalAmount': 42000.0,
        'hasGrainTrade': 1,
        'hasCleaningWork': 1,
      });

      expect(party.hasGrainTrade, isTrue);
      expect(party.hasCleaningWork, isTrue);
      expect(party.transactionCount, 3);
    });

    test('filterLedgerTransactions separates Grain Trade and Cleaning Work for the same party', () {
      final now = DateTime(2026, 12, 1);
      final list = [
        Transaction(
          customerName: 'ABC',
          grainType: 'Wheat (गेहूँ)',
          quantity: 10,
          paymentMethod: 'Cash',
          totalAmount: 2000,
          date: now.subtract(const Duration(days: 60)),
          mode: TransactionMode.cleaningPackaging,
        ),
        Transaction(
          customerName: 'ABC',
          grainType: 'Wheat (गेहूँ)',
          quantity: 25,
          paymentMethod: 'Online',
          totalAmount: 65000,
          date: now,
          mode: TransactionMode.grainTrade,
        ),
      ];

      expect(filterLedgerTransactions(list, LedgerSegment.all).length, 2);
      final tradeOnly = filterLedgerTransactions(list, LedgerSegment.grainTrade);
      expect(tradeOnly.length, 1);
      expect(tradeOnly.first.totalAmount, 65000);

      final cleaningOnly =
          filterLedgerTransactions(list, LedgerSegment.cleaningWork);
      expect(cleaningOnly.length, 1);
      expect(cleaningOnly.first.totalAmount, 2000);
    });
  });

  group('Trade direction, export generators, and localization', () {
    test('TradeDirection round-trips in Transaction JSON', () {
      final tx = Transaction(
        mode: TransactionMode.grainTrade,
        tradeDirection: TradeDirection.purchase,
        customerName: 'Kisan Mandi',
        grainType: 'Mustard',
        quantity: 20,
        paymentMethod: 'Online',
        totalAmount: 120000,
        date: DateTime(2026, 12, 5),
      );
      final roundTripped = Transaction.fromJsonMap(tx.toJsonMap());
      expect(roundTripped.tradeDirection, TradeDirection.purchase);
      expect(roundTripped.grainType, 'Mustard');
    });

    test('ExportService generates valid PDF and Excel bytes with Unicode input', () async {
      final workbook = WorkbookData(
        summarySheet: [
          {'Metric': 'Total Trade Value', 'Value': '50000.00'},
          {'Metric': 'Status', 'Value': 'PASS'},
        ],
        transactionsSheet: [
          {
            'Txn ID': '1',
            'Date': '09/12/2026',
            'Client Name': 'ABC',
            'Operation Type': 'Grain Purchase/Sale (Sale)',
            'Grain Type': 'Wheat (गेहूँ)',
            'Total Amount': '50000.00',
            'Amount Paid': '50000.00',
            'Outstanding Amount': '0.00',
            'Payment Status': 'Paid',
          },
        ],
        paymentLedgerSheet: [
          {
            'Txn ID': '1',
            'Client Name': 'ABC',
            'Payment Date': '09/12/2026',
            'Amount': '50000.00',
            'Payment Method': 'Cash',
            'Payment Reference': '',
          },
        ],
      );

      final pdfBytes = await ExportService.buildPdfBytes(workbook);
      expect(pdfBytes.length, greaterThan(200));
      // PDF files start with %PDF
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');

      final xlsxBytes = ExportService.buildExcelBytes(workbook);
      expect(xlsxBytes.length, greaterThan(200));
      // XLSX files are ZIP archives starting with PK
      expect(String.fromCharCodes(xlsxBytes.take(2)), 'PK');
    });

    test('AppStrings switches between English and Hindi', () {
      const en = AppStrings(isHindi: false);
      const hi = AppStrings(isHindi: true);
      expect(en.navHome, 'Home');
      expect(hi.navHome, 'होम');
      expect(en.grainTradeTitle, isNot(hi.grainTradeTitle));
    });

    testWidgets('EditPartyContactDialog accepts input and saves without controller disposal errors',
        (tester) async {
      String? savedPhone;
      String? savedAddress;
      String? savedNotes;
      final now = DateTime(2026, 12, 1);
      final party = Party(
        id: 1,
        name: 'ABC',
        normalizedName: 'abc',
        type: PartyType.customer,
        createdAt: now,
        lastSeenAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDialog<bool>(
                    context: context,
                    builder: (_) => EditPartyContactDialog(
                      party: party,
                      onSave: (p, a, n) async {
                        savedPhone = p;
                        savedAddress = a;
                        savedNotes = n;
                      },
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(3));

      await tester.enterText(fields.at(0), '9876543210');
      await tester.enterText(fields.at(1), 'Nagpur Mandi');
      await tester.enterText(fields.at(2), 'Regular buyer');
      await tester.tap(find.text('Save Details'));
      await tester.pumpAndSettle();

      expect(savedPhone, '9876543210');
      expect(savedAddress, 'Nagpur Mandi');
      expect(savedNotes, 'Regular buyer');
      expect(find.byType(EditPartyContactDialog), findsNothing);
    });

    test('applyHistoryFilters filters by grain type, work type, sale/purchase, and status', () {
      final d1 = DateTime(2026, 12, 1);
      final d2 = DateTime(2026, 12, 5);
      final sample = [
        Transaction(
          customerName: 'A',
          grainType: 'Wheat (गेहूँ)',
          quantity: 10,
          paymentMethod: 'Cash',
          totalAmount: 25000,
          date: d1,
          mode: TransactionMode.grainTrade,
          tradeDirection: TradeDirection.sale,
          paymentStatus: PaymentStatus.paid,
        ),
        Transaction(
          customerName: 'B',
          grainType: 'Wheat (गेहूँ)',
          quantity: 15,
          paymentMethod: 'Credit',
          totalAmount: 38000,
          date: d2,
          mode: TransactionMode.grainTrade,
          tradeDirection: TradeDirection.purchase,
          paymentStatus: PaymentStatus.pending,
        ),
        Transaction(
          customerName: 'C',
          grainType: 'Pearl Millet (बाजरा)',
          quantity: 8,
          paymentMethod: 'Cash',
          totalAmount: 1600,
          date: d2,
          mode: TransactionMode.cleaningPackaging,
          paymentStatus: PaymentStatus.paid,
        ),
      ];

      expect(
        applyHistoryFilters(
          sample,
          const HistoryFilterOptions(mode: TransactionMode.cleaningPackaging),
        ).map((t) => t.customerName),
        ['C'],
      );

      expect(
        applyHistoryFilters(
          sample,
          const HistoryFilterOptions(tradeDirection: TradeDirection.purchase),
        ).map((t) => t.customerName),
        ['B'],
      );

      expect(
        applyHistoryFilters(
          sample,
          const HistoryFilterOptions(
            grainType: 'Wheat (गेहूँ)',
            tradeDirection: TradeDirection.sale,
          ),
        ).map((t) => t.customerName),
        ['A'],
      );

      expect(
        applyHistoryFilters(
          sample,
          const HistoryFilterOptions(paymentStatus: PaymentStatus.pending),
        ).map((t) => t.customerName),
        ['B'],
      );
    });
  });

  group('Per-account DB isolation and offline-first SyncService', () {
    test('dbNameForUid isolates databases per user UID', () {
      expect(DatabaseHelper.dbNameForUid('uid_user_1'), 'agrivault_uid_user_1.db');
      expect(DatabaseHelper.dbNameForUid('uid_user_2'), 'agrivault_uid_user_2.db');
      expect(DatabaseHelper.dbNameForUid('uid_user_1'),
          isNot(DatabaseHelper.dbNameForUid('uid_user_2')));
      expect(DatabaseHelper.dbNameForUid(null), 'agrivault_guest.db');
      expect(DatabaseHelper.dbNameForUid(''), 'agrivault_guest.db');
    });

    test('SyncService saves locally, auto-syncs online, and recovers after offline failure', () async {
      final adapter = _FakeSyncAdapter(uid: 'user_A');
      final sync = SyncService.forTesting(
        adapter,
        debounceDuration: const Duration(milliseconds: 20),
      );

      // Simulate offline failure on first mutation
      adapter.failUpload = true;
      sync.markDirtyAndScheduleSync();
      expect(sync.state, SyncState.savedLocally);

      await Future.delayed(const Duration(milliseconds: 60));
      expect(sync.state, SyncState.savedLocally);
      expect(sync.lastError, 'Waiting for network');
      expect(adapter.metadata['syncPending'], '1');

      // Back online -> retry succeeds
      adapter.failUpload = false;
      await sync.retryPendingSyncIfNeeded();
      expect(sync.state, SyncState.synced);
      expect(adapter.metadata['syncPending'], '0');
      expect(adapter.uploadCount, 1);

      // Sign out resets state
      sync.resetOnSignOut();
      expect(sync.state, SyncState.idle);
      sync.dispose();
    });

    test('SyncService auto-restores cloud data on login when local DB is empty', () async {
      final adapter = _FakeSyncAdapter(
        uid: 'user_B',
        localCount: 0,
        cloudExists: true,
      );
      final sync = SyncService.forTesting(adapter);

      final restored = await sync.initializeForCurrentUser();
      expect(restored, isTrue);
      expect(adapter.restoreCount, 1);
      expect(sync.state, SyncState.synced);
      sync.dispose();
    });

    test('ExportService reconciles upfront Cash, ledger settlements, and legacy baselines cleanly', () {
      final d = DateTime(2026, 12, 8);
      final transactions = [
        // Upfront cash order with no separate ledger event
        Transaction(
          id: 1,
          customerName: 'Ramesh',
          grainType: 'Wheat',
          quantity: 10,
          paymentMethod: 'Cash',
          totalAmount: 25000,
          date: d,
          paymentStatus: PaymentStatus.paid,
          amountPaid: 25000,
          outstandingAmount: 0,
        ),
        // Credit order partially settled via a ledger payment event
        Transaction(
          id: 2,
          customerName: 'Suresh',
          grainType: 'Bajra',
          quantity: 10,
          paymentMethod: 'Credit',
          totalAmount: 20000,
          date: d,
          paymentStatus: PaymentStatus.partiallyPaid,
          amountPaid: 8000,
          outstandingAmount: 12000,
        ),
        // Pre-ledger historical transaction
        Transaction(
          id: 3,
          customerName: 'Mahesh',
          grainType: 'Maize',
          quantity: 5,
          paymentMethod: 'Cash',
          totalAmount: 10000,
          date: d,
          paymentStatus: PaymentStatus.paid,
          amountPaid: 10000,
          outstandingAmount: 0,
          legacyPaidBaseline: 10000,
        ),
      ];
      final events = [
        PaymentEvent(
          id: 10,
          transactionId: 2,
          amount: 8000,
          paymentMethod: 'Online',
          paymentReference: 'UTR12345',
          paymentDate: d,
          createdAt: d,
        ),
      ];

      final workbook = ExportService.buildWorkbookFromLists(transactions, events);
      final metrics = {
        for (final row in workbook.summarySheet) row['Metric'] ?? '': row['Value'] ?? ''
      };

      expect(metrics['Total Trade Value'], '55000.00');
      expect(metrics['Total Collected'], '43000.00');
      expect(metrics['Total Outstanding'], '12000.00');
      expect(metrics['Recorded Payment Ledger'], '8000.00');
      expect(metrics['Direct Upfront Payments (No Ledger Row)'], '25000.00');
      expect(metrics['Pre-Ledger Historical Paid'], '10000.00');
      expect(metrics['Verified Collections Total'], '43000.00');
      expect(metrics['Audit Cross-Check Status'], 'PASS (Matched)');
    });

    test('ExportService separates Grain Purchase cash-out & payables from Sales collections', () {
      final d = DateTime(2026, 12, 9);
      final saleTx = Transaction(
        id: 1,
        mode: TransactionMode.grainTrade,
        tradeDirection: TradeDirection.sale,
        customerName: 'Buyer A',
        grainType: 'Wheat',
        quantity: 10,
        paymentMethod: 'Cash',
        totalAmount: 50000,
        date: d,
        paymentStatus: PaymentStatus.paid,
        amountPaid: 50000,
        outstandingAmount: 0,
      );
      final purchasePaidTx = Transaction(
        id: 2,
        mode: TransactionMode.grainTrade,
        tradeDirection: TradeDirection.purchase,
        customerName: 'Farmer B',
        grainType: 'Wheat',
        quantity: 8,
        paymentMethod: 'Cash',
        totalAmount: 30000,
        date: d,
        paymentStatus: PaymentStatus.paid,
        amountPaid: 30000,
        outstandingAmount: 0,
      );
      final purchaseCreditTx = Transaction(
        id: 3,
        mode: TransactionMode.grainTrade,
        tradeDirection: TradeDirection.purchase,
        customerName: 'Farmer C',
        grainType: 'Bajra',
        quantity: 5,
        paymentMethod: 'Credit',
        totalAmount: 15000,
        date: d,
        paymentStatus: PaymentStatus.pending,
        amountPaid: 0,
        outstandingAmount: 15000,
      );

      expect(saleTx.isPurchase, isFalse);
      expect(saleTx.isSaleOrService, isTrue);
      expect(purchasePaidTx.isPurchase, isTrue);
      expect(purchasePaidTx.isSaleOrService, isFalse);

      final workbook = ExportService.buildWorkbookFromLists(
        [saleTx, purchasePaidTx, purchaseCreditTx],
        [
          PaymentEvent(
            id: 1,
            transactionId: 1,
            amount: 50000,
            paymentMethod: 'Cash',
            paymentDate: d,
            createdAt: d,
          ),
          PaymentEvent(
            id: 2,
            transactionId: 2,
            amount: 30000,
            paymentMethod: 'Cash',
            paymentDate: d,
            createdAt: d,
          ),
        ],
      );

      final metrics = {
        for (final row in workbook.summarySheet) row['Metric'] ?? '': row['Value'] ?? ''
      };

      expect(metrics['Total Trade Value'], '95000.00');
      expect(metrics['Sales & Cleaning Revenue (Inflow)'], '50000.00');
      expect(metrics['Total Collected'], '50000.00');
      expect(metrics['Total Outstanding'], '0.00');
      expect(metrics['Grain Purchases Value'], '45000.00');
      expect(metrics['Cash Paid Out (Purchases)'], '30000.00');
      expect(metrics['Outstanding Payable (To Pay)'], '15000.00');
      expect(metrics['Net Cash Flow (Collected - Paid Out)'], '20000.00');
      expect(metrics['Audit Cross-Check Status'], 'PASS (Matched)');
    });

    test('AppStrings translates TradeDirection, forms, filters, analytics, and backup into Hindi', () {
      const hi = AppStrings(isHindi: true);
      expect(hi.tradeDirectionLabel(TradeDirection.purchase), 'खरीद');
      expect(hi.tradeDirectionLabel(TradeDirection.sale), 'बिक्री');
      expect(hi.supplierFarmerLabel, isNotEmpty);
      expect(hi.filterTitle, isNotEmpty);
      expect(hi.businessViewTitle, isNotEmpty);
      expect(hi.backupNowBtn, isNotEmpty);
      expect(hi.exportPdfBtn, isNotEmpty);
      expect(hi.outstandingPaymentsTitle, isNotEmpty);
    });
  });
}

class _FakeSyncAdapter implements SyncAdapter {
  _FakeSyncAdapter({
    required this.uid,
    this.localCount = 1,
    this.cloudExists = false,
  });

  final String? uid;
  int localCount;
  bool cloudExists;
  bool failUpload = false;
  int uploadCount = 0;
  int restoreCount = 0;
  final Map<String, String> metadata = {};

  @override
  String? get currentUid => uid;

  @override
  Future<String?> getMetadata(String key) async => metadata[key];

  @override
  Future<void> setMetadata(String key, String value) async {
    metadata[key] = value;
  }

  @override
  Future<int> getTransactionCount() async => localCount;

  @override
  Future<void> uploadToCloud() async {
    if (failUpload) throw Exception('Offline');
    uploadCount++;
  }

  @override
  Future<bool> hasCloudBackup() async => cloudExists;

  @override
  Future<void> restoreFromCloud() async {
    restoreCount++;
    localCount = 3;
  }
}
