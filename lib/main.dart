import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/pages/analytics_page.dart';
import 'package:agrivault/pages/backup_page.dart';
import 'package:agrivault/pages/export_page.dart';
import 'package:agrivault/pages/first_page.dart';
import 'package:agrivault/pages/forget_password_page.dart';
import 'package:agrivault/pages/history_page.dart';
import 'package:agrivault/pages/info_page.dart';
import 'package:agrivault/pages/login_page.dart';
import 'package:agrivault/pages/main_shell.dart';
import 'package:agrivault/pages/party_directory_page.dart';
import 'package:agrivault/pages/register_page.dart';
import 'package:agrivault/pages/settings_info_page.dart';
import 'package:agrivault/pages/splash_screen.dart';
import 'package:agrivault/pages/tran_page.dart';
import 'package:agrivault/pages/transaction_details_page.dart';
import 'package:agrivault/pages/customer_intelligence_screen.dart';
import 'package:agrivault/pages/market_insights_screen.dart';
import 'package:agrivault/providers/locale_provider.dart';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/providers/theme_provider.dart';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/services/sync_service.dart';
import 'package:agrivault/theme/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ProfileProvider()),
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        ChangeNotifierProvider(create: (context) => LocaleProvider()),
        ChangeNotifierProvider.value(value: SyncService()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeProvider.themeMode,
          initialRoute: '/splash',
          routes: {
            '/splash': (context) => const SplashScreen(),
            '/': (context) => const AuthWrapper(),
            '/login': (context) => const LoginPage(),
            '/register': (context) => const RegisterPage(),
            '/forget_password': (context) => const ForgetPasswordPage(),
            '/home': (context) => const MainShell(),
            '/history': (context) => const HistoryPage(),
            '/analytics': (context) => const AnalyticsPage(),
            '/parties': (context) => const PartyDirectoryPage(),
            '/backup': (context) => const BackupPage(),
            '/export': (context) => const ExportPage(),
            '/about': (context) =>
                const SettingsInfoPage(kind: SettingsInfoKind.about),
            '/terms': (context) =>
                const SettingsInfoPage(kind: SettingsInfoKind.terms),
            '/tech': (context) =>
                const SettingsInfoPage(kind: SettingsInfoKind.tech),
            '/market_insights': (context) => const MarketInsightsScreen(),
            '/transaction': (context) {
              final mode = ModalRoute.of(context)?.settings.arguments
                      as TransactionMode? ??
                  TransactionMode.general;
              return TransactionPage(
                mode: mode,
                onSave: (transaction) async {
                  await DatabaseHelper().createTransaction(transaction);
                },
              );
            },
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
                builder: (context) =>
                    TransactionDetailsPage(transaction: transaction),
              );
            }
            if (settings.name == '/party_ledger') {
              final party = settings.arguments as Party;
              return MaterialPageRoute(
                builder: (context) => PartyLedgerPage(party: party),
              );
            }
            if (settings.name == '/customer_intelligence') {
              final partyId = settings.arguments as int;
              return MaterialPageRoute(
                builder: (context) => CustomerIntelligenceScreen(partyId: partyId),
              );
            }
            if (settings.name == '/edit_transaction') {
              final transaction = settings.arguments as Transaction;
              return MaterialPageRoute(
                builder: (context) => TransactionPage(
                  mode: transaction.mode,
                  existingTransaction: transaction,
                  onSave: (updated) async {
                    await DatabaseHelper().updateTransaction(updated);
                  },
                ),
              );
            }
            return null;
          },
        ),
      ),
    );
  }
}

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
          return const MainShell();
        }
        return const FirstPage();
      },
    );
  }
}
