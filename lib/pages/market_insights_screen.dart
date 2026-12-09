import 'package:agrivault/services/market_insights_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/agri_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class MarketInsightsScreen extends StatefulWidget {
  final bool showBackButton;

  const MarketInsightsScreen({super.key, this.showBackButton = true});

  @override
  State<MarketInsightsScreen> createState() => _MarketInsightsScreenState();
}

class _MarketInsightsScreenState extends State<MarketInsightsScreen> {
  final MarketInsightsService _service = OpenMeteoMarketInsightsService();
  MarketRegion _selectedRegion = MarketRegion.presets.first;
  MarketInsightsReport? _report;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInsights();
  }

  Future<void> _loadInsights() async {
    if (mounted) setState(() => _isLoading = true);
    final report = await _service.getFullReport(region: _selectedRegion);
    if (mounted) {
      setState(() {
        _report = report;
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
        automaticallyImplyLeading: widget.showBackButton,
        title: Text(strings.marketInsightsTitle),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: strings.refresh,
            onPressed: _isLoading ? null : _loadInsights,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : RefreshIndicator(
              color: kPrimary,
              onRefresh: _loadInsights,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRegionSelector(theme),
                    const SizedBox(height: 16),
                    if (_report != null) ...[
                      _buildOutlookCard(theme, _report!)
                          .animate()
                          .fade(duration: 350.ms)
                          .slideY(begin: 0.04, curve: Curves.easeOutCubic),
                      const SizedBox(height: 16),
                      _buildWeatherCard(theme, _report!)
                          .animate()
                          .fade(duration: 350.ms, delay: 75.ms)
                          .slideY(begin: 0.04, curve: Curves.easeOutCubic),
                      const SizedBox(height: 22),
                      _buildSectionHeading(
                        theme,
                        strings.mspReferenceTitle,
                        strings.mspReferenceSub,
                      ),
                      const SizedBox(height: 10),
                      _buildGrainRatesCard(theme, _report!.grainRates),
                      const SizedBox(height: 22),
                      _buildSectionHeading(
                        theme,
                        strings.eximPolicyTitle,
                        strings.eximPolicySub,
                      ),
                      const SizedBox(height: 10),
                      ..._report!.tradePolicies
                          .map((item) => _buildPolicyCard(theme, item)),
                      const SizedBox(height: 14),
                      _buildSectionHeading(
                        theme,
                        strings.govtSchemesTitle,
                        strings.govtSchemesSub,
                      ),
                      const SizedBox(height: 10),
                      ..._report!.governmentSchemes
                          .map((item) => _buildPolicyCard(theme, item)),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildRegionSelector(ThemeData theme) {
    return AgriCard(
      radius: 13,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: kPrimary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<MarketRegion>(
                value: _selectedRegion,
                isExpanded: true,
                dropdownColor: theme.cardColor,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
                items: MarketRegion.presets.map((r) {
                  return DropdownMenuItem(
                    value: r,
                    child: Text('${r.name} — ${r.stateLabel}'),
                  );
                }).toList(),
                onChanged: (region) {
                  if (region != null && region.id != _selectedRegion.id) {
                    setState(() => _selectedRegion = region);
                    _loadInsights();
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutlookCard(ThemeData theme, MarketInsightsReport report) {
    final outlook = report.outlook;
    final Color accent;
    final IconData icon;
    switch (outlook.level) {
      case HarvestOutlookLevel.boom:
        accent = kSuccessGreen;
        icon = Icons.trending_up_rounded;
        break;
      case HarvestOutlookLevel.droughtWatch:
        accent = kDangerRed;
        icon = Icons.wb_sunny_outlined;
        break;
      case HarvestOutlookLevel.moistureWatch:
        accent = const Color(0xFFE65100);
        icon = Icons.water_drop_outlined;
        break;
      case HarvestOutlookLevel.stable:
        accent = kPrimary;
        icon = Icons.eco_outlined;
        break;
      case HarvestOutlookLevel.unavailable:
        accent = Colors.grey;
        icon = Icons.cloud_off_rounded;
        break;
    }

    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        colors: [
          theme.cardColor,
          accent.withValues(alpha: 0.06),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.of(context).isHindi
                          ? '7-दिवसीय फसल व व्यापार अनुमान'
                          : '7-DAY HARVEST & BUSINESS OUTLOOK',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      outlook.headline,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            outlook.summary,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              height: 1.45,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.22)),
            ),
            child: Text(
              outlook.businessImpact,
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.88),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherCard(ThemeData theme, MarketInsightsReport report) {
    final isHindi = AppStrings.of(context).isHindi;
    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isHindi
                    ? 'मौसम और मिट्टी (${report.region.name})'
                    : 'Weather & Soil (${report.region.name})',
                style: GoogleFonts.inter(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              Text(
                'Open-Meteo',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildInsightRow(
              theme, isHindi ? 'तापमान' : 'Temperature', report.temperature),
          const Divider(height: 20),
          _buildInsightRow(theme, isHindi ? 'आर्द्रता (नमी)' : 'Relative Humidity',
              report.humidity),
          const Divider(height: 20),
          _buildInsightRow(
              theme,
              isHindi ? 'वर्तमान वर्षा' : 'Current Precipitation',
              report.precipitation),
          const Divider(height: 20),
          _buildInsightRow(
              theme, isHindi ? 'मिट्टी का तापमान (0cm)' : 'Soil Temp (0cm)', report.soilTemp),
          const Divider(height: 20),
          _buildInsightRow(
              theme, isHindi ? 'मिट्टी की नमी' : 'Soil Moisture', report.soilMoisture),
          const Divider(height: 20),
          _buildInsightRow(theme, isHindi ? '7 दिन की कुल वर्षा' : '7-Day Rainfall Total',
              report.forecastRain7d),
          const Divider(height: 20),
          _buildInsightRow(theme, isHindi ? '7 दिन तापमान सीमा' : '7-Day Temp Range',
              report.forecastTempRange7d),
          const Divider(height: 20),
          _buildInsightRow(theme, isHindi ? 'बारिश वाले दिन (अगले 7 दिन)' : 'Rainy Days (Next 7d)',
              report.rainyDays7d),
          const Divider(height: 20),
          _buildInsightRow(
            theme,
            isHindi ? 'अंतिम अपडेट' : 'Last Updated',
            DateFormat('dd MMM yyyy, hh:mm a').format(report.lastUpdated),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(ThemeData theme, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }

  Widget _buildGrainRatesCard(ThemeData theme, List<GrainRateInfo> rates) {
    return AgriCard(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          for (var i = 0; i < rates.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rates[i].grain,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${rates[i].season} · ${rates[i].note}',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        rates[i].mspPrice,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: kPrimary,
                        ),
                      ),
                      Text(
                        AppStrings.of(context).isHindi
                            ? 'प्रति क्विंटल'
                            : 'per quintal',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.40),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (i < rates.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildPolicyCard(ThemeData theme, PolicyItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AgriCard(
        radius: 14,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.badge,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: kPrimaryDeep,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.details,
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.45,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
              ),
            ),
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
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: kPrimary,
          ),
        ),
      ],
    );
  }
}
