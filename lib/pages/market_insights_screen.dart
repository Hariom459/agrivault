import 'package:agrivault/services/market_insights_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MarketInsightsScreen extends StatefulWidget {
  const MarketInsightsScreen({super.key});

  @override
  State<MarketInsightsScreen> createState() => _MarketInsightsScreenState();
}

class _MarketInsightsScreenState extends State<MarketInsightsScreen> {
  final MarketInsightsService _service = OpenMeteoMarketInsightsService();
  Map<String, String>? _insights;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInsights();
  }

  Future<void> _loadInsights() async {
    final insights = await _service.getInsights();
    if (mounted) {
      setState(() {
        _insights = insights;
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
        title: const Text('Market Insights'),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Agricultural Weather & Soil Data',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Live data sourced from Open-Meteo for local conditions.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Weather Data Card
                  AgriCard(
                    radius: 14,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Conditions',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildInsightRow(theme, 'Temperature', _insights?['Temperature'] ?? '--'),
                        const Divider(height: 24),
                        _buildInsightRow(theme, 'Precipitation', _insights?['Precipitation'] ?? '--'),
                        const Divider(height: 24),
                        _buildInsightRow(theme, 'Soil Temp (0cm)', _insights?['Soil Temp'] ?? '--'),
                        const Divider(height: 24),
                        _buildInsightRow(theme, 'Soil Moisture', _insights?['Soil Moisture'] ?? '--'),
                        const Divider(height: 24),
                        _buildInsightRow(
                          theme,
                          'Last Updated',
                          _insights?['Last Updated'] != null
                              ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(_insights!['Last Updated']!))
                              : '--',
                        ),
                      ],
                    ),
                  ).animate().fade(duration: 400.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                  const SizedBox(height: 24),
                  
                  // Actionable Insight Card
                  AgriCard(
                    radius: 14,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.lightbulb_outline, color: Colors.orange, size: 24),
                            const SizedBox(width: 10),
                            Text(
                              'Agricultural Insight',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _insights?['Insight'] ?? 'No insights available.',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            height: 1.5,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ).animate().fade(duration: 400.ms, delay: 150.ms).slideY(begin: 0.05, curve: Curves.easeOutCubic),
                ],
              ),
            ),
    );
  }

  Widget _buildInsightRow(ThemeData theme, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: kPrimary,
          ),
        ),
      ],
    );
  }
}
