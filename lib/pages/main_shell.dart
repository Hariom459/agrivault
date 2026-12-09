import 'dart:async';

import 'package:agrivault/pages/history_page.dart';
import 'package:agrivault/pages/home_page.dart';
import 'package:agrivault/pages/market_insights_screen.dart';
import 'package:agrivault/pages/party_directory_page.dart';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/services/sync_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

/// Top-level 4-tab navigation shell for AgriVault's primary daily screens:
/// Home, History, People Ledger, and Market Insights.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final ValueNotifier<int> _refreshNotifier = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initSync();
  }

  Future<void> _initSync() async {
    final restored = await SyncService().initializeForCurrentUser();
    if (!mounted) return;
    if (restored) {
      await context.read<ProfileProvider>().loadProfile();
      _refreshNotifier.value++;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(SyncService().retryPendingSyncIfNeeded());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshNotifier.dispose();
    super.dispose();
  }

  void _onSelectTab(int index) {
    if (index == _currentIndex) {
      _refreshNotifier.value++;
      return;
    }
    setState(() => _currentIndex = index);
    if (index <= 2) {
      _refreshNotifier.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomePage(
            refreshNotifier: _refreshNotifier,
            onDataMutated: () => _refreshNotifier.value++,
          ),
          HistoryPage(
            showBackButton: false,
            refreshNotifier: _refreshNotifier,
          ),
          PartyDirectoryPage(
            showBackButton: false,
            refreshNotifier: _refreshNotifier,
          ),
          const MarketInsightsScreen(showBackButton: false),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : kPrimary.withValues(alpha: 0.14),
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onSelectTab,
          backgroundColor: theme.cardColor,
          indicatorColor: kPrimary.withValues(alpha: 0.16),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? kPrimary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.60),
            );
          }),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded, color: kPrimary),
              label: strings.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon:
                  const Icon(Icons.receipt_long_rounded, color: kPrimary),
              label: strings.navHistory,
            ),
            NavigationDestination(
              icon: const Icon(Icons.people_alt_outlined),
              selectedIcon:
                  const Icon(Icons.people_alt_rounded, color: kPrimary),
              label: strings.navPeople,
            ),
            NavigationDestination(
              icon: const Icon(Icons.query_stats_outlined),
              selectedIcon:
                  const Icon(Icons.query_stats_rounded, color: kPrimary),
              label: strings.navInsights,
            ),
          ],
        ),
      ),
    );
  }
}
