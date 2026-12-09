import 'dart:async';

import 'package:agrivault/services/backup_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum SyncState {
  idle,
  savedLocally,
  syncing,
  synced,
}

/// Abstraction over persistence/cloud operations so [SyncService] can be
/// unit-tested without Firebase platform channels.
abstract class SyncAdapter {
  String? get currentUid;
  Future<String?> getMetadata(String key);
  Future<void> setMetadata(String key, String value);
  Future<int> getTransactionCount();
  Future<void> uploadToCloud();
  Future<bool> hasCloudBackup();
  Future<void> restoreFromCloud();
}

class DefaultSyncAdapter implements SyncAdapter {
  final DatabaseHelper _db = DatabaseHelper();
  final BackupService _backup = BackupService();

  @override
  String? get currentUid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getMetadata(String key) => _db.getMetadata(key);

  @override
  Future<void> setMetadata(String key, String value) =>
      _db.setMetadata(key, value);

  @override
  Future<int> getTransactionCount() async {
    final list = await _db.getTransactions();
    return list.length;
  }

  @override
  Future<void> uploadToCloud() => _backup.uploadToCloud();

  @override
  Future<bool> hasCloudBackup() async {
    try {
      await _backup.getCloudBackupMetadata();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> restoreFromCloud() => _backup.restoreFromCloud();
}

/// WhatsApp-style offline-first sync coordinator.
///
/// Every local SQLite mutation saves instantly on-device and marks `syncPending`.
/// When online, changes are debounced and uploaded automatically to the signed-in
/// user's private Firebase Storage path (`users/<uid>/backups/latest.json`).
class SyncService extends ChangeNotifier {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;

  SyncService._internal()
      : _adapter = DefaultSyncAdapter(),
        debounceDuration = const Duration(seconds: 2) {
    DatabaseHelper.onLocalMutation = markDirtyAndScheduleSync;
  }

  @visibleForTesting
  SyncService.forTesting(
    this._adapter, {
    this.debounceDuration = const Duration(milliseconds: 50),
  });

  final SyncAdapter _adapter;
  final Duration debounceDuration;

  SyncState _state = SyncState.idle;
  DateTime? _lastSyncedAt;
  String? _lastError;
  Timer? _debounceTimer;
  bool _isSyncing = false;
  String? _initializedUid;

  SyncState get state => _state;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;
  bool get hasPendingSync => _state == SyncState.savedLocally;

  /// Initializes sync state for the active user. If their local DB is empty
  /// and a cloud backup exists for their UID, restores it automatically.
  /// Returns `true` if cloud data was restored into the local DB.
  Future<bool> initializeForCurrentUser() async {
    final uid = _adapter.currentUid;
    if (uid == null) {
      resetOnSignOut();
      return false;
    }
    if (_initializedUid == uid && _state != SyncState.idle) {
      return false;
    }
    _initializedUid = uid;
    _lastError = null;

    try {
      final pending = await _adapter.getMetadata('syncPending');
      final lastRaw = await _adapter.getMetadata('lastSyncedAt');
      _lastSyncedAt = lastRaw != null ? DateTime.tryParse(lastRaw) : null;

      final localCount = await _adapter.getTransactionCount();
      if (localCount == 0 && pending != '1') {
        final hasCloud = await _adapter.hasCloudBackup();
        if (hasCloud) {
          _state = SyncState.syncing;
          notifyListeners();
          await _adapter.restoreFromCloud();
          final now = DateTime.now();
          await _adapter.setMetadata('syncPending', '0');
          await _adapter.setMetadata('lastSyncedAt', now.toIso8601String());
          _lastSyncedAt = now;
          _state = SyncState.synced;
          notifyListeners();
          return true;
        }
      }

      if (pending == '1') {
        _state = SyncState.savedLocally;
        notifyListeners();
        unawaited(syncNow());
      } else if (_lastSyncedAt != null || localCount == 0) {
        _state = _lastSyncedAt != null ? SyncState.synced : SyncState.idle;
        notifyListeners();
      }
    } catch (e) {
      _lastError = e.toString();
      if (_state == SyncState.syncing) {
        _state = SyncState.savedLocally;
      }
      notifyListeners();
    }
    return false;
  }

  /// Marks the active user's DB as having local changes awaiting upload,
  /// and schedules a debounced background sync.
  void markDirtyAndScheduleSync() {
    if (_adapter.currentUid == null) return;
    _lastError = null;
    _state = SyncState.savedLocally;
    notifyListeners();

    // Persist dirty marker asynchronously without blocking UI
    unawaited(_persistPendingFlag());

    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDuration, () {
      unawaited(syncNow());
    });
  }

  Future<void> _persistPendingFlag() async {
    try {
      await _adapter.setMetadata('syncPending', '1');
    } catch (_) {
      // Safe to ignore if DB is closing during sign-out
    }
  }

  /// Immediately uploads pending local changes if a user is signed in.
  Future<bool> syncNow({bool force = false}) async {
    if (_isSyncing) return false;
    final uid = _adapter.currentUid;
    if (uid == null) return false;

    if (!force && _state != SyncState.savedLocally) {
      final pending = await _adapter.getMetadata('syncPending');
      if (pending != '1') return true;
    }

    _debounceTimer?.cancel();
    _isSyncing = true;
    _state = SyncState.syncing;
    _lastError = null;
    notifyListeners();

    try {
      await _adapter.uploadToCloud();
      final now = DateTime.now();
      await _adapter.setMetadata('syncPending', '0');
      await _adapter.setMetadata('lastSyncedAt', now.toIso8601String());
      _lastSyncedAt = now;
      _state = SyncState.synced;
      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (e) {
      _lastError = 'Waiting for network';
      _state = SyncState.savedLocally;
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  /// Retries syncing if local changes are still pending (e.g., on app resume
  /// or pull-to-refresh).
  Future<void> retryPendingSyncIfNeeded() async {
    if (_adapter.currentUid == null) return;
    final pending = await _adapter.getMetadata('syncPending');
    if (pending == '1' || _state == SyncState.savedLocally) {
      await syncNow(force: true);
    }
  }

  /// Resets in-memory sync state when signing out.
  void resetOnSignOut() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _isSyncing = false;
    _initializedUid = null;
    _lastSyncedAt = null;
    _lastError = null;
    _state = SyncState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
