import 'dart:convert';
import 'dart:io';
import 'package:agrivault/services/database_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Manages database backup and restore operations via Firebase Storage.
class BackupService {
  final DatabaseHelper _db = DatabaseHelper();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Produces a complete, versioned JSON snapshot of all business data.
  Future<Map<String, dynamic>> serializeDatabase() async {
    final transactions = await _db.getTransactions();
    final parties = await _db.getParties();
    final paymentEvents = await _db.getAllPaymentEvents();
    final schemaVersion = await _db.getMetadata('schemaVersion');
    final backupVersion = await _db.getMetadata('backupVersion');
    final businessProfile = await _db.getBusinessProfile();

    return {
      'backupTimestamp': DateTime.now().toIso8601String(),
      'schemaVersion': schemaVersion ?? '11',
      'backupVersion': backupVersion ?? '1',
      'transactionCount': transactions.length,
      'partyCount': parties.length,
      'paymentEventCount': paymentEvents.length,
      'businessProfile': businessProfile,
      'transactions': transactions.map((t) => t.toJsonMap()).toList(),
      'parties': parties.map((p) => p.toJsonMap()).toList(),
      'payment_events': paymentEvents.map((pe) => pe.toMap()).toList(),
    };
  }

  /// Records the current timestamp as the last successful backup date
  Future<void> recordBackupDate() async {
    await _db.setMetadata('lastBackupDate', DateTime.now().toIso8601String());
  }

  /// Returns the date and time of the last successful backup
  Future<DateTime?> getLastBackupDate() async {
    final raw = await _db.getMetadata('lastBackupDate');
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  /// Returns current schema version from metadata.
  Future<String> getSchemaVersion() async {
    return await _db.getMetadata('schemaVersion') ?? '11';
  }

  /// Uploads the backup to Firebase Storage using a multi-version strategy.
  Future<void> uploadToCloud() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');

    final snapshot = await serializeDatabase();
    
    // 1. Validation before stringify
    if (!_validateBackupMap(snapshot)) {
      throw Exception('Backup generation failed validation. Aborting upload.');
    }

    final jsonString = jsonEncode(snapshot);
    final data = utf8.encode(jsonString);

    final basePath = 'users/${user.uid}/backups';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final historicalPath = '$basePath/historical/backup_$timestamp.json';
    final latestPath = '$basePath/latest.json';

    // 2. Upload Historical
    final historicalRef = _storage.ref(historicalPath);
    await historicalRef.putData(data, SettableMetadata(contentType: 'application/json'));

    // 3. Upload Latest
    final latestRef = _storage.ref(latestPath);
    await latestRef.putData(data, SettableMetadata(contentType: 'application/json'));

    // 4. Record success
    await recordBackupDate();

    // 5. Cleanup older backups (retain max 3)
    await _cleanupHistoricalBackups(basePath);
  }

  bool _validateBackupMap(Map<String, dynamic> snapshot) {
    if (!snapshot.containsKey('schemaVersion')) return false;
    if (!snapshot.containsKey('backupVersion')) return false;
    
    final tCount = snapshot['transactionCount'] as int;
    final pCount = snapshot['partyCount'] as int;
    final transactions = snapshot['transactions'] as List;
    final parties = snapshot['parties'] as List;

    if (tCount != transactions.length) return false;
    if (pCount != parties.length) return false;

    if (snapshot.containsKey('paymentEventCount') && snapshot.containsKey('payment_events')) {
      final peCount = snapshot['paymentEventCount'] as int;
      final paymentEvents = snapshot['payment_events'] as List;
      if (peCount != paymentEvents.length) return false;
    }

    return true;
  }

  Future<void> _cleanupHistoricalBackups(String basePath) async {
    try {
      final listResult = await _storage.ref('$basePath/historical').listAll();
      final items = listResult.items;
      if (items.length > 3) {
        // Sort by name (which includes timestamp)
        items.sort((a, b) => a.name.compareTo(b.name));
        // Delete oldest ones
        final toDeleteCount = items.length - 3;
        for (int i = 0; i < toDeleteCount; i++) {
          await items[i].delete();
        }
      }
    } catch (e) {
      // Don't fail the backup if cleanup fails
      debugPrint('Failed to cleanup historical backups: $e');
    }
  }

  /// Fetches metadata for the Cloud Backup Dashboard
  Future<Map<String, dynamic>> getCloudBackupMetadata() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');

    final latestPath = 'users/${user.uid}/backups/latest.json';
    final ref = _storage.ref(latestPath);
    
    // Fetch limited bytes if possible, but Firebase Storage requires downloading the whole file 
    // unless we use custom metadata headers. Since the file is small (<5MB), we download it to memory.
    final data = await ref.getData();
    if (data == null) throw Exception('No backup found.');

