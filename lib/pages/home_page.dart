import 'dart:io';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:settings_ui/settings_ui.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

// ✨ ADDED: SingleTickerProviderStateMixin to enable animations
class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  // A key to control the Scaffold and open the drawer
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  final AuthService _authService = AuthService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Transaction> _transactions = [];
  Map<String, dynamic>? _localUser;
  bool _isLoading = true;

  // ✨ ADDED: Animation controller for the settings icon rotation
  late AnimationController _settingsIconController;

  @override
  void initState() {
    super.initState();
    _loadAllData();

    // Initialize the animation controller
    _settingsIconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    // Dispose the controller to prevent memory leaks
    _settingsIconController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    final transactionsData = await _dbHelper.getTransactions();
    final userEmail = _authService.currentUser?.email;
    Map<String, dynamic>? userData;

    if (userEmail != null) {
      userData = await _dbHelper.getUserByEmail(userEmail);
    }

    if (mounted) {
      setState(() {
        _transactions = transactionsData;
        _localUser = userData;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    await _dbHelper.deleteTransaction(transaction.date);
    _loadAllData();
  }

  // Helper widget to build the settings drawer
  Widget _buildSettingsDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFFF1E4D9),
      // ✨ UPDATED: Added a Column and SizedBox to create space at the top
      child: Column(
        children: [
          const SizedBox(height: 60), // This adds the space you requested
          Expanded(
            child: SettingsList(
              sections: [
                SettingsSection(
                  title: const Text('General'),
                  tiles: <SettingsTile>[
                    SettingsTile.switchTile(
                      onToggle: (value) {},
                      initialValue: false,
                      leading: const Icon(Icons.dark_mode_outlined),
                      title: const Text('Dark Mode'),
                    ),
                  ],
                ),
                SettingsSection(
                  title: const Text('About'),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: const Icon(Icons.info_outline),
                      title: const Text('About AgriVault'),
                      onPressed: (context) {},
                    ),
                    SettingsTile.navigation(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: const Text('Privacy Policy'),
                      onPressed: (context) {},
                    ),
                  ],
                ),
                SettingsSection(
                  title: const Text('Account'),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: const Icon(Icons.logout),
                      title: const Text('Sign Out'),
                      onPressed: (context) {
                        _authService.signOut();
                        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recentTransactions = _transactions.take(4).toList();
    final user = _authService.currentUser;
    final displayName = user?.displayName?.isNotEmpty == true ? user!.displayName : user?.email?.split('@').first ?? 'User';
    final companyName = _localUser?['companyName'] as String? ?? 'Your Company';

    final googlePhotoUrl = user?.photoURL;
    final localImagePath = _localUser?['profileImagePath'] as String?;
    ImageProvider profileImageProvider;

    if (localImagePath != null && File(localImagePath).existsSync()) {
      profileImageProvider = FileImage(File(localImagePath));
    } else if (googlePhotoUrl != null) {
      profileImageProvider = NetworkImage(googlePhotoUrl);
    } else {
      profileImageProvider = const AssetImage('lib/assets/user_icon.png');
    }

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildSettingsDrawer(),
      // This callback links the drawer's state to the animation
      onDrawerChanged: (isOpened) {
        if (isOpened) {
          _settingsIconController.forward();
        } else {
          _settingsIconController.reverse();
        }
      },
      backgroundColor: const Color(0xFFF1E4D9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // The icon is now wrapped in a RotationTransition
                  RotationTransition(
                    turns: Tween(begin: 0.0, end: 0.5).animate(_settingsIconController),
                    child: IconButton(
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: Color(0xFFC1793B),
                        size: 30,
                      ),
                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      tooltip: 'Settings',
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      await Navigator.pushNamed(context, '/info', arguments: 'home');
                      _loadAllData();
                    },
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFFDB944B),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundImage: profileImageProvider,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Hello, $displayName',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                companyName,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Color(0xFF252525)),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: const [BoxShadow(color: Color(0x3F000000), blurRadius: 4)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Create new entry',
                      style: TextStyle(color: Color(0xFFDB944B), fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 15),
                    Center(
                      child: GestureDetector(
                        onTap: () async {
                          await Navigator.pushNamed(context, '/transaction');
                          _loadAllData();
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 77,
                              height: 77,
                              decoration: const BoxDecoration(
                                color: Color(0xFFDB944B),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Image.asset('lib/assets/new_file.png', width: 28),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Self/Customer Entry',
                              style: TextStyle(color: Color(0xFFDB944B), fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'History',
                          style: TextStyle(color: Color(0xFFDB944B), fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (recentTransactions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text("No recent transactions.", style: TextStyle(color: Colors.grey)),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: recentTransactions.length,
                        itemBuilder: (context, index) {
                          final transaction = recentTransactions[index];
                          return RecentHistoryCard(
                            transaction: transaction,
                            onDelete: () => _deleteTransaction(transaction),
                          );
                        },
                      ),
                    const SizedBox(height: 10),
                    if (_transactions.length > 4)
                      GestureDetector(
                        onTap: () async {
                          await Navigator.pushNamed(context, '/history');
                          _loadAllData();
                        },
                        child: const Text(
                          'View more',
                          style: TextStyle(
                            color: Color(0xFFDB944B),
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                            decorationColor: Color(0xFFDB944B),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecentHistoryCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onDelete;

  const RecentHistoryCard({
    super.key,
    required this.transaction,
    required this.onDelete,
  });

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you sure?'),
        content: const Text('Do you want to permanently delete this transaction?'),
        actions: <Widget>[
          TextButton(
            child: const Text('No'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            child: const Text('Yes', style: TextStyle(color: Colors.red)),
            onPressed: () {
              onDelete();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          '/transaction_details',
          arguments: transaction,
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF9F6),
          border: Border.all(color: const Color(0xFFDB944B)),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: Color(0x3F000000), blurRadius: 2)],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(transaction.customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(DateFormat('dd MMM yyyy').format(transaction.date), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            Text('₹${transaction.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFDB944B))),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: () => _confirmDelete(context),
              tooltip: 'Delete Transaction',
            ),
          ],
        ),
      ),
    );
  }
}
