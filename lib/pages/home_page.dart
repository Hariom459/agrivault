import 'dart:async';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/pages/outstanding_payments_sheet.dart';
import 'package:agrivault/providers/locale_provider.dart';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/providers/theme_provider.dart';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/services/sync_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:agrivault/widgets/grain_refresh_loader.dart';
import 'package:agrivault/widgets/shimmer_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? onDataMutated;
  final ValueListenable<int>? refreshNotifier;

  const HomePage({
    super.key,
    this.onDataMutated,
    this.refreshNotifier,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final AuthService _authService = AuthService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Transaction> _transactions = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  int _pendingCount = 0; // R5: pending + partially_paid count for bell badge
  late AnimationController _settingsIconController;
  bool _entranceComplete = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
    widget.refreshNotifier?.addListener(_onExternalRefresh);
    _settingsIconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _entranceComplete = true);
    });
  }

  void _onExternalRefresh() {
    if (mounted) _loadAllData();
  }

  @override
  void dispose() {
    widget.refreshNotifier?.removeListener(_onExternalRefresh);
    _settingsIconController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData({bool showRefreshLoader = false}) async {
    if (showRefreshLoader && mounted) {
      setState(() => _isRefreshing = true);
    }

    final Future<void> minAnimationDelay = showRefreshLoader
        ? Future.delayed(const Duration(milliseconds: 520))
        : Future.value();

    final transactionsData = await _dbHelper.getTransactions();
    // R5: Load pending count (pending + partially_paid) for bell badge
    final pendingCount = await _dbHelper.getPendingCount();

    await minAnimationDelay;

    if (mounted) {
      setState(() {
        _transactions = transactionsData;
        _pendingCount = pendingCount;
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    if (transaction.id != null) {
      await _dbHelper.deleteTransactionById(transaction.id!);
    } else {
      await _dbHelper.deleteTransaction(transaction.date);
    }
    widget.onDataMutated?.call();
    await _loadAllData(showRefreshLoader: true);
  }

  Future<void> _openEntry(TransactionMode mode) async {
    final result =
        await Navigator.pushNamed(context, '/transaction', arguments: mode);
    if (result == true) {
      widget.onDataMutated?.call();
    }
    await _loadAllData(showRefreshLoader: result == true);
  }

  // ── Computed stats (Sales & Work Inflows vs Grain Purchases Outflows) ──
  double get _totalRevenue => _transactions
      .where((t) => t.isSaleOrService)
      .fold(0.0, (sum, t) => sum + t.totalAmount);

  double get _totalPurchases => _transactions
      .where((t) => t.isPurchase)
      .fold(0.0, (sum, t) => sum + t.totalAmount);

  double get _receivableOutstanding => _transactions
      .where((t) => t.isSaleOrService)
      .fold(0.0, (sum, t) => sum + (t.outstandingAmount ?? 0));

  int get _receivableCount => _transactions
      .where((t) =>
          t.isSaleOrService &&
          (t.paymentStatus == PaymentStatus.pending ||
              t.paymentStatus == PaymentStatus.partiallyPaid))
      .length;

  double get _payableOutstanding => _transactions
      .where((t) => t.isPurchase)
      .fold(0.0, (sum, t) => sum + (t.outstandingAmount ?? 0));

  int get _payableCount => _transactions
      .where((t) =>
          t.isPurchase &&
          (t.paymentStatus == PaymentStatus.pending ||
              t.paymentStatus == PaymentStatus.partiallyPaid))
      .length;

  int get _thisMonthCount {
    final now = DateTime.now();
    return _transactions
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .length;
  }

  double get _thisMonthRevenue {
    final now = DateTime.now();
    return _transactions
        .where((t) =>
            t.isSaleOrService &&
            t.date.year == now.year &&
            t.date.month == now.month)
        .fold(0.0, (sum, t) => sum + t.totalAmount);
  }

  double get _thisMonthPurchases {
    final now = DateTime.now();
    return _transactions
        .where((t) =>
            t.isPurchase &&
            t.date.year == now.year &&
            t.date.month == now.month)
        .fold(0.0, (sum, t) => sum + t.totalAmount);
  }

  // ── Settings Drawer ─────────────────────────────────────
  Widget _buildSettingsDrawer() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final profile = context.watch<ProfileProvider>();
    final strings = AppStrings.of(context);
    final user = _authService.currentUser;
    final displayName = profile.displayName?.isNotEmpty == true
        ? profile.displayName!
        : user?.email?.split('@').first ?? 'User';
    final companyName = profile.companyName ?? '';
    final profileImg = profile.userImage;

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
                  title: Text(strings.drawerGeneral),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.people_alt_outlined),
                      title: Text(strings.peopleLedgerTitle),
                      onPressed: (ctx) async {
                        await Navigator.pushNamed(ctx, '/parties');
                        if (mounted) await _loadAllData();
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.bar_chart_rounded),
                      title: Text(strings.businessCharts),
                      onPressed: (ctx) {
                        Navigator.pushNamed(ctx, '/analytics');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.backup_outlined),
                      title: Text(strings.backupRestore),
                      onPressed: (ctx) async {
                        await Navigator.pushNamed(ctx, '/backup');
                        if (mounted) {
                          widget.onDataMutated?.call();
                          await _loadAllData(showRefreshLoader: true);
                        }
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.file_download_outlined),
                      title: Text(strings.exportData),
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
                      title: Text(strings.darkModeLabel),
                    ),
                    SettingsTile.switchTile(
                      onToggle: (value) {
                        context.read<LocaleProvider>().setHindi(value);
                      },
                      initialValue: context.watch<LocaleProvider>().isHindi,
                      leading: _drawerIcon(Icons.translate_rounded),
                      title: Text(strings.hindiLanguageLabel),
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.query_stats_rounded),
                      title: Text(strings.marketInsightsTitle),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/market_insights');
                      },
                    ),
                  ],
                ),
                SettingsSection(
                  title: Text(strings.drawerAbout),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.info_outline),
                      title: Text(strings.aboutAgrivault),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/about');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.privacy_tip_outlined),
                      title: Text(strings.termsPrivacy),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/terms');
                      },
                    ),
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.code_rounded),
                      title: Text(strings.technologyUsed),
                      onPressed: (context) {
                        Navigator.pushNamed(context, '/tech');
                      },
                    ),
                  ],
                ),
                SettingsSection(
                  title: Text(strings.drawerAccount),
                  tiles: <SettingsTile>[
                    SettingsTile.navigation(
                      leading: _drawerIcon(Icons.logout, danger: true),
                      title: Text(
                        strings.signOut,
                        style: GoogleFonts.inter(
                          color: kDangerRed.withValues(alpha: 0.85),
                        ),
                      ),
                      onPressed: (ctx) async {
                        final confirmed = await showDialog<bool>(
                          context: ctx,
                          builder: (dialogCtx) => AlertDialog(
                            title: Text(strings.signOutTitle),
                            content: Text(strings.signOutMessage),
                            actions: [
                              TextButton(
                                child: Text(strings.cancel),
                                onPressed: () =>
                                    Navigator.of(dialogCtx).pop(false),
                              ),
                              TextButton(
                                child: Text(strings.signOut,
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
    final strings = AppStrings.of(context);
    final profile = context.watch<ProfileProvider>();
    final user = _authService.currentUser;
    final displayName = profile.displayName?.isNotEmpty == true
        ? profile.displayName!
        : user?.email?.split('@').first ?? 'User';
    final companyName = profile.companyName ?? '';
    final profileImageProvider = profile.userImage;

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
      body: Stack(
        children: [
          SafeArea(
            child: RefreshIndicator(
              color: kPrimary,
              onRefresh: () async {
                unawaited(context.read<SyncService>().retryPendingSyncIfNeeded());
                await _loadAllData(showRefreshLoader: true);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                                onPaymentUpdated: () {
                                  widget.onDataMutated?.call();
                                  _loadAllData(showRefreshLoader: true);
                                },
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
                      strings.helloGreeting(displayName),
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
                    const SizedBox(height: 8),
                    const _SyncStatusPill(),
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
                        Row(
                          children: [
                            Expanded(
                              child: _StatCell(
                                label: strings.thisMonth,
                                value: _isLoading
                                    ? '—'
                                    : '₹${_formatAmount(_thisMonthRevenue)}',
                                sub: _isLoading
                                    ? ''
                                    : _thisMonthPurchases > 0
                                        ? '${strings.boughtSummary(_formatAmount(_thisMonthPurchases))} · ${strings.entriesCount(_thisMonthCount)}'
                                        : strings.entriesCount(_thisMonthCount),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: kPrimary.withValues(alpha: 0.15),
                            ),
                            Expanded(
                              child: _StatCell(
                                label: strings.totalRevenue,
                                value: _isLoading
                                    ? '—'
                                    : '₹${_formatAmount(_totalRevenue)}',
                                sub: _totalPurchases > 0
                                    ? '${strings.purchasesLabel}: ₹${_formatAmount(_totalPurchases)}'
                                    : strings.sinceDayOne,
                                alignRight: true,
                              ),
                            ),
                          ],
                        ),
                        if (!_isLoading && _totalPurchases > 0) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: kPrimary.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${strings.netLabel} (${strings.totalRevenue} − ${strings.purchasesLabel})',
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                Text(
                                  '${(_totalRevenue - _totalPurchases) < 0 ? '-' : ''}₹${_formatAmount((_totalRevenue - _totalPurchases).abs())}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: (_totalRevenue - _totalPurchases) >= 0
                                        ? kSuccessGreen
                                        : kDangerRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (!_isLoading && _receivableOutstanding > 0) ...[
                          const SizedBox(height: 10),
                          _buildDueBanner(
                            color: kDangerRed,
                            label: strings.toReceiveCount(_receivableCount),
                            amount: _receivableOutstanding,
                          ),
                        ],
                        if (!_isLoading && _payableOutstanding > 0) ...[
                          const SizedBox(height: 8),
                          _buildDueBanner(
                            color: const Color(0xFF1E88E5),
                            label: strings.toPayCount(_payableCount),
                            amount: _payableOutstanding,
                          ),
                        ],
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
                          strings.startNewEntry,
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
                                  title: strings.grainTradeTitle,
                                  subtitle: strings.grainTradeSub,
                                  icon: Icons.grain_rounded,
                                  onTap: () =>
                                      _openEntry(TransactionMode.grainTrade),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: EntryChoiceCard(
                                  title: strings.cleaningWorkTitle,
                                  subtitle: strings.cleaningWorkSub,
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
                                strings.recentActivity,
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
                                    widget.onDataMutated?.call();
                                    _loadAllData();
                                  },
                                  child: Row(
                                    children: [
                                      Text(
                                        strings.seeAll,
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
                                  strings.noTransactionsYet,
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
                                  strings.noTransactionsSub,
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
                                  onReturn: (updated) {
                                    if (updated) widget.onDataMutated?.call();
                                    _loadAllData(showRefreshLoader: updated);
                                  },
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
    ),
          GrainRefreshOverlay(visible: _isRefreshing),
        ],
      ),
    );
  }

  Widget _buildDueBanner({
    required Color color,
    required String label,
    required double amount,
  }) {
    return GestureDetector(
      onTap: () async {
        await OutstandingPaymentsSheet.show(
          context,
          onPaymentUpdated: () {
            widget.onDataMutated?.call();
            _loadAllData(showRefreshLoader: true);
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.account_balance_wallet_outlined,
                    size: 15, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Text(
                  '₹${amount.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 16, color: color),
              ],
            ),
          ],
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
  final ValueChanged<bool>? onReturn;

  const RecentHistoryCard({
    super.key,
    required this.transaction,
    required this.onDelete,
    this.onReturn,
  });

  void _confirmDelete(BuildContext context) {
    final strings = AppStrings.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.deleteTxTitle),
        content: Text(strings.deleteTxMessage),
        actions: <Widget>[
          TextButton(
            child: Text(strings.cancel),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            child: Text(strings.delete, style: TextStyle(color: kDangerRed)),
            onPressed: () {
              onDelete();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  // Mode-specific chip color (Purchase uses distinct indigo/blue for Cash Out)
  Color get _modeColor {
    if (transaction.isPurchase) return const Color(0xFF1E88E5);
    return transaction.mode == TransactionMode.grainTrade
        ? kPrimary
        : kSuccessGreen;
  }

  IconData get _modeIcon {
    if (transaction.isPurchase) return Icons.arrow_downward_rounded;
    return transaction.mode == TransactionMode.grainTrade
        ? Icons.grain_rounded
        : Icons.inventory_2_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);
    final modeTitle = transaction.tradeDirection != null
        ? '${strings.modeLabel(transaction.mode)} · ${strings.tradeDirectionLabel(transaction.tradeDirection!)}'
        : strings.modeLabel(transaction.mode);

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.pushNamed(
          context,
          '/transaction_details',
          arguments: transaction,
        );
        onReturn?.call(result == true);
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
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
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
                          modeTitle,
                          style: GoogleFonts.inter(
                            color: _modeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (transaction.paymentStatus != null)
                        _RecentPaymentChip(status: transaction.paymentStatus!),
                      Text(
                        DateFormat('dd MMM yyyy').format(transaction.date),
                        style: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.45),
                            fontSize: 11),
                        overflow: TextOverflow.ellipsis,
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
                  '${transaction.isPurchase ? '-' : ''}₹${transaction.totalAmount.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: transaction.isPurchase
                          ? const Color(0xFF1E88E5)
                          : kPrimary),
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

class _RecentPaymentChip extends StatelessWidget {
  final PaymentStatus status;
  const _RecentPaymentChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final Color color;
    switch (status) {
      case PaymentStatus.paid:
        color = kSuccessGreen;
        break;
      case PaymentStatus.pending:
        color = const Color(0xFFF59E0B);
        break;
      case PaymentStatus.partiallyPaid:
        color = const Color(0xFFE65100);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        strings.paymentStatusLabel(status),
        style: GoogleFonts.inter(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SyncStatusPill extends StatelessWidget {
  const _SyncStatusPill();

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncService>();
    final strings = AppStrings.of(context);
    if (sync.state == SyncState.idle) {
      return const SizedBox.shrink();
    }

    final Color color;
    final String label;
    final Widget icon;
    final bool canTapRetry = sync.state == SyncState.savedLocally;

    switch (sync.state) {
      case SyncState.savedLocally:
        color = kPrimaryDeep;
        label = sync.lastError != null
            ? strings.syncSavedWaiting
            : strings.syncSavedSoon;
        icon = Icon(Icons.cloud_upload_outlined, size: 13, color: color);
        break;
      case SyncState.syncing:
        color = kPrimary;
        label = strings.syncSyncing;
        icon = SizedBox(
          width: 11,
          height: 11,
          child: CircularProgressIndicator(
            strokeWidth: 1.8,
            color: color,
          ),
        );
        break;
      case SyncState.synced:
        color = kSuccessGreen;
        final timeStr = sync.lastSyncedAt != null
            ? DateFormat('hh:mm a').format(sync.lastSyncedAt!)
            : '';
        label = strings.syncSyncedAt(timeStr);
        icon = Icon(Icons.cloud_done_outlined, size: 13, color: color);
        break;
      case SyncState.idle:
        return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: canTapRetry ? () => sync.syncNow(force: true) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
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
