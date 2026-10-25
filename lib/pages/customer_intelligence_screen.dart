import 'package:agrivault/models/customer_health_score.dart';
import 'package:agrivault/services/customer_intelligence_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
class CustomerIntelligenceScreen extends StatefulWidget {
  final int partyId;

  const CustomerIntelligenceScreen({super.key, required this.partyId});

  @override
  State<CustomerIntelligenceScreen> createState() => _CustomerIntelligenceScreenState();
}

class _CustomerIntelligenceScreenState extends State<CustomerIntelligenceScreen> {
  final CustomerIntelligenceService _service = CustomerIntelligenceService();
  CustomerHealthScore? _score;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadIntelligence();
  }

  Future<void> _loadIntelligence() async {
    final score = await _service.generateIntelligence(widget.partyId);
    if (mounted) {
      setState(() {
        _score = score;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Customer Intelligence'),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _score == null
              ? const Center(child: Text("Failed to load intelligence"))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderCard(theme).animate().fade(duration: 400.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                      const SizedBox(height: 16),
                      _buildMetricsCard(theme).animate().fade(duration: 400.ms, delay: 100.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                      const SizedBox(height: 16),
                      _buildRiskFactorsCard(theme).animate().fade(duration: 400.ms, delay: 200.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeaderCard(ThemeData theme) {
    Color statusColor;
    if (_score!.healthScore >= 90) {
      statusColor = kSuccessGreen;
    } else if (_score!.healthScore >= 75) {
      statusColor = kPrimary;
    } else if (_score!.healthScore >= 50) {
      statusColor = Colors.orange;
    } else {
      statusColor = kDangerRed;
    }

    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            'Health Score',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_score!.healthScore}',
            style: GoogleFonts.inter(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Text(
              _score!.healthStatus,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCard(ThemeData theme) {
    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Performance Metrics',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          _buildMetricRow(
            theme,
            'Total Business',
            '₹${_score!.totalBusinessVolume.toStringAsFixed(0)}',
            Icons.business_center_outlined,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            'Outstanding Amount',
            '₹${_score!.totalOutstanding.toStringAsFixed(0)}',
            Icons.money_off_outlined,
            valueColor: _score!.totalOutstanding > 0 ? kDangerRed : null,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            'Average Payment Delay',
            '${_score!.averagePaymentDelayDays} days',
            Icons.access_time_outlined,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            'Payment Completion',
            '${_score!.paymentCompletionRatio.toStringAsFixed(1)}%',
            Icons.check_circle_outline,
            valueColor: kPrimary,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            'Last Activity',
            _score!.lastTransactionDate != null
                ? DateFormat('dd MMM yyyy').format(_score!.lastTransactionDate!)
                : 'No transactions',
            Icons.event_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(ThemeData theme, String label, String value, IconData icon, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildRiskFactorsCard(ThemeData theme) {
    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Risk Factors',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          ..._score!.topRiskFactors.map((factor) {
            final isGood = factor == "No significant risk factors";
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isGood ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                    size: 18,
                    color: isGood ? kSuccessGreen : kDangerRed,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      factor,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                      ),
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
}
