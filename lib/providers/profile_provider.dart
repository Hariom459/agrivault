import 'dart:async';
import 'dart:io';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  StreamSubscription<User?>? _authSubscription;

  // --- Profile Data ---
  String? _profileImagePath;
  String? get profileImagePath => _profileImagePath;

  String? _googlePhotoUrl;
  String? get googlePhotoUrl => _googlePhotoUrl;

  // ✨ ADDED: Properties for user's name, company, and email
  String? _displayName;
  String? get displayName => _displayName;

  String? _companyName;
  String? get companyName => _companyName;

  String? _email;
  String? get email => _email;

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  Future<void>? _activeLoad;
  bool _pendingReload = false;

  ProfileProvider() {
    // authStateChanges emits the current user immediately and on every sign-in/out.
    _authSubscription = _authService.authStateChanges.listen((_) {
      loadProfile();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> loadProfile() async {
    if (_activeLoad != null) {
      _pendingReload = true;
      await _activeLoad;
      if (!_pendingReload) return;
    }
    do {
      _pendingReload = false;
      final future = _performLoadProfile();
      _activeLoad = future;
      try {
        await future;
      } finally {
        if (identical(_activeLoad, future)) {
          _activeLoad = null;
        }
      }
    } while (_pendingReload);
  }

  Future<void> _performLoadProfile() async {
    _isLoading = true;
    notifyListeners();

    final user = _authService.currentUser;
    if (user != null) {
      // Fetch data from Firebase Auth
      _googlePhotoUrl = user.photoURL;
      _displayName = user.displayName;
      _email = user.email;
      _profileImagePath = null;
      _companyName = null;

      // Fetch custom data from the local database
      final email = user.email;
      if (email != null && email.isNotEmpty) {
        await _dbHelper.ensureUserProfile(
          email: email,
          name: user.displayName,
        );
        final userData = await _dbHelper.getUserByEmail(email);
        if (userData != null) {
          _profileImagePath = userData['profileImagePath'] as String?;
          _companyName = userData['companyName'] as String?;
        }
      }
    } else {
      _profileImagePath = null;
      _googlePhotoUrl = null;
      _displayName = null;
      _companyName = null;
      _email = null;
    }

    _isLoading = false;
    // Notify all listening widgets that the data has been updated
    notifyListeners();
  }

  // Helper method to get the correct ImageProvider
  ImageProvider get userImage {
    if (_profileImagePath != null &&
        _profileImagePath!.isNotEmpty &&
        File(_profileImagePath!).existsSync()) {
      return FileImage(File(_profileImagePath!));
    } else if (_googlePhotoUrl != null && _googlePhotoUrl!.isNotEmpty) {
      return NetworkImage(_googlePhotoUrl!);
    } else {
      return const AssetImage('lib/assets/user_icon.png');
    }
  }
}
