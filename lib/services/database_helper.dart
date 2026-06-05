import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/models/party_model.dart';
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
      // ✨ FIX: Increase the database version from 3 to 4
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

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
        -- ✨ ADDED: New column for charges
        chargesPerQuintal INTEGER
      )
    ''');

    await _createPartyTable(db);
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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Migration logic for v2
    }
    if (oldVersion < 3) {
      // Migration logic for v3
    }
    // ✨ FIX: Add migration logic for version 4
    if (oldVersion < 4) {
      var batch = db.batch();
      batch.execute(
          'ALTER TABLE transactions ADD COLUMN chargesPerQuintal INTEGER');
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

  // --- User Methods (Unchanged) ---
  Future<int> createUser(String name, String email, String password) async {
    final db = await database;
    return await db.insert('users', {
      'name': name,
      'email': email,
      'password': password,
      'companyName': '',
      'profileImagePath': null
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
    final updated = await db.update('users', {'companyName': companyName},
        where: 'email = ?', whereArgs: [email]);
    if (updated == 0) {
      await ensureUserProfile(email: email);
      await db.update('users', {'companyName': companyName},
          where: 'email = ?', whereArgs: [email]);
    }
  }

  Future<void> updateUserProfileImage(String email, String imagePath) async {
    final db = await database;
    final updated = await db.update('users', {'profileImagePath': imagePath},
        where: 'email = ?', whereArgs: [email]);
    if (updated == 0) {
      await ensureUserProfile(email: email);
      await db.update('users', {'profileImagePath': imagePath},
          where: 'email = ?', whereArgs: [email]);
    }
  }

  // --- Transaction Methods ---
  Future<int> createTransaction(Transaction transaction) async {
    final db = await database;
    final partyId = transaction.partyId ??
        await _findOrCreateParty(
          db,
          transaction.customerName,
          _partyTypeForMode(transaction.mode),
        );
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
      // ✨ ADDED: Save the new field to the database
      'chargesPerQuintal': transaction.chargesPerQuintal,
    };
    return await db.insert('transactions', row);
  }

  Future<List<Transaction>> getTransactions() async {
    final db = await database;
    final List<Map<String, dynamic>> maps =
        await db.query('transactions', orderBy: 'date DESC');

    return List.generate(maps.length, (i) {
      return Transaction(
        id: maps[i]['id'],
        partyId: maps[i]['partyId'],
        mode: transactionModeFromStorage(maps[i]['operationType']),
        customerName: maps[i]['customerName'],
        grainType: maps[i]['grainType'],
        quantity: maps[i]['quantity'],
        paymentMethod: maps[i]['paymentMethod'],
        totalAmount: (maps[i]['totalAmount'] as num).toDouble(),
        date: DateTime.parse(maps[i]['date']),
        labourQty: maps[i]['labourQty'],
        labourAmt: maps[i]['labourAmt'],
        ppBags: maps[i]['ppBags'],
        ppAmt: maps[i]['ppAmt'],
        medBalls: maps[i]['medBalls'],
        medAmt: maps[i]['medAmt'],
        userName: maps[i]['userName'],
        companyName: maps[i]['companyName'],
        userProfileImagePath: maps[i]['userProfileImagePath'],
        // ✨ ADDED: Load the new field from the database
        chargesPerQuintal: maps[i]['chargesPerQuintal'],
      );
    });
  }

  Future<int> deleteTransaction(DateTime date) async {
    final db = await database;
    return await db.delete('transactions',
        where: 'date = ?', whereArgs: [date.toIso8601String()]);
  }

  Future<int> deleteTransactionById(int id) async {
    final db = await database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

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

  Future<List<Transaction>> _transactionsFromMaps(
    List<Map<String, dynamic>> maps,
  ) async {
    return List.generate(maps.length, (i) {
      return Transaction(
        id: maps[i]['id'],
        partyId: maps[i]['partyId'],
        mode: transactionModeFromStorage(maps[i]['operationType']),
        customerName: maps[i]['customerName'],
        grainType: maps[i]['grainType'],
        quantity: maps[i]['quantity'],
        paymentMethod: maps[i]['paymentMethod'],
        totalAmount: (maps[i]['totalAmount'] as num).toDouble(),
        date: DateTime.parse(maps[i]['date']),
        labourQty: maps[i]['labourQty'],
        labourAmt: maps[i]['labourAmt'],
        ppBags: maps[i]['ppBags'],
        ppAmt: maps[i]['ppAmt'],
        medBalls: maps[i]['medBalls'],
        medAmt: maps[i]['medAmt'],
        userName: maps[i]['userName'],
        companyName: maps[i]['companyName'],
        userProfileImagePath: maps[i]['userProfileImagePath'],
        chargesPerQuintal: maps[i]['chargesPerQuintal'],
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
}
