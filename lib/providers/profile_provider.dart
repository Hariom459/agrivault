import 'dart:io';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:flutter/material.dart';

class ProfileProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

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

  ProfileProvider() {
    // Load the user's profile as soon as the app starts
    loadProfile();
  }

  Future<void> loadProfile() async {
    _isLoading = true;
    notifyListeners();

    final user = _authService.currentUser;
    if (user != null) {
      // Fetch data from Firebase Auth
      _googlePhotoUrl = user.photoURL;
      _displayName = user.displayName;
      _email = user.email;

      // Fetch custom data from the local database
      await _dbHelper.ensureUserProfile(
        email: user.email!,
        name: user.displayName,
      );
      final userData = await _dbHelper.getUserByEmail(user.email!);
      if (userData != null) {
        _profileImagePath = userData['profileImagePath'];
        _companyName = userData['companyName'];
      }
    }

    _isLoading = false;
    // Notify all listening widgets that the data has been updated
    notifyListeners();
  }

  // Helper method to get the correct ImageProvider
  ImageProvider get userImage {
    if (_profileImagePath != null && _profileImagePath!.isNotEmpty) {
      return FileImage(File(_profileImagePath!));
    } else if (_googlePhotoUrl != null && _googlePhotoUrl!.isNotEmpty) {
      return NetworkImage(_googlePhotoUrl!);
    } else {
      return const AssetImage('lib/assets/user_icon.png');
    }
  }
}
