import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/payment_event_model.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'agrivault.db');
    return await openDatabase(
      path,
      version: 9,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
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
        customerName TEXT NOT NULL,
        grainType TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        paymentMethod TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        date TEXT NOT NULL,
        labourQty INTEGER,
        labourAmt INTEGER,
        ppBags INTEGER,
        ppAmt INTEGER,
        medBalls INTEGER,
        medAmt INTEGER,
        userName TEXT,
        companyName TEXT,
        userProfileImagePath TEXT,
        chargesPerQuintal INTEGER,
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
      "INSERT OR IGNORE INTO app_metadata (key, value) VALUES ('schemaVersion', '8')",
    );
    await db.execute(
      "INSERT OR IGNORE INTO app_metadata (key, value) VALUES ('lastBackupDate', NULL)",
    );
    await db.execute(
      "INSERT OR IGNORE INTO app_metadata (key, value) VALUES ('backupVersion', '1')",
    );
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
      var batch = db.batch();
      batch.execute('ALTER TABLE transactions ADD COLUMN chargesPerQuintal INTEGER');
      await batch.commit();
    }
    if (oldVersion < 5) {
      var batch = db.batch();
      batch.execute(
          "ALTER TABLE transactions ADD COLUMN operationType TEXT NOT NULL DEFAULT 'general'");
      await batch.commit();
    }
    if (oldVersion < 6) {
      await _createPartyTable(db);
      var batch = db.batch();
      batch.execute('ALTER TABLE transactions ADD COLUMN partyId INTEGER');
      await batch.commit();
      await _backfillPartiesFromTransactions(db);
    }
    if (oldVersion < 7) {
      // ── R1: paymentStatus has NO DEFAULT — historical records remain NULL ──
      // This preserves financial accuracy. Only new transactions get explicit status.
      await db.execute('ALTER TABLE transactions ADD COLUMN paymentStatus TEXT');

      // ── R2: Partial payment tracking — stored explicitly for query performance ──
      await db.execute('ALTER TABLE transactions ADD COLUMN amountPaid REAL');
      await db.execute('ALTER TABLE transactions ADD COLUMN outstandingAmount REAL');

      // Payment metadata
      await db.execute('ALTER TABLE transactions ADD COLUMN paymentReceivedDate TEXT');
      await db.execute('ALTER TABLE transactions ADD COLUMN paymentNotes TEXT');

      // ── Section 4: Audit trail ──
      await db.execute('ALTER TABLE transactions ADD COLUMN createdAt TEXT');
      await db.execute('ALTER TABLE transactions ADD COLUMN updatedAt TEXT');
      await db.execute('ALTER TABLE transactions ADD COLUMN paymentReceivedAt TEXT');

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

      await db.execute('ALTER TABLE transactions ADD COLUMN transactionNote TEXT');

      // Safely copy existing general notes into the new dedicated transactionNote column
      await db.execute('UPDATE transactions SET transactionNote = paymentNotes');

      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '8')",
      );
    }
    if (oldVersion < 9) {
      // ── Phase 2B.5: Legacy Payment Baseline Fix ──
      // This column bridges the gap between historical payments and the event ledger.
      await db.execute('ALTER TABLE transactions ADD COLUMN legacyPaidBaseline REAL DEFAULT 0');

      // Migration: For every transaction that existed BEFORE the payment event system,
      // its current amountPaid becomes its legacy baseline.
      await db.execute('''
        UPDATE transactions 
        SET legacyPaidBaseline = amountPaid 
        WHERE amountPaid IS NOT NULL
      ''');

      await db.execute(
        "INSERT OR REPLACE INTO app_metadata (key, value) VALUES ('schemaVersion', '9')",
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
    final result =
        await db.query('users', where: 'email = ?', whereArgs: [email]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<void> ensureUserProfile({
    required String email,
    String? name,
  }) async {
    final db = await database;
    final existing = await getUserByEmail(email);
    if (existing != null) return;
    await db.insert('users', {
      'name': name ?? email.split('@').first,
      'email': email,
      'password': '',
      'companyName': '',
      'profileImagePath': null,
    });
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
      // Audit trail
      'createdAt': transaction.createdAt?.toIso8601String() ?? now,
      'updatedAt': transaction.updatedAt?.toIso8601String() ?? now,
      'paymentReceivedAt': transaction.paymentReceivedAt?.toIso8601String(),
    };
    return await db.insert('transactions', row);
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
    return await db.delete(
      'transactions',
      where: 'date = ?',
      whereArgs: [date.toIso8601String()],
    );
  }

  // ── Payment Event Methods (Immutable Ledger) ──────────────────────
  
  Future<PaymentEvent> insertPaymentEvent(PaymentEvent event) async {
    final db = await database;
    final id = await db.insert(
      'payment_events',
      event.toMap(),
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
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
    return await db.delete(
      'payment_events',
      where: 'id = ?',
      whereArgs: [eventId],
    );
  }

  Future<int> deleteTransactionById(int id) async {
    final db = await database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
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
        COALESCE(SUM(t.totalAmount), 0) AS totalAmount
      FROM parties p
      LEFT JOIN transactions t ON t.partyId = p.id
      WHERE ? = '' OR p.normalizedName LIKE ?
      GROUP BY p.id
      ORDER BY p.lastSeenAt DESC
    ''', [normalizedQuery, '%$normalizedQuery%']);
    return rows.map(Party.fromMap).toList();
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
        customerName: maps[i]['customerName'] as String,
        grainType: maps[i]['grainType'] as String,
        quantity: maps[i]['quantity'] as num,
        paymentMethod: maps[i]['paymentMethod'] as String,
        totalAmount: (maps[i]['totalAmount'] as num).toDouble(),
        date: DateTime.parse(maps[i]['date'] as String),
        labourQty: (maps[i]['labourQty'] as num?)?.toDouble(),
        labourAmt: (maps[i]['labourAmt'] as num?)?.toDouble(),
        ppBags: maps[i]['ppBags'] as int?,
        ppAmt: maps[i]['ppAmt'] as int?,
        medBalls: maps[i]['medBalls'] as int?,
        medAmt: maps[i]['medAmt'] as int?,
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
      where: 'normalizedName = ? AND partyType = ?',
      whereArgs: [normalizedName, partyType.storageValue],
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
