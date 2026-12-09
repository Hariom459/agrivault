import 'dart:io';

import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/payment_event_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;
  static String? _activeDbName;
  static Future<Database>? _openingDb;
  static String? _openingDbName;

  /// Optional callback invoked after any local business data mutation.
  /// Wired by [SyncService] to queue automatic background cloud sync.
  static VoidCallback? onLocalMutation;

  /// Returns an isolated SQLite filename for [uid].
  static String dbNameForUid(String? uid) {
    if (uid == null || uid.trim().isEmpty) {
      return 'agrivault_guest.db';
    }
    final sanitized = uid.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 'agrivault_$sanitized.db';
  }

  User? _safeCurrentUser() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<Database> get database async {
    final user = _safeCurrentUser();
    final targetDbName = dbNameForUid(user?.uid);

    if (_database != null && _activeDbName == targetDbName) {
      return _database!;
    }

    if (_openingDb != null && _openingDbName == targetDbName) {
      return _openingDb!;
    }

    // Serialize open/switch to prevent concurrent openDatabase races
    if (_openingDb != null) {
      await _openingDb;
    }

    if (_database != null && _activeDbName == targetDbName) {
      return _database!;
    }

    final future = _switchAndOpenDb(targetDbName, userEmail: user?.email);
    _openingDb = future;
    _openingDbName = targetDbName;
    try {
      return await future;
    } finally {
      if (identical(_openingDb, future)) {
        _openingDb = null;
        _openingDbName = null;
      }
    }
  }

  Future<Database> _switchAndOpenDb(
    String targetDbName, {
    String? userEmail,
  }) async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      _activeDbName = null;
    }

    final opened = await _initDB(targetDbName, userEmail: userEmail);
    _database = opened;
    _activeDbName = targetDbName;
    return opened;
  }

  /// Closes the active database connection (e.g. on sign-out so the next
  /// account opens its own isolated database file).
  Future<void> closeDatabase() async {
    if (_openingDb != null) {
      try {
        await _openingDb;
      } catch (_) {}
    }
    if (_database != null) {
      await _database!.close();
      _database = null;
      _activeDbName = null;
    }
  }

  Future<Database> _initDB(String dbName, {String? userEmail}) async {
    final dbDir = await getDatabasesPath();
    final path = join(dbDir, dbName);

    if (dbName != 'agrivault_guest.db') {
      await _migrateLegacyDbIfOwner(dbDir, path, userEmail);
    }

    return await openDatabase(
      path,
      version: 12,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Safely migrates the old shared `agrivault.db` into the owner's per-user
  /// database file once, only when the legacy `users` table matches [userEmail]
  /// (or has no registered users yet). Prevents another account on the same
  /// device from inheriting someone else's data.
  Future<void> _migrateLegacyDbIfOwner(
    String dbDir,
    String targetPath,
    String? userEmail,
  ) async {
    try {
      if (File(targetPath).existsSync()) return;
      final legacyPath = join(dbDir, 'agrivault.db');
      final legacyFile = File(legacyPath);
      if (!legacyFile.existsSync()) return;

      bool shouldMigrate = false;
      Database? legacyDb;
      try {
        legacyDb = await openReadOnlyDatabase(legacyPath);
        final users = await legacyDb.query('users', columns: ['email']);
        if (users.isEmpty) {
          final txCount = Sqflite.firstIntValue(
                await legacyDb.rawQuery('SELECT COUNT(*) FROM transactions'),
              ) ??
              0;
          shouldMigrate = txCount > 0;
        } else if (userEmail != null && userEmail.trim().isNotEmpty) {
          final normalized = userEmail.trim().toLowerCase();
          shouldMigrate = users.any(
            (u) =>
                (u['email'] as String?)?.trim().toLowerCase() == normalized,
          );
        }
      } finally {
        await legacyDb?.close();
      }

      if (shouldMigrate) {
        await legacyFile.copy(targetPath);
        final migratedMarker = File(join(dbDir, 'agrivault.db.migrated'));
        if (!migratedMarker.existsSync()) {
          await legacyFile.rename(migratedMarker.path);
        }
      }
    } catch (e) {
      debugPrint('Legacy DB migration skipped: $e');
    }
  }

  void _notifyLocalMutation() {
    onLocalMutation?.call();
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // ── Schema Creation (fresh install) ───────────────────────────────
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        name TEXT,
        companyName TEXT,
        profileImagePath TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        partyId INTEGER,
        operationType TEXT NOT NULL DEFAULT 'general',
        tradeDirection TEXT,
        customerName TEXT NOT NULL,
        grainType TEXT NOT NULL,
        quantity REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        date TEXT NOT NULL,
        labourQty REAL,
        labourAmt REAL,
        ppBags INTEGER,
        ppAmt INTEGER,
        medBalls INTEGER,
        medAmt INTEGER,
        userName TEXT,
        companyName TEXT,
        userProfileImagePath TEXT,
        chargesPerQuintal REAL,
        paymentStatus TEXT,
        amountPaid REAL,
        outstandingAmount REAL,
        legacyPaidBaseline REAL DEFAULT 0,
        paymentReceivedDate TEXT,
        paymentNotes TEXT,
        transactionNote TEXT,
        createdAt TEXT,
        updatedAt TEXT,
        paymentReceivedAt TEXT
      )
    ''');

    await _createPartyTable(db);
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transactions_partyId ON transactions(partyId)',
    );
    await _createMetadataTable(db);
    await _createPaymentEventsTable(db);
  }

  Future<void> _createPaymentEventsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS payment_events(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transactionId INTEGER NOT NULL,
        amount REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        paymentReference TEXT,
        paymentNote TEXT,
        paymentDate TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (transactionId) REFERENCES transactions (id) ON DELETE CASCADE
      )
    ''');
    
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_payment_events_transactionId
      ON payment_events(transactionId);
    ''');
  }

  Future<void> _createPartyTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS parties(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        normalizedName TEXT NOT NULL,
        partyType TEXT NOT NULL DEFAULT 'customer',
        phone TEXT,
        address TEXT,
        notes TEXT,
        createdAt TEXT NOT NULL,
        lastSeenAt TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_parties_normalized ON parties(normalizedName)',
    );
  }

  /// Lightweight key-value metadata table for backup tracking and version management.
  Future<void> _createMetadataTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_metadata (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT
      )
    ''');
    // Seed initial values
    await db.execute(
      "INSERT OR IGNORE INTO app_metadata (key, value) VALUES ('schemaVersion', '12')",
    );
    await db.execute(
      "INSERT OR IGNORE INTO app_metadata (key, value) VALUES ('lastBackupDate', NULL)",
    );
    await db.execute(
      "INSERT OR IGNORE INTO app_metadata (key, value) VALUES ('backupVersion', '1')",
    );
  }

  Future<void> _addColumnIfNotExists(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final exists = columns.any((col) => col['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  // ── Schema Migrations ─────────────────────────────────────────────
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // v1 → v2 migration (legacy placeholder)
    }
    if (oldVersion < 3) {
      // v2 → v3 migration (legacy placeholder)
    }
    if (oldVersion < 4) {
      await _addColumnIfNotExists(
          db, 'transactions', 'chargesPerQuintal', 'INTEGER');
    }
    if (oldVersion < 5) {
      await _addColumnIfNotExists(
          db, 'transactions', 'operationType', "TEXT NOT NULL DEFAULT 'general'");
    }
    if (oldVersion < 6) {
      await _createPartyTable(db);
      await _addColumnIfNotExists(db, 'transactions', 'partyId', 'INTEGER');
      await _backfillPartiesFromTransactions(db);
    }
    if (oldVersion < 7) {
      // ── R1: paymentStatus has NO DEFAULT — historical records remain NULL ──
      // This preserves financial accuracy. Only new transactions get explicit status.
      await _addColumnIfNotExists(db, 'transactions', 'paymentStatus', 'TEXT');

      // ── R2: Partial payment tracking — stored explicitly for query performance ──
      await _addColumnIfNotExists(db, 'transactions', 'amountPaid', 'REAL');
      await _addColumnIfNotExists(db, 'transactions', 'outstandingAmount', 'REAL');

      // Payment metadata
      await _addColumnIfNotExists(
          db, 'transactions', 'paymentReceivedDate', 'TEXT');
      await _addColumnIfNotExists(db, 'transactions', 'paymentNotes', 'TEXT');

      // ── Section 4: Audit trail ──
      await _addColumnIfNotExists(db, 'transactions', 'createdAt', 'TEXT');
      await _addColumnIfNotExists(db, 'transactions', 'updatedAt', 'TEXT');
      await _addColumnIfNotExists(
          db, 'transactions', 'paymentReceivedAt', 'TEXT');

      // Safe backfill: use existing 'date' as proxy for audit timestamps only.
      // paymentStatus, amountPaid, outstandingAmount remain NULL — no financial assumption.
      await db.execute(
        "UPDATE transactions SET createdAt = date WHERE createdAt IS NULL",
      );
      await db.execute(
        "UPDATE transactions SET updatedAt = date WHERE updatedAt IS NULL",
      );

      // ── R3: app_metadata table for backup tracking ──
      await _createMetadataTable(db);

      // Update schema version in metadata
      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '7')",
      );
    }
    if (oldVersion < 8) {
      await _createPaymentEventsTable(db);

      await _addColumnIfNotExists(db, 'transactions', 'transactionNote', 'TEXT');

      // Safely copy existing general notes into the new dedicated transactionNote column
      await db.execute(
        'UPDATE transactions SET transactionNote = paymentNotes WHERE transactionNote IS NULL',
      );

      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '8')",
      );
    }
    if (oldVersion < 9) {
      // ── Phase 2B.5: Legacy Payment Baseline Fix ──
      // This column bridges the gap between historical payments and the event ledger.
      await _addColumnIfNotExists(
          db, 'transactions', 'legacyPaidBaseline', 'REAL DEFAULT 0');

      // Migration: For every transaction that existed BEFORE the payment event system,
      // its current amountPaid becomes its legacy baseline.
      await db.execute('''
        UPDATE transactions 
        SET legacyPaidBaseline = amountPaid 
        WHERE amountPaid IS NOT NULL AND (legacyPaidBaseline IS NULL OR legacyPaidBaseline = 0)
      ''');

      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '9')",
      );
    }
    if (oldVersion < 10) {
      // Unify parties by normalizedName so a single person appears once
      // across both Grain Trade and Cleaning Work.
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_partyId ON transactions(partyId)',
      );
      await _mergeDuplicatePartiesByName(db);
      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '10')",
      );
    }
    if (oldVersion < 11) {
      await _addColumnIfNotExists(db, 'transactions', 'tradeDirection', 'TEXT');
      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '11')",
      );
    }
    if (oldVersion < 12) {
      await _backfillUpfrontPaymentEvents(db);
      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '12')",
      );
    }
  }

  Future<void> backfillUpfrontPaymentEvents() async {
    final db = await database;
    await _backfillUpfrontPaymentEvents(db);
  }

  Future<void> _backfillUpfrontPaymentEvents(Database db) async {
    final rows = await db.rawQuery('''
      SELECT t.*
      FROM transactions t
      WHERE t.amountPaid IS NOT NULL
        AND t.amountPaid > 0
        AND (t.legacyPaidBaseline IS NULL OR t.legacyPaidBaseline = 0)
        AND NOT EXISTS (
          SELECT 1 FROM payment_events e WHERE e.transactionId = t.id
        )
    ''');
    for (final row in rows) {
      final txId = row['id'] as int?;
      final paid = (row['amountPaid'] as num?)?.toDouble() ?? 0.0;
      if (txId == null || paid <= 0) continue;
      final dateStr = (row['paymentReceivedDate'] as String?) ??
          (row['date'] as String?) ??
          DateTime.now().toIso8601String();
      final createdStr = (row['createdAt'] as String?) ?? dateStr;
      await _insertUpfrontPaymentEvent(
        db,
        transactionId: txId,
        amount: paid,
        paymentMethod: (row['paymentMethod'] as String?) ?? 'Cash',
        paymentDate: dateStr,
        createdAt: createdStr,
      );
    }
  }

  Future<void> _insertUpfrontPaymentEvent(
    Database db, {
    required int transactionId,
    required double amount,
    required String paymentMethod,
    required String paymentDate,
    required String createdAt,
  }) async {
    await db.insert(
      'payment_events',
      {
        'transactionId': transactionId,
        'amount': amount,
        'paymentMethod': paymentMethod,
        'paymentReference': null,
        'paymentNote': 'Upfront payment at entry',
        'paymentDate': paymentDate,
        'createdAt': createdAt,
      },
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
  }

  Future<void> mergeDuplicateParties() async {
    final db = await database;
    await _mergeDuplicatePartiesByName(db);
  }

  Future<void> _mergeDuplicatePartiesByName(Database db) async {
    final rows = await db.query('parties', orderBy: 'createdAt ASC, id ASC');
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final row in rows) {
      final key = (row['normalizedName'] as String?) ?? '';
      if (key.isEmpty) continue;
      grouped.putIfAbsent(key, () => []).add(row);
    }

    for (final group in grouped.values) {
      if (group.length <= 1) continue;
      final primary = group.first;
      final primaryId = primary['id'] as int;

      String? phone = primary['phone'] as String?;
      String? address = primary['address'] as String?;
      String? notes = primary['notes'] as String?;
      String lastSeenAt = primary['lastSeenAt'] as String;
      String latestName = primary['name'] as String;

      final duplicateIds = <int>[];
      for (var i = 1; i < group.length; i++) {
        final dup = group[i];
        final dupId = dup['id'] as int;
        duplicateIds.add(dupId);

        if ((phone == null || phone.trim().isEmpty) &&
            (dup['phone'] as String?)?.trim().isNotEmpty == true) {
          phone = dup['phone'] as String;
        }
        if ((address == null || address.trim().isEmpty) &&
            (dup['address'] as String?)?.trim().isNotEmpty == true) {
          address = dup['address'] as String;
        }
        if ((notes == null || notes.trim().isEmpty) &&
            (dup['notes'] as String?)?.trim().isNotEmpty == true) {
          notes = dup['notes'] as String;
        }
        final dupLastSeen = dup['lastSeenAt'] as String;
        if (dupLastSeen.compareTo(lastSeenAt) > 0) {
          lastSeenAt = dupLastSeen;
          latestName = dup['name'] as String;
        }
      }

      if (duplicateIds.isEmpty) continue;
      final placeholders = List.filled(duplicateIds.length, '?').join(', ');
      await db.rawUpdate(
        'UPDATE transactions SET partyId = ? WHERE partyId IN ($placeholders)',
        [primaryId, ...duplicateIds],
      );
      await db.update(
        'parties',
        {
          'name': latestName,
          'phone': phone,
          'address': address,
          'notes': notes,
          'lastSeenAt': lastSeenAt,
        },
        where: 'id = ?',
        whereArgs: [primaryId],
      );
      await db.rawDelete(
        'DELETE FROM parties WHERE id IN ($placeholders)',
        duplicateIds,
      );
    }
  }

  Future<void> _backfillPartiesFromTransactions(Database db) async {
    final rows = await db.query('transactions');
    for (final row in rows) {
      final name = (row['customerName'] as String?)?.trim();
      final transactionId = row['id'] as int?;
      if (name == null || name.isEmpty || transactionId == null) continue;
      final mode = transactionModeFromStorage(row['operationType'] as String?);
      final partyType = _partyTypeForMode(mode);
      final partyId = await _findOrCreateParty(db, name, partyType);
      await db.update(
        'transactions',
        {'partyId': partyId},
        where: 'id = ?',
        whereArgs: [transactionId],
      );
    }
  }

  // ── Metadata Methods (R3) ─────────────────────────────────────────
  Future<String?> getMetadata(String key) async {
    final db = await database;
    final result = await db.query(
      'app_metadata',
      where: 'key = ?',
      whereArgs: [key],
    );
    return result.isNotEmpty ? result.first['value'] as String? : null;
  }

  Future<void> setMetadata(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_metadata',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ── User Methods ──────────────────────────────────────────────────
  Future<int> createUser(String name, String email, String password) async {
    final db = await database;
    return await db.insert('users', {
      'name': name,
      'email': email,
      'password': password,
      'companyName': '',
      'profileImagePath': null,
    });
  }

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [email.trim()],
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<void> ensureUserProfile({
    required String email,
    String? name,
  }) async {
    final db = await database;
    final existing = await getUserByEmail(email);
    if (existing != null) return;
    await db.insert(
      'users',
      {
        'name': name ?? email.split('@').first,
        'email': email.trim(),
        'password': '',
        'companyName': '',
        'profileImagePath': null,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> updateUserCompany(String email, String companyName) async {
    final db = await database;
    final updated = await db.update(
      'users',
      {'companyName': companyName},
      where: 'email = ?',
      whereArgs: [email],
    );
    if (updated == 0) {
      await ensureUserProfile(email: email);
      await db.update(
        'users',
        {'companyName': companyName},
        where: 'email = ?',
        whereArgs: [email],
      );
    }
    _notifyLocalMutation();
  }

  Future<void> updateUserProfileImage(String email, String imagePath) async {
    final db = await database;
    final updated = await db.update(
      'users',
      {'profileImagePath': imagePath},
      where: 'email = ?',
      whereArgs: [email],
    );
    if (updated == 0) {
      await ensureUserProfile(email: email);
      await db.update(
        'users',
        {'profileImagePath': imagePath},
        where: 'email = ?',
        whereArgs: [email],
      );
    }
  }

  // ── Transaction Methods ───────────────────────────────────────────
  Future<int> createTransaction(Transaction transaction) async {
    final db = await database;
    final partyId = transaction.partyId ??
        await _findOrCreateParty(
          db,
          transaction.customerName,
          _partyTypeForMode(transaction.mode),
        );
    final now = DateTime.now().toIso8601String();
    final Map<String, dynamic> row = {
      'partyId': partyId,
      'operationType': transaction.mode.storageValue,
      'tradeDirection': transaction.tradeDirection?.storageValue,
      'customerName': transaction.customerName,
      'grainType': transaction.grainType,
      'quantity': transaction.quantity,
      'paymentMethod': transaction.paymentMethod,
      'totalAmount': transaction.totalAmount,
      'date': transaction.date.toIso8601String(),
      'labourQty': transaction.labourQty,
      'labourAmt': transaction.labourAmt,
      'ppBags': transaction.ppBags,
      'ppAmt': transaction.ppAmt,
      'medBalls': transaction.medBalls,
      'medAmt': transaction.medAmt,
      'userName': transaction.userName,
      'companyName': transaction.companyName,
      'userProfileImagePath': transaction.userProfileImagePath,
      'chargesPerQuintal': transaction.chargesPerQuintal,
      // Payment tracking — new fields, always set for new transactions
      'paymentStatus': transaction.paymentStatus?.storageValue,
      'amountPaid': transaction.amountPaid,
      'outstandingAmount': transaction.outstandingAmount,
      'legacyPaidBaseline': transaction.legacyPaidBaseline ?? 0,
      'paymentReceivedDate': transaction.paymentReceivedDate?.toIso8601String(),
      'paymentNotes': transaction.paymentNotes,
      'transactionNote': transaction.transactionNote,
      // Audit trail
      'createdAt': transaction.createdAt?.toIso8601String() ?? now,
      'updatedAt': transaction.updatedAt?.toIso8601String() ?? now,
      'paymentReceivedAt': transaction.paymentReceivedAt?.toIso8601String(),
    };
    final insertedId = await db.insert('transactions', row);
    if ((transaction.amountPaid ?? 0) > 0 &&
        (transaction.legacyPaidBaseline ?? 0) <= 0) {
      await _insertUpfrontPaymentEvent(
        db,
        transactionId: insertedId,
        amount: transaction.amountPaid!,
        paymentMethod: transaction.paymentMethod,
        paymentDate: (transaction.paymentReceivedDate ?? transaction.date)
            .toIso8601String(),
        createdAt: transaction.createdAt?.toIso8601String() ?? now,
      );
    }
    _notifyLocalMutation();
    return insertedId;
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final id = transaction.id;
    if (id == null) {
      throw ArgumentError('Cannot update a transaction without an ID.');
    }
    final db = await database;
    final partyId = await _findOrCreateParty(
      db,
      transaction.customerName,
      _partyTypeForMode(transaction.mode),
    );

    final events = await getPaymentEventsByTransactionId(id);
    final eventsPaid = events.fold<double>(0.0, (sum, e) => sum + e.amount);
    final legacyBaseline = transaction.legacyPaidBaseline ?? 0.0;
    final totalRecordedPaid = eventsPaid + legacyBaseline;

    final PaymentStatus? status;
    final double amountPaid;
    final double outstandingAmount;

    if (events.isEmpty && legacyBaseline <= 0) {
      if (transaction.paymentMethod.toLowerCase() == 'credit') {
        status = PaymentStatus.pending;
        amountPaid = 0.0;
        outstandingAmount = transaction.totalAmount;
      } else {
        status = PaymentStatus.paid;
        amountPaid = transaction.totalAmount;
        outstandingAmount = 0.0;
      }
    } else {
      amountPaid = totalRecordedPaid;
      final remaining = transaction.totalAmount - totalRecordedPaid;
      outstandingAmount = remaining < 0 ? 0.0 : remaining;
      if (totalRecordedPaid == 0) {
        status = PaymentStatus.pending;
      } else if (totalRecordedPaid >= transaction.totalAmount - 0.01) {
        status = PaymentStatus.paid;
      } else {
        status = PaymentStatus.partiallyPaid;
      }
    }

    final now = DateTime.now().toIso8601String();
    await db.update(
      'transactions',
      {
        'partyId': partyId,
        'operationType': transaction.mode.storageValue,
        'tradeDirection': transaction.tradeDirection?.storageValue,
        'customerName': transaction.customerName,
        'grainType': transaction.grainType,
        'quantity': transaction.quantity,
        'paymentMethod': transaction.paymentMethod,
        'totalAmount': transaction.totalAmount,
        'labourQty': transaction.labourQty,
        'labourAmt': transaction.labourAmt,
        'ppBags': transaction.ppBags,
        'ppAmt': transaction.ppAmt,
        'medBalls': transaction.medBalls,
        'medAmt': transaction.medAmt,
        'chargesPerQuintal': transaction.chargesPerQuintal,
        'transactionNote': transaction.transactionNote,
        'paymentStatus': status.storageValue,
        'amountPaid': amountPaid,
        'outstandingAmount': outstandingAmount,
        'updatedAt': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (events.isEmpty &&
        legacyBaseline <= 0 &&
        transaction.paymentMethod.toLowerCase() != 'credit' &&
        transaction.totalAmount > 0) {
      await _insertUpfrontPaymentEvent(
        db,
        transactionId: id,
        amount: transaction.totalAmount,
        paymentMethod: transaction.paymentMethod,
        paymentDate:
            (transaction.paymentReceivedDate ?? DateTime.now()).toIso8601String(),
        createdAt: now,
      );
    }
    _notifyLocalMutation();
  }

  Future<List<Transaction>> getTransactions() async {
    final db = await database;
    final List<Map<String, dynamic>> maps =
        await db.query('transactions', orderBy: 'date DESC');
    return _transactionsFromMaps(maps);
  }

  Future<Transaction?> getTransactionById(int id) async {
    final db = await database;
    final maps = await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return _transactionsFromMaps(maps).first;
  }

  Future<List<Transaction>> searchTransactions(String query) async {
    final db = await database;
    if (query.trim().isEmpty) {
      return getTransactions();
    }
    
    // Safety: escape wildcards so literal % and _ are searchable
    final q = '%${query.replaceAll('%', '\\%').replaceAll('_', '\\_')}%';
    
    // SQLite query using EXISTS and subquery aliasing for UI context.
    // We ignore legacy 'paymentNotes' per requirement.
    final maps = await db.rawQuery('''
      SELECT t.*,
        (SELECT 'Reference' FROM payment_events e WHERE e.transactionId = t.id AND e.paymentReference LIKE ? ESCAPE '\\' LIMIT 1) as matchedRefType,
        (SELECT e.paymentReference FROM payment_events e WHERE e.transactionId = t.id AND e.paymentReference LIKE ? ESCAPE '\\' LIMIT 1) as matchedReference,
        (SELECT 'Note' FROM payment_events e WHERE e.transactionId = t.id AND e.paymentNote LIKE ? ESCAPE '\\' LIMIT 1) as matchedNoteType,
        (SELECT e.paymentNote FROM payment_events e WHERE e.transactionId = t.id AND e.paymentNote LIKE ? ESCAPE '\\' LIMIT 1) as matchedNote
      FROM transactions t
      WHERE 
        t.customerName LIKE ? ESCAPE '\\' OR
        t.grainType LIKE ? ESCAPE '\\' OR
        t.transactionNote LIKE ? ESCAPE '\\' OR
        t.paymentMethod LIKE ? ESCAPE '\\' OR
        EXISTS (
          SELECT 1 FROM payment_events e 
          WHERE e.transactionId = t.id AND (
            e.paymentReference LIKE ? ESCAPE '\\' OR
            e.paymentNote LIKE ? ESCAPE '\\' OR
            e.paymentMethod LIKE ? ESCAPE '\\'
          )
        )
      ORDER BY t.date DESC
    ''', [q, q, q, q, q, q, q, q, q, q, q]);

    return _transactionsFromMaps(maps);
  }

  Future<int> deleteTransaction(DateTime date) async {
    final db = await database;
    final count = await db.delete(
      'transactions',
      where: 'date = ?',
      whereArgs: [date.toIso8601String()],
    );
    if (count > 0) _notifyLocalMutation();
    return count;
  }

  // ── Payment Event Methods (Immutable Ledger) ──────────────────────
  
  Future<PaymentEvent> insertPaymentEvent(PaymentEvent event) async {
    final db = await database;
    final id = await db.insert(
      'payment_events',
      event.toMap(),
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
    _notifyLocalMutation();
    return PaymentEvent.fromMap({
      ...event.toMap(),
      'id': id,
    });
  }

  Future<List<PaymentEvent>> getPaymentEventsByTransactionId(int transactionId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'payment_events',
      where: 'transactionId = ?',
      whereArgs: [transactionId],
      orderBy: 'paymentDate DESC, createdAt DESC',
    );
    return maps.map((e) => PaymentEvent.fromMap(e)).toList();
  }

  Future<int> getPaymentEventCount(int transactionId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM payment_events WHERE transactionId = ?',
      [transactionId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<PaymentEvent>> getAllPaymentEvents() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('payment_events');
    return maps.map((map) => PaymentEvent.fromMap(map)).toList();
  }

  Future<int> deletePaymentEvent(int eventId) async {
    final db = await database;
    final count = await db.delete(
      'payment_events',
      where: 'id = ?',
      whereArgs: [eventId],
    );
    if (count > 0) _notifyLocalMutation();
    return count;
  }

  Future<int> deleteTransactionById(int id) async {
    final db = await database;
    final count = await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
    if (count > 0) _notifyLocalMutation();
    return count;
  }

  // ── Payment Tracking Methods ──────────────────────────────────────

  /// Updates payment status, amounts, and audit timestamps for a transaction.
  /// R2: amountPaid and outstandingAmount stored explicitly.
  /// R4: paymentNotes is always free-text — no validation or categorization.
  Future<void> updatePaymentStatus(
    int id, {
    required PaymentStatus? status,
    double? amountPaid,
    double? outstandingAmount,
    String? paymentNotes,
    DateTime? paymentReceivedDate,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final Map<String, dynamic> updates = {
      'updatedAt': now,
    };
    if (status != null) {
      updates['paymentStatus'] = status.storageValue;
    }
    if (amountPaid != null) updates['amountPaid'] = amountPaid;
    if (outstandingAmount != null) updates['outstandingAmount'] = outstandingAmount;
    if (paymentNotes != null) updates['paymentNotes'] = paymentNotes;
    if (paymentReceivedDate != null) {
      updates['paymentReceivedDate'] = paymentReceivedDate.toIso8601String();
    }
    // Set paymentReceivedAt only when fully paid
    if (status == PaymentStatus.paid) {
      updates['paymentReceivedAt'] = now;
    }
    await db.update('transactions', updates, where: 'id = ?', whereArgs: [id]);
    _notifyLocalMutation();
  }

  /// R5: Returns count of transactions needing attention (pending + partially_paid).
  /// NULL (legacy) records are NOT counted — they require explicit user action to classify.
  Future<int> getPendingCount() async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM transactions WHERE paymentStatus IN ('pending', 'partially_paid')",
    );
    return (result.first['count'] as int?) ?? 0;
  }

  /// R5: Returns list of transactions needing attention (pending + partially_paid).
  Future<List<Transaction>> getPendingAndPartialTransactions() async {
    final db = await database;
    final maps = await db.query(
      'transactions',
      where: "paymentStatus IN ('pending', 'partially_paid')",
      orderBy: 'date DESC',
    );
    return _transactionsFromMaps(maps);
  }

  // ── Customer Name Suggestions ─────────────────────────────────────
  Future<List<String>> getCustomerNameSuggestions() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT name
      FROM parties
      ORDER BY lastSeenAt DESC
    ''');
    return result
        .map((row) => row['name'] as String)
        .where((name) => name.trim().isNotEmpty)
        .toList();
  }

  // ── Party Methods ─────────────────────────────────────────────────
  Future<List<Party>> getParties({String query = ''}) async {
    final db = await database;
    final normalizedQuery = _normalizeName(query);
    final rows = await db.rawQuery('''
      SELECT
        p.*,
        COUNT(t.id) AS transactionCount,
        COALESCE(SUM(t.totalAmount), 0) AS totalAmount,
        MAX(CASE WHEN t.operationType = 'grain_trade' THEN 1 ELSE 0 END) AS hasGrainTrade,
        MAX(CASE WHEN t.operationType = 'cleaning_packaging' THEN 1 ELSE 0 END) AS hasCleaningWork
      FROM parties p
      LEFT JOIN transactions t ON t.partyId = p.id
      WHERE ? = '' OR p.normalizedName LIKE ?
      GROUP BY p.id
      ORDER BY p.lastSeenAt DESC
    ''', [normalizedQuery, '%$normalizedQuery%']);
    return rows.map(Party.fromMap).toList();
  }

  Future<Party?> getPartyById(int partyId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        p.*,
        COUNT(t.id) AS transactionCount,
        COALESCE(SUM(t.totalAmount), 0) AS totalAmount,
        MAX(CASE WHEN t.operationType = 'grain_trade' THEN 1 ELSE 0 END) AS hasGrainTrade,
        MAX(CASE WHEN t.operationType = 'cleaning_packaging' THEN 1 ELSE 0 END) AS hasCleaningWork
      FROM parties p
      LEFT JOIN transactions t ON t.partyId = p.id
      WHERE p.id = ?
      GROUP BY p.id
      LIMIT 1
    ''', [partyId]);
    if (rows.isEmpty) return null;
    return Party.fromMap(rows.first);
  }

  Future<void> updatePartyDetails(
    int partyId, {
    String? phone,
    String? address,
    String? notes,
  }) async {
    final db = await database;
    await db.update(
      'parties',
      {
        'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
        'address': address?.trim().isEmpty == true ? null : address?.trim(),
        'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
      },
      where: 'id = ?',
      whereArgs: [partyId],
    );
    _notifyLocalMutation();
  }

  Future<List<Transaction>> getTransactionsForParty(int partyId) async {
    final db = await database;
    final maps = await db.query(
      'transactions',
      where: 'partyId = ?',
      whereArgs: [partyId],
      orderBy: 'date DESC',
    );
    return _transactionsFromMaps(maps);
  }

  /// Returns the outstanding amount sum for a specific party.
  /// NULL outstandingAmount values (legacy records) are excluded from sum.
  Future<double> getOutstandingAmountForParty(int partyId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(outstandingAmount), 0) as total FROM transactions WHERE partyId = ? AND outstandingAmount IS NOT NULL AND outstandingAmount > 0',
      [partyId],
    );
    return ((result.first['total'] as num?) ?? 0).toDouble();
  }

  // ── Internal helpers ──────────────────────────────────────────────
  List<Transaction> _transactionsFromMaps(List<Map<String, dynamic>> maps) {
    return List.generate(maps.length, (i) {
      return Transaction(
        id: maps[i]['id'] as int?,
        partyId: maps[i]['partyId'] as int?,
        mode: transactionModeFromStorage(maps[i]['operationType'] as String?),
        tradeDirection:
            tradeDirectionFromStorage(maps[i]['tradeDirection'] as String?),
        customerName: maps[i]['customerName'] as String,
        grainType: maps[i]['grainType'] as String,
        quantity: maps[i]['quantity'] as num,
        paymentMethod: maps[i]['paymentMethod'] as String,
        totalAmount: (maps[i]['totalAmount'] as num).toDouble(),
        date: DateTime.parse(maps[i]['date'] as String),
        labourQty: (maps[i]['labourQty'] as num?)?.toDouble(),
        labourAmt: (maps[i]['labourAmt'] as num?)?.toDouble(),
        ppBags: (maps[i]['ppBags'] as num?)?.toInt(),
        ppAmt: (maps[i]['ppAmt'] as num?)?.toInt(),
        medBalls: (maps[i]['medBalls'] as num?)?.toInt(),
        medAmt: (maps[i]['medAmt'] as num?)?.toInt(),
        userName: maps[i]['userName'] as String?,
        companyName: maps[i]['companyName'] as String?,
        userProfileImagePath: maps[i]['userProfileImagePath'] as String?,
        chargesPerQuintal: (maps[i]['chargesPerQuintal'] as num?)?.toDouble(),
        // Payment tracking — nullable: NULL for legacy records
        paymentStatus: paymentStatusFromStorage(maps[i]['paymentStatus'] as String?),
        amountPaid: (maps[i]['amountPaid'] as num?)?.toDouble(),
        outstandingAmount: (maps[i]['outstandingAmount'] as num?)?.toDouble(),
        legacyPaidBaseline: (maps[i]['legacyPaidBaseline'] as num?)?.toDouble(),
        paymentReceivedDate: maps[i]['paymentReceivedDate'] != null
            ? DateTime.tryParse(maps[i]['paymentReceivedDate'] as String)
            : null,
        paymentNotes: maps[i]['paymentNotes'] as String?,
        transactionNote: maps[i]['transactionNote'] as String?,
        // Audit trail
        createdAt: maps[i]['createdAt'] != null
            ? DateTime.tryParse(maps[i]['createdAt'] as String)
            : null,
        updatedAt: maps[i]['updatedAt'] != null
            ? DateTime.tryParse(maps[i]['updatedAt'] as String)
            : null,
        paymentReceivedAt: maps[i]['paymentReceivedAt'] != null
            ? DateTime.tryParse(maps[i]['paymentReceivedAt'] as String)
            : null,
      );
    });
  }

  PartyType _partyTypeForMode(TransactionMode mode) {
    switch (mode) {
      case TransactionMode.cleaningPackaging:
        return PartyType.farmer;
      case TransactionMode.grainTrade:
      case TransactionMode.general:
        return PartyType.customer;
    }
  }

  String _normalizeName(String name) {
    return name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<int> _findOrCreateParty(
    Database db,
    String name,
    PartyType partyType,
  ) async {
    final cleanName = name.trim();
    final normalizedName = _normalizeName(cleanName);
    final existing = await db.query(
      'parties',
      where: 'normalizedName = ?',
      whereArgs: [normalizedName],
      orderBy: 'createdAt ASC, id ASC',
      limit: 1,
    );
    final now = DateTime.now().toIso8601String();
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as int;
      await db.update(
        'parties',
        {'name': cleanName, 'lastSeenAt': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }
    return await db.insert('parties', {
      'name': cleanName,
      'normalizedName': normalizedName,
      'partyType': partyType.storageValue,
      'createdAt': now,
      'lastSeenAt': now,
    });
  }

  // ── Restore & Backup Helpers ───────────────────────────────────────

  /// Gets business profile data for backup (name, companyName).
  Future<Map<String, dynamic>?> getBusinessProfile() async {
    final db = await database;
    final result = await db.query('users', columns: ['name', 'companyName'], limit: 1);
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  /// Executes a full, safe restore using SQLite transactions.
  /// Deletes all current records and re-inserts from the provided JSON lists.
  /// If any operation fails, the entire transaction is rolled back, preventing partial data loss.
  Future<void> executeRestoreBatch(
    List<Map<String, dynamic>> transactionsJson,
    List<Map<String, dynamic>> partiesJson,
    List<Map<String, dynamic>> paymentEventsJson,
    Map<String, dynamic>? businessProfile,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      // 1. Wipe current tables (Do NOT use DROP TABLE)
      await txn.delete('payment_events');
      await txn.delete('transactions');
      await txn.delete('parties');

      // 2. Batch insert transactions (Required Order 1)
      if (transactionsJson.isNotEmpty) {
        var batch = txn.batch();
        for (var t in transactionsJson) {
          batch.insert('transactions', t, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
      }

      // 3. Batch insert parties (Required Order 2)
      if (partiesJson.isNotEmpty) {
        var batch = txn.batch();
        for (var p in partiesJson) {
          batch.insert('parties', p, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
      }

      // 4. Batch insert payment_events (Required Order 3)
      if (paymentEventsJson.isNotEmpty) {
        var batch = txn.batch();
        for (var pe in paymentEventsJson) {
          batch.insert('payment_events', pe, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
      }

      // 5. Update Business Profile if available
      if (businessProfile != null) {
        final name = businessProfile['name'] as String?;
        final companyName = businessProfile['companyName'] as String?;
        if (name != null || companyName != null) {
          final users = await txn.query('users', limit: 1);
          if (users.isNotEmpty) {
            final Map<String, dynamic> updates = {};
            if (name != null) updates['name'] = name;
            if (companyName != null) updates['companyName'] = companyName;
            await txn.update('users', updates, where: 'id = ?', whereArgs: [users.first['id']]);
          }
        }
      }
    });
  }
}
