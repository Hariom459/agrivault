import 'package:agrivault/services/database_helper.dart';
import 'package:logger/logger.dart'; // Import the logger package

class LocalAuthService {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  // ✨ ADDED: Create an instance of the logger
  final Logger _logger = Logger();

  // --- Local Registration ---
  // Saves user credentials to the local database.
  Future<bool> registerUser(String name, String email, String password) async {
    try {
      // First, check if a user with this email already exists to avoid duplicates.
      final existingUser = await _dbHelper.getUserByEmail(email);
      if (existingUser != null) {
        // A user with this email already exists.
        _logger.w('Warning: Email already registered locally.');
        return false;
      }

      // If the email is not taken, create the new user.
      await _dbHelper.createUser(name, email, password);
      return true;
    } catch (e) {
      _logger.e('Error during local registration: $e');
      return false;
    }
  }

  // --- Local Login ---
  // Verifies user credentials against the local database.
  Future<bool> loginUser(String email, String password) async {
    try {
      final user = await _dbHelper.getUserByEmail(email);

      // Check if a user with the given email exists.
      if (user == null) {
        _logger.w('Login failed: User not found.');
        return false;
      }

      // Check if the provided password matches the stored password.
      if (user['password'] == password) {
        // Passwords match, login is successful.
        return true;
      } else {
        // Passwords do not match.
        _logger.w('Login failed: Incorrect password.');
        return false;
      }
    } catch (e) {
      _logger.e('Error during local login: $e');
      return false;
    }
  }
}
