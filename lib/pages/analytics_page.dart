import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage>
    with SingleTickerProviderStateMixin {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Transaction> _transactions = [];
  bool _isLoading = true;
  bool _entranceComplete = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await _dbHelper.getTransactions();
    if (mounted) {
      setState(() {
        _transactions = data;
        _isLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _entranceComplete = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final grainSalesTotal = _transactions
        .where((t) => t.mode == TransactionMode.grainTrade && !t.isPurchase)
        .fold<double>(0, (sum, t) => sum + t.totalAmount);
    final grainPurchaseTotal = _transactions
        .where((t) => t.isPurchase)
        .fold<double>(0, (sum, t) => sum + t.totalAmount);
    final serviceTotal = _sumForMode(TransactionMode.cleaningPackaging);
    final netBalance = (grainSalesTotal + serviceTotal) - grainPurchaseTotal;
    final forecast = _forecastNextMonth();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(strings.businessViewTitle),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: kPrimary))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Summary tiles ──────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _AnimatedSummaryTile(
                          label: strings.grainSalesTile,
                          icon: Icons.arrow_upward_rounded,
                          targetValue: grainSalesTotal,
                          animate: _entranceComplete,
                          gradientColors: [
                            kPrimary.withValues(alpha: 0.14),
                            kPrimary.withValues(alpha: 0.02),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _AnimatedSummaryTile(
                          label: strings.grainPurchasesTile,
                          icon: Icons.arrow_downward_rounded,
                          targetValue: grainPurchaseTotal,
                          animate: _entranceComplete,
                          gradientColors: [
                            const Color(0xFF1E88E5).withValues(alpha: 0.14),
                            const Color(0xFF1E88E5).withValues(alpha: 0.02),
                          ],
                          valueColor: const Color(0xFF1E88E5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _AnimatedSummaryTile(
                          label: strings.cleaningWorkTile,
                          icon: Icons.inventory_2_outlined,
                          targetValue: serviceTotal,
                          animate: _entranceComplete,
                          gradientColors: [
                            kSuccessGreen.withValues(alpha: 0.14),
                            kSuccessGreen.withValues(alpha: 0.02),
                          ],
                          valueColor: kSuccessGreen,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _AnimatedSummaryTile(
                          label: strings.netTradeBalanceTile,
                          icon: Icons.balance_rounded,
                          targetValue: netBalance,
                          animate: _entranceComplete,
                          gradientColors: [
                            (netBalance >= 0 ? kSuccessGreen : kDangerRed)
                                .withValues(alpha: 0.12),
                            (netBalance >= 0 ? kSuccessGreen : kDangerRed)
                                .withValues(alpha: 0.02),
                          ],
                          valueColor: netBalance >= 0 ? kSuccessGreen : kDangerRed,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ── Bar chart ──────────────────────────────
                  AnimatedSlide(
                    offset: _entranceComplete
                        ? Offset.zero
                        : const Offset(0, 0.05),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    child: AnimatedOpacity(
                      opacity: _entranceComplete ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 500),
                      child: AgriCard(
                        radius: 14,
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  strings.monthlyCashFlowTitle,
                                  style: GoogleFonts.inter(
                                    color: kPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  strings.inThousands,
                                  style: GoogleFonts.inter(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.35),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 210,
                              child: BarChart(
                                BarChartData(
                                  borderData: FlBorderData(show: false),
                                  gridData: FlGridData(
                                    show: true,
                                    drawVerticalLine: false,
                                    getDrawingHorizontalLine: (_) => FlLine(
                                      color: theme.dividerColor.withValues(alpha: 0.35),
                                      strokeWidth: 1,
                                    ),
                                  ),
                                  barTouchData: BarTouchData(
                                    touchTooltipData: BarTouchTooltipData(
                                      getTooltipColor: (_) => kPrimaryDeep,
                                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                        final months = _getRecentMonths();
                                        final monthName = group.x < months.length
                                            ? months[group.x]
                                            : '';
                                        final inr = (rod.toY * 1000).round();
                                        return BarTooltipItem(
                                          '$monthName\n₹$inr',
                                          GoogleFonts.inter(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  titlesData: FlTitlesData(
                                    topTitles: const AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false)),
                                    rightTitles: const AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false)),
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 38,
                                        getTitlesWidget: (value, meta) {
                                          if (value == 0) {
                                            return const SizedBox.shrink();
                                          }
                                          return Text(
                                            '${value.toStringAsFixed(0)}k',
                                            style: GoogleFonts.inter(
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.40),
                                              fontSize: 10,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) {
                                          final months =
                                              _getRecentMonths();
                                          if (value.toInt() >= 0 &&
                                              value.toInt() <
                                                  months.length) {
                                            return Padding(
                                              padding:
                                                  const EdgeInsets.only(
                                                      top: 8.0),
                                              child: Text(
                                                months[value.toInt()],
                                                style: GoogleFonts.inter(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface
                                                      .withValues(
                                                          alpha: 0.5),
                                                  fontSize: 11,
                                                  fontWeight:
                                                      FontWeight.w500,
                                                ),
                                              ),
                                            );
                                          }
                                          return const SizedBox.shrink();
                                        },
                                      ),
                                    ),
                                  ),
                                  barGroups: _monthlyBars(),
                                ),
                                swapAnimationDuration:
                                    const Duration(milliseconds: 700),
                                swapAnimationCurve:
                                    Curves.easeOutCubic,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Forecast card ──────────────────────────
                  AnimatedSlide(
                    offset: _entranceComplete
                        ? Offset.zero
                        : const Offset(0, 0.08),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOut,
                    child: AnimatedOpacity(
                      opacity: _entranceComplete ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 650),
                      child: AgriCard(
                        radius: 14,
                        padding: const EdgeInsets.all(20),
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).cardColor,
                            kPrimary.withValues(alpha: 0.03),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                // Pulsing amber dot
                                const _PulsingDot(),
                                const SizedBox(width: 7),
                                Text(
                                  strings.nextMonthEstimateTitle,
                                  style: GoogleFonts.inter(
                                    color: kPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 14,
                                  color: kPrimary.withValues(alpha: 0.5),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '₹${forecast.toStringAsFixed(0)}',
                              style: GoogleFonts.inter(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.8,
                                color: kPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              strings.forecastDisclaimer,
                              style: GoogleFonts.inter(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.50),
                                fontSize: 12.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Grain mix breakdown ────────────────────
                  _buildGrainBreakdownCard(theme),
                ],
              ),
            ),
    );
  }

  Widget _buildGrainBreakdownCard(ThemeData theme) {
    final Map<String, double> byGrain = {};
    double grandTotal = 0;
    for (final t in _transactions) {
      byGrain[t.grainType] = (byGrain[t.grainType] ?? 0) + t.totalAmount;
      grandTotal += t.totalAmount;
    }
    final sorted = byGrain.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();

    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.of(context).topGrainsTitle,
            style: GoogleFonts.inter(
              color: kPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          if (top.isEmpty)
            Text(
              AppStrings.of(context).noGrainTxYet,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            )
          else
            ...top.map((entry) {
              final ratio = grandTotal > 0 ? (entry.value / grandTotal) : 0.0;
              final pct = (ratio * 100).toStringAsFixed(0);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            entry.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          '₹${entry.value.toStringAsFixed(0)} ($pct%)',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: kPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: kPrimary.withValues(alpha: 0.12),
                        valueColor: const AlwaysStoppedAnimation<Color>(kPrimary),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  double _sumForMode(TransactionMode mode) {
    return _transactions
        .where((t) => t.mode == mode)
        .fold(0, (sum, t) => sum + t.totalAmount);
  }

  List<String> _getRecentMonths() {
    final now = DateTime.now();
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return [
      for (var i = 5; i >= 0; i--)
        monthNames[DateTime(now.year, now.month - i).month - 1]
    ];
  }

  List<BarChartGroupData> _monthlyBars() {
    final monthlyTotals = <String, double>{};
    final now = DateTime.now();
    final keys = <String>[];
    for (var i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i);
      final key = '${month.year}-${month.month}';
      monthlyTotals[key] = 0;
      keys.add(key);
    }
    for (final t in _transactions) {
      if (t.isPurchase) continue;
      final key = '${t.date.year}-${t.date.month}';
      if (monthlyTotals.containsKey(key)) {
        monthlyTotals[key] = monthlyTotals[key]! + t.totalAmount;
      }
    }
    return keys.asMap().entries.map((entry) {
      final idx = entry.key;
      final key = entry.value;
      final value = (monthlyTotals[key] ?? 0) / 1000;
      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: value <= 0 ? 0.0 : value,
            gradient: LinearGradient(
              colors: [kPrimary, kPrimary.withValues(alpha: 0.5)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            width: 20,
            borderRadius: BorderRadius.circular(5),
          ),
        ],
      );
    }).toList();
  }

  double _forecastNextMonth() {
    final monthlyTotals = <String, double>{};
    // _transactions is ordered newest-first (date DESC), so keys preserve
    // most-recent-month-first order.
    for (final t in _transactions) {
      if (t.isPurchase) continue;
      final key = '${t.date.year}-${t.date.month}';
      monthlyTotals[key] = (monthlyTotals[key] ?? 0) + t.totalAmount;
    }
    if (monthlyTotals.isEmpty) return 0;
    final values = monthlyTotals.values.take(3).toList();
    return values.fold<double>(0, (sum, v) => sum + v) / values.length;
  }
}

/// Summary tile with animated count-up, icon, and gradient background.
class _AnimatedSummaryTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final double targetValue;
  final bool animate;
  final List<Color> gradientColors;
  final Color? valueColor;

  const _AnimatedSummaryTile({
    required this.label,
    required this.icon,
    required this.targetValue,
    required this.animate,
    required this.gradientColors,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valCol = valueColor ?? theme.colorScheme.onSurface;

    return AnimatedOpacity(
      opacity: animate ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      child: AgriCard(
        radius: 14,
        padding: const EdgeInsets.all(16),
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(icon, size: 18, color: valueColor ?? kPrimary),
              ],
            ),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: animate ? targetValue : 0,
              ),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return Text(
                  '₹${value.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: valCol,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated pulsing amber dot for forecast card header.
class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: kPrimary.withValues(alpha: 0.4 + 0.6 * _anim.value),
        ),
      ),
    );
  }
}
