import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/services/sync_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:async';
import 'package:logger/logger.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final Logger _logger = Logger();

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled the sign-in
        return null;
      }
      
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      
      return await _auth.signInWithCredential(credential).timeout(const Duration(seconds: 15));

    } on FirebaseAuthException catch (e) {
      _logger.e("A Firebase error occurred during Google Sign-In: ${e.message}");
      // Rethrow the exception so the UI can display a specific error.
      rethrow;
    } catch (e) {
      _logger.e("A general error occurred during Google Sign-In: $e");
      // Throw a generic exception for other issues.
      throw Exception("An unexpected error occurred. Please try again.");
    }
  }

  Future<UserCredential?> registerWithEmailAndPassword(String email, String password) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(email: email, password: password).timeout(const Duration(seconds: 10));
      
      // ✨ IMPORTANT: Automatically send a verification email after registration.
      // This is crucial for the login page's verification check to work.
      await userCredential.user?.sendEmailVerification();
      
      return userCredential;
    } on FirebaseAuthException catch (e) {
      _logger.e("Registration failed: ${e.code} - ${e.message}");
      rethrow;
    } on TimeoutException {
      _logger.w('Registration timed out.');
      throw Exception("The request timed out. Please check your connection.");
    }
  }

  Future<UserCredential?> signInWithEmailAndPassword(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(email: email, password: password).timeout(const Duration(seconds: 10));
    } on FirebaseAuthException catch (e) {
      _logger.e("Sign-in failed: ${e.code} - ${e.message}");
      rethrow;
    } on TimeoutException {
      _logger.w('Sign-in attempt timed out.');
      throw Exception("The request timed out. Please check your connection.");
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email).timeout(const Duration(seconds: 10));
    } on FirebaseAuthException catch (e) {
      _logger.e("Password reset failed: ${e.code} - ${e.message}");
      rethrow;
    } on TimeoutException {
      _logger.w('Password reset request timed out.');
      throw Exception("The request timed out. Please check your connection.");
    }
  }

  Future<void> updateDisplayName(String name) async {
    try {
      await _auth.currentUser?.updateDisplayName(name);
      await _auth.currentUser?.reload();
    } catch (e) {
      _logger.e('Error updating display name: $e');
    }
  }

  Future<void> signOut() async {
    try {
      await SyncService().syncNow().timeout(const Duration(seconds: 3));
    } catch (_) {
      // Offline or timed out — unsynced edits stay safely in per-user SQLite.
    }
    SyncService().resetOnSignOut();
    await DatabaseHelper().closeDatabase();

    try {
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
    } catch (e) {
      _logger.e("Error signing out from Google: $e");
    }
    await _auth.signOut();
  }
}
