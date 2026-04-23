import 'package:agrivault/models/transaction_model.dart';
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
      version: 4,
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
      batch.execute('ALTER TABLE transactions ADD COLUMN chargesPerQuintal INTEGER');
      await batch.commit();
    }
  }

  // --- User Methods (Unchanged) ---
  Future<int> createUser(String name, String email, String password) async {
    final db = await database;
    return await db.insert('users', {'name': name, 'email': email, 'password': password, 'companyName': '', 'profileImagePath': null});
  }
  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await database;
    final result = await db.query('users', where: 'email = ?', whereArgs: [email]);
    return result.isNotEmpty ? result.first : null;
  }
  Future<void> updateUserCompany(String email, String companyName) async {
    final db = await database;
    await db.update('users', {'companyName': companyName}, where: 'email = ?', whereArgs: [email]);
  }
  Future<void> updateUserProfileImage(String email, String imagePath) async {
    final db = await database;
    await db.update('users', {'profileImagePath': imagePath}, where: 'email = ?', whereArgs: [email]);
  }

  // --- Transaction Methods ---
  Future<int> createTransaction(Transaction transaction) async {
    final db = await database;
    final Map<String, dynamic> row = {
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
    final List<Map<String, dynamic>> maps = await db.query('transactions', orderBy: 'date DESC');

    return List.generate(maps.length, (i) {
      return Transaction(
        customerName: maps[i]['customerName'],
        grainType: maps[i]['grainType'],
        quantity: maps[i]['quantity'],
        paymentMethod: maps[i]['paymentMethod'],
        totalAmount: maps[i]['totalAmount'],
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
    return await db.delete('transactions', where: 'date = ?', whereArgs: [date.toIso8601String()]);
  }
}