    final jsonString = utf8.decode(data);
    final snapshot = jsonDecode(jsonString) as Map<String, dynamic>;

    if (!_validateBackupMap(snapshot)) {
      throw Exception('Cloud backup metadata is invalid.');
    }

    return {
      'backupTimestamp': snapshot['backupTimestamp'],
      'schemaVersion': snapshot['schemaVersion'],
      'backupVersion': snapshot['backupVersion'],
      'transactionCount': snapshot['transactionCount'],
      'partyCount': snapshot['partyCount'],
      'sizeBytes': data.length,
    };
  }

  /// Restores the database from Firebase Storage (latest.json only)
  Future<void> restoreFromCloud() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');

    final latestPath = 'users/${user.uid}/backups/latest.json';
    final ref = _storage.ref(latestPath);
    
    final data = await ref.getData();
    if (data == null) throw Exception('No backup found.');

    final jsonString = utf8.decode(data);
    final snapshot = jsonDecode(jsonString) as Map<String, dynamic>;

    // 1. Validate
    if (!_validateBackupMap(snapshot)) {
      throw Exception('Downloaded backup failed validation. Restore aborted.');
    }

    final currentSchema = int.tryParse(await getSchemaVersion()) ?? 12;
    final backupSchema = int.tryParse('${snapshot['schemaVersion'] ?? ''}');
    if (backupSchema == null || backupSchema < 7 || backupSchema > currentSchema) {
      throw Exception('Unsupported backup schema version. Please update the app.');
    }

    // 2. Parse & normalize lists for backward compatibility across v7–v12 backups
    final transactionsList = List<Map<String, dynamic>>.from(
      (snapshot['transactions'] as List).map((item) {
        final m = Map<String, dynamic>.from(item as Map);
        m.putIfAbsent('operationType', () => 'general');
        m.putIfAbsent('legacyPaidBaseline', () => 0);
        return m;
      }),
    );
    final partiesList = List<Map<String, dynamic>>.from(snapshot['parties'] as List);
    
    // Fallback for Generation A/B backups that do not contain payment_events
    final paymentEventsList = snapshot.containsKey('payment_events') 
        ? List<Map<String, dynamic>>.from(snapshot['payment_events'] as List)
        : <Map<String, dynamic>>[];

    final businessProfile = snapshot['businessProfile'] != null 
        ? Map<String, dynamic>.from(snapshot['businessProfile'] as Map)
        : null;

    // 3. Create Emergency Local Backup
    await createEmergencyBackup();

    try {
      // 4. Safe Wipe and Batch Insert
      await _db.executeRestoreBatch(transactionsList, partiesList, paymentEventsList, businessProfile);
      await _db.mergeDuplicateParties();
      await _db.backfillUpfrontPaymentEvents();
      
      // 5. Cleanup and Record Success
      await deleteEmergencyBackup();
      await recordBackupDate();
    } catch (e) {
      throw Exception('Restore failed mid-insertion: $e');
    }
  }

  // ── EMERGENCY LOCAL BACKUP ──────────────────────────────────────────

  Future<File> _getEmergencyBackupFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final uid = _auth.currentUser?.uid ?? 'guest';
    final safeUid = uid.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File('${dir.path}/emergency_backup_$safeUid.json');
  }

  Future<void> createEmergencyBackup() async {
    final snapshot = await serializeDatabase();
    final jsonString = jsonEncode(snapshot);
    final file = await _getEmergencyBackupFile();
    await file.writeAsString(jsonString);
  }

  Future<bool> hasEmergencyBackup() async {
    final file = await _getEmergencyBackupFile();
    return await file.exists();
  }

  Future<void> deleteEmergencyBackup() async {
    final file = await _getEmergencyBackupFile();
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> recoverFromEmergencyBackup() async {
    final file = await _getEmergencyBackupFile();
    if (!await file.exists()) throw Exception('No emergency backup found.');

    final jsonString = await file.readAsString();
    final snapshot = jsonDecode(jsonString) as Map<String, dynamic>;

    final transactionsList = List<Map<String, dynamic>>.from(snapshot['transactions'] as List);
    final partiesList = List<Map<String, dynamic>>.from(snapshot['parties'] as List);
    final paymentEventsList = snapshot.containsKey('payment_events') 
        ? List<Map<String, dynamic>>.from(snapshot['payment_events'] as List)
        : <Map<String, dynamic>>[];
    final businessProfile = snapshot['businessProfile'] != null 
        ? Map<String, dynamic>.from(snapshot['businessProfile'] as Map)
        : null;

    await _db.executeRestoreBatch(transactionsList, partiesList, paymentEventsList, businessProfile);
    await deleteEmergencyBackup();
  }
}
