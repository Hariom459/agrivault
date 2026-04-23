\import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/pages/first_page.dart';
import 'package:agrivault/pages/home_page.dart';
import 'package:agrivault/pages/info_page.dart';
import 'package:agrivault/pages/login_page.dart';
import 'package:agrivault/pages/register_page.dart';
import 'package:agrivault/pages/tran_page.dart';
import 'package:agrivault/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:agrivault/pages/history_page.dart';
import 'package:agrivault/pages/transaction_details_page.dart';
import 'package:agrivault/pages/forget_password_page.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/pages/splash_screen.dart';
import 'package:agrivault/providers/profile_provider.dart'; // Add this import
import 'package:provider/provider.dart'; // Add this import

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // This makes the ProfileProvider available to all descendant widgets.
    return ChangeNotifierProvider(
      // ✨ FIX: Corrected the create method to properly instantiate the provider.
      create: (context) => ProfileProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: const SplashScreen(),
        routes: {
          '/login': (context) => const LoginPage(),
          '/register': (context) => const RegisterPage(),
          '/forget_password': (context) => const ForgetPasswordPage(),
          '/home': (context) => const HomePage(),
          '/history': (context) => const HistoryPage(),
          '/transaction': (context) => TransactionPage(onSave: (transaction) async {
            await DatabaseHelper().createTransaction(transaction);
          }),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/info') {
            final fromPage = settings.arguments as String? ?? 'home';
            return MaterialPageRoute(
              builder: (context) => InfoPage(fromPage: fromPage),
            );
          }
          if (settings.name == '/transaction_details') {
            final transaction = settings.arguments as Transaction;
            return MaterialPageRoute(
              builder: (context) => TransactionDetailsPage(transaction: transaction),
            );
          }
          return null;
        },
      ),
    );
  }
}

// The AuthWrapper remains the same.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return const HomePage();
        }
        return const FirstPage();
      },
    );
  }
}
