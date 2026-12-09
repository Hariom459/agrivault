import 'package:agrivault/models/customer_health_score.dart';
import 'package:agrivault/services/customer_intelligence_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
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
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(strings.customerIntelligenceTitle),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _score == null
              ? Center(child: Text(strings.noTransactionsFound))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderCard(theme).animate().fade(duration: 400.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                      const SizedBox(height: 16),
                      _buildBreakdownCard(theme).animate().fade(duration: 400.ms, delay: 75.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                      const SizedBox(height: 16),
                      _buildMetricsCard(theme).animate().fade(duration: 400.ms, delay: 120.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                      const SizedBox(height: 16),
                      _buildRiskFactorsCard(theme).animate().fade(duration: 400.ms, delay: 180.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                    ],
                  ),
                ),
    );
  }

  String _localizedHealthStatus(AppStrings strings, String status) {
    if (!strings.isHindi) return status;
    switch (status) {
      case 'Premium Partner':
        return 'उत्कृष्ट साझेदार';
      case 'Trusted Partner':
        return 'विश्वसनीय साझेदार';
      case 'Standard Account':
        return 'सामान्य खाता';
      case 'Attention Needed':
        return 'ध्यान देने योग्य';
      case 'Action Required':
        return 'त्वरित कार्रवाई आवश्यक';
      default:
        return status;
    }
  }

  Widget _buildHeaderCard(ThemeData theme) {
    final strings = AppStrings.of(context);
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
            strings.healthScoreLabel,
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
              _localizedHealthStatus(strings, _score!.healthStatus),
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: statusColor.withValues(alpha: 0.18)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 17, color: statusColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _score!.statusReason,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      height: 1.45,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.80),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownCard(ThemeData theme) {
    final strings = AppStrings.of(context);
    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.scoreBreakdownLabel,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          _buildScoreBar(theme, strings.paymentDisciplineLabel, _score!.paymentDisciplinePoints, 40, kSuccessGreen),
          const SizedBox(height: 10),
          _buildScoreBar(theme, strings.businessVolumeLabel, _score!.revenuePoints, 30, kPrimary),
          const SizedBox(height: 10),
          _buildScoreBar(theme, strings.orderFrequencyLabel, _score!.frequencyPoints, 20, kPrimaryDeep),
          const SizedBox(height: 10),
          _buildScoreBar(theme, strings.relationshipAgeLabel, _score!.relationshipPoints, 10, Colors.blueGrey),
        ],
      ),
    );
  }

  Widget _buildScoreBar(ThemeData theme, String label, int points, int maxPoints, Color color) {
    final ratio = maxPoints > 0 ? (points / maxPoints).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
              ),
            ),
            Text(
              '$points / $maxPoints',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: color.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricsCard(ThemeData theme) {
    final strings = AppStrings.of(context);
    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.keyMetricsLabel,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          _buildMetricRow(
            theme,
            strings.businessVolumeLabel,
            '₹${_score!.totalBusinessVolume.toStringAsFixed(0)}',
            Icons.business_center_outlined,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            strings.isHindi ? 'बाकी राशि' : 'Outstanding Amount',
            '₹${_score!.totalOutstanding.toStringAsFixed(0)}',
            Icons.money_off_outlined,
            valueColor: _score!.totalOutstanding > 0 ? kDangerRed : null,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            strings.isHindi ? 'औसत भुगतान देरी' : 'Average Payment Delay',
            strings.isHindi
                ? '${_score!.averagePaymentDelayDays} दिन'
                : '${_score!.averagePaymentDelayDays} days',
            Icons.access_time_outlined,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            strings.isHindi ? 'भुगतान पूर्णता' : 'Payment Completion',
            '${_score!.paymentCompletionRatio.toStringAsFixed(1)}%',
            Icons.check_circle_outline,
            valueColor: kPrimary,
          ),
          const Divider(height: 24),
          _buildMetricRow(
            theme,
            strings.isHindi ? 'अंतिम गतिविधि' : 'Last Activity',
            _score!.lastTransactionDate != null
                ? DateFormat('dd MMM yyyy').format(_score!.lastTransactionDate!)
                : strings.noTransactionsYet,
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
    final strings = AppStrings.of(context);
    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.riskFactorsLabel,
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
