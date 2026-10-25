import 'dart:io';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/pages/outstanding_payments_sheet.dart';
import 'package:agrivault/providers/theme_provider.dart';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:agrivault/widgets/shimmer_card.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final AuthService _authService = AuthService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Transaction> _transactions = [];
  Map<String, dynamic>? _localUser;
  bool _isLoading = true;
  int _pendingCount = 0; // R5: pending + partially_paid count for bell badge
  late AnimationController _settingsIconController;
  bool _entranceComplete = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
    _settingsIconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _entranceComplete = true);
    });
  }

  @override
  void dispose() {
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
    // R5: Load pending count (pending + partially_paid) for bell badge
    final pendingCount = await _dbHelper.getPendingCount();
    if (mounted) {
      setState(() {
        _transactions = transactionsData;
        _localUser = userData;
        _pendingCount = pendingCount;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    if (transaction.id != null) {
      await _dbHelper.deleteTransactionById(transaction.id!);
    } else {
      await _dbHelper.deleteTransaction(transaction.date);
    }
    _loadAllData();
  }

  Future<void> _openEntry(TransactionMode mode) async {
    await Navigator.pushNamed(context, '/transaction', arguments: mode);
    _loadAllData();
  }

  // ── Computed stats ──────────────────────────────────────
  double get _totalRevenue =>
      _transactions.fold(0.0, (sum, t) => sum + t.totalAmount);

  int get _thisMonthCount {
    final now = DateTime.now();
    return _transactions
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .length;
  }

  double get _thisMonthRevenue {
    final now = DateTime.now();
    return _transactions
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .fold(0.0, (sum, t) => sum + t.totalAmount);
  }

  // ── Settings Drawer ─────────────────────────────────────
  Widget _buildSettingsDrawer() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = _authService.currentUser;
    final displayName = user?.displayName?.isNotEmpty == true
        ? user!.displayName!
        : user?.email?.split('@').first ?? 'User';
    final companyName = _localUser?['companyName'] as String? ?? '';

    final googlePhotoUrl = user?.photoURL;
    final localImagePath = _localUser?['profileImagePath'] as String?;
    ImageProvider profileImg;
    if (localImagePath != null && File(localImagePath).existsSync()) {
      profileImg = FileImage(File(localImagePath));
    } else if (googlePhotoUrl != null) {
      profileImg = NetworkImage(googlePhotoUrl);
    } else {
      profileImg = const AssetImage('lib/assets/user_icon.png');
    }

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          // ── Drawer header with gradient ─────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
            decoration: const BoxDecoration(
              gradient: kPrimaryGradient,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar with white ring
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundImage: profileImg,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  displayName,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (companyName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    companyName,
                    style: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (user?.email != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    user!.email!,
                    style: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 11.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // ── Settings tiles ──────────────────────────────
          Expanded(
            child: SettingsList(
              sections: [
                SettingsSection(
                  title: const Text('General'),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.people_alt_outlined),
                      title: const Text('People Ledger'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/parties');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.bar_chart_rounded),
                      title: const Text('Business Charts'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/analytics');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.backup_outlined),
                      title: const Text('Backup & Restore'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/backup');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.file_download_outlined),
                      title: const Text('Export Data'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/export');
                      },
                    ),
                    SettingsTile.switchTile(
                      onToggle: (value) {
                        context.read<ThemeProvider>().setDarkMode(value);
                      },
                      initialValue: context.watch<ThemeProvider>().isDarkMode,
                      leading: _drawerIcon(isDark
                          ? Icons.dark_mode
                          : Icons.dark_mode_outlined),
                      title: const Text('Dark Mode'),
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.query_stats_rounded),
                      title: const Text('Market Insights'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/market_insights');
                      },
                    ),
                  ],
                ),
                SettingsSection(
                  title: const Text('About'),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.info_outline),
                      title: const Text('About AgriVault'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/about');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.privacy_tip_outlined),
                      title: const Text('Terms & Privacy'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/terms');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.code_rounded),
                      title: const Text('Technology Used'),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/tech');
                      },
                    ),
                  ],
                ),
                SettingsSection(
                  title: const Text('Account'),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.logout, danger: true),
                      title: Text(
                        'Sign Out',
                        style: GoogleFonts.inter(
                          color: kDangerRed.withValues(alpha: 0.85),
                        ),
                      ),
                      onPressed: (ctx) async {
                        final confirmed = await showDialog<bool>(
                          context: ctx,
                          builder: (dialogCtx) => AlertDialog(
                            title: const Text('Sign out?'),
                            content: const Text(
                                'You will be returned to the login screen.'),
                            actions: [
                              TextButton(
                                child: const Text('Cancel'),
                                onPressed: () =>
                                    Navigator.of(dialogCtx).pop(false),
                              ),
                              TextButton(
                                child: Text('Sign out',
                                    style: TextStyle(color: kDangerRed)),
                                onPressed: () =>
                                    Navigator.of(dialogCtx).pop(true),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await _authService.signOut();
                          if (mounted) {
                            Navigator.of(context)
                                .pushNamedAndRemoveUntil('/', (route) => false);
                          }
                        }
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

  /// Builds an icon inside an amber-pill container for drawer tiles.
  Widget _drawerIcon(IconData icon, {bool danger = false}) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: danger
            ? kDangerRed.withValues(alpha: 0.10)
            : kPrimary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        size: 18,
        color: danger ? kDangerRed : kPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recentTransactions = _transactions.take(4).toList();
    final user = _authService.currentUser;
    final displayName = user?.displayName?.isNotEmpty == true
        ? user!.displayName
        : user?.email?.split('@').first ?? 'User';
    final companyName = _localUser?['companyName'] as String? ?? '';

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
      onDrawerChanged: (isOpened) {
        if (isOpened) {
          _settingsIconController.forward();
        } else {
          _settingsIconController.reverse();
        }
      },
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top bar ─────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RotationTransition(
                    turns:
                        Tween(begin: 0.0, end: 0.25).animate(_settingsIconController),
                    child: IconButton(
                      icon: const Icon(Icons.menu_rounded, size: 26),
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.72),
                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      tooltip: 'Menu',
                    ),
                  ),
                  // ── Bell badge + Profile ─────────────────────
                  Row(
                    children: [
                      // R5: Bell badge — pending + partially_paid only
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            icon: Icon(
                              _pendingCount > 0
                                  ? Icons.notifications_rounded
                                  : Icons.notifications_none_rounded,
                              size: 26,
                              color: _pendingCount > 0
                                  ? kDangerRed
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.50),
                            ),
                            onPressed: () async {
                              await OutstandingPaymentsSheet.show(
                                context,
                                onPaymentUpdated: _loadAllData,
                              );
                            },
                            tooltip: 'Outstanding Payments',
                          ),
                          if (_pendingCount > 0)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: kDangerRed,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 17,
                                  minHeight: 17,
                                ),
                                child: Text(
                                  '$_pendingCount',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 2),
                      GestureDetector(
                        onTap: () async {
                          await Navigator.pushNamed(context, '/info',
                              arguments: 'home');
                          _loadAllData();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: kPrimary, width: 2),
                            boxShadow: const [kShadowLg],
                          ),
                          child: CircleAvatar(
                            radius: 22,
                            backgroundImage: profileImageProvider,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // ── Greeting ─────────────────────────────────
              AnimatedOpacity(
                opacity: _entranceComplete ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, $displayName 👋',
                      style: GoogleFonts.inter(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (companyName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        companyName,
                        style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.50)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ── Stats hero card ──────────────────────────
              AnimatedSlide(
                offset: _entranceComplete ? Offset.zero : const Offset(0, 0.06),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: _entranceComplete ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOut,
                  child: AgriCard(
                    radius: 16,
                    padding: const EdgeInsets.all(18),
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).cardColor,
                        kPrimary.withValues(alpha: 0.04),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    child: Column(
                      children: [
                        // Divider between greeting meta and stats
                        Row(
                          children: [
                            Expanded(
                              child: _StatCell(
                                label: 'This Month',
                                value: _isLoading
                                    ? '—'
                                    : '₹${_formatAmount(_thisMonthRevenue)}',
                                sub: _isLoading
                                    ? ''
                                    : '$_thisMonthCount entries',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: kPrimary.withValues(alpha: 0.15),
                            ),
                            Expanded(
                              child: _StatCell(
                                label: 'Total Revenue',
                                value: _isLoading
                                    ? '—'
                                    : '₹${_formatAmount(_totalRevenue)}',
                                sub: 'Since day one',
                                alignRight: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // ── New Entry card ───────────────────────────
              AnimatedSlide(
                offset: _entranceComplete ? Offset.zero : const Offset(0, 0.08),
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: _entranceComplete ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOut,
                  child: AgriCard(
                    radius: 16,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'START NEW ENTRY',
                          style: GoogleFonts.inter(
                              color: kPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8),
                        ),
                        const SizedBox(height: 14),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: EntryChoiceCard(
                                  title: 'Grain Trade',
                                  subtitle: 'Buy or sell stock',
                                  icon: Icons.grain_rounded,
                                  onTap: () =>
                                      _openEntry(TransactionMode.grainTrade),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: EntryChoiceCard(
                                  title: 'Cleaning Work',
                                  subtitle: 'Clean, pack, medicine',
                                  icon: Icons.inventory_2_outlined,
                                  onTap: () => _openEntry(
                                      TransactionMode.cleaningPackaging),
                                ),
                              ),
                            ],
                          ).animate().fade(duration: 400.ms, delay: 100.ms).slideY(begin: 0.1, curve: Curves.easeOutCubic),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // ── Recent Activity card ─────────────────────
              AnimatedSlide(
                offset: _entranceComplete ? Offset.zero : const Offset(0, 0.10),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: _entranceComplete ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOut,
                  child: AgriCard(
                    radius: 16,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Column(
                      children: [
                        // Header
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Recent activity',
                                style: GoogleFonts.inter(
                                    color: kPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700),
                              ),
                              if (_transactions.isNotEmpty)
                                GestureDetector(
                                  onTap: () async {
                                    await Navigator.pushNamed(
                                        context, '/history');
                                    _loadAllData();
                                  },
                                  child: Row(
                                    children: [
                                      Text(
                                        'See all',
                                        style: GoogleFonts.inter(
                                          color: kPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 11,
                                          color: kPrimary),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Content
                        if (_isLoading)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: const ShimmerList(count: 3, cardHeight: 68),
                          )
                        else if (recentTransactions.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 20),
                            child: Column(
                              children: [
                                Icon(Icons.receipt_long_outlined,
                                    size: 44,
                                    color: kPrimary.withValues(alpha: 0.3)),
                                const SizedBox(height: 10),
                                Text(
                                  'No transactions yet',
                                  style: GoogleFonts.inter(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap Start New Entry to record your first deal',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.32),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: recentTransactions.length,
                            itemBuilder: (context, index) {
                              final transaction = recentTransactions[index];
                              return _StaggeredHistoryItem(
                                index: index,
                                entranceComplete: _entranceComplete,
                                child: RecentHistoryCard(
                                  transaction: transaction,
                                  onDelete: () =>
                                      _deleteTransaction(transaction),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    }
    return amount.toStringAsFixed(0);
  }
}

// ── Stat cell for the hero card ──────────────────────────────────
class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final bool alignRight;

  const _StatCell({
    required this.label,
    required this.value,
    this.sub = '',
    this.alignRight = false,
  });

  @override
  Widget build(BuildContext context) {
    final align =
        alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Padding(
      padding: EdgeInsets.only(
        left: alignRight ? 16 : 0,
        right: alignRight ? 0 : 16,
      ),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.50),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          if (sub.isNotEmpty)
            Text(
              sub,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.38),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Staggered list item animation ────────────────────────────────
class _StaggeredHistoryItem extends StatelessWidget {
  final int index;
  final bool entranceComplete;
  final Widget child;

  const _StaggeredHistoryItem({
    required this.index,
    required this.entranceComplete,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: entranceComplete ? Offset.zero : const Offset(0.06, 0),
      duration: Duration(milliseconds: 380 + (index * 55)),
      curve: Curves.easeOut,
      child: AnimatedOpacity(
        opacity: entranceComplete ? 1.0 : 0.0,
        duration: Duration(milliseconds: 380 + (index * 55)),
        curve: Curves.easeOut,
        child: child,
      ),
    );
  }
}

// ── Recent history card ───────────────────────────────────────────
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
        content:
            const Text('Do you want to permanently delete this transaction?'),
        actions: <Widget>[
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            child:
                Text('Delete', style: TextStyle(color: kDangerRed)),
            onPressed: () {
              onDelete();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  // Mode-specific chip color
  Color get _modeColor => transaction.mode == TransactionMode.grainTrade
      ? kPrimary
      : kSuccessGreen;

  IconData get _modeIcon => transaction.mode == TransactionMode.grainTrade
      ? Icons.grain_rounded
      : Icons.inventory_2_outlined;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          '/transaction_details',
          arguments: transaction,
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: theme.cardColor,
          border: Border(
            left: BorderSide(color: _modeColor, width: 3.5),
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: isDark ? [] : [kShadowSm],
        ),
        child: Row(
          children: [
            // Mode icon badge
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _modeColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(_modeIcon, color: _modeColor, size: 18),
            ),
            const SizedBox(width: 12),

            // Info — takes all available space, never overflows
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.customerName,
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: theme.colorScheme.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      // Mode chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: _modeColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          transaction.mode.label,
                          style: GoogleFonts.inter(
                            color: _modeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          DateFormat('dd MMM yyyy').format(transaction.date),
                          style: GoogleFonts.inter(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.45),
                              fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Amount + delete — fixed-width trailing column
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '₹${transaction.totalAmount.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: kPrimary),
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () => _confirmDelete(context),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.delete_outline,
                      color: kDangerRed.withValues(alpha: 0.65),
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Entry choice card ─────────────────────────────────────────────
class EntryChoiceCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const EntryChoiceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  State<EntryChoiceCard> createState() => _EntryChoiceCardState();
}

class _EntryChoiceCardState extends State<EntryChoiceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border.all(
                color: kPrimary.withValues(alpha: 0.20), width: 1),
            borderRadius: BorderRadius.circular(13),
            boxShadow: Theme.of(context).brightness == Brightness.dark
                ? []
                : [kShadowSm],
          ),
          child: Column(
            children: [
              // Icon circle with gradient
              DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: kPrimaryGradient,
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Icon(widget.icon, color: Colors.white, size: 28),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.title.toUpperCase(),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: kPrimaryDeep,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.48),
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
