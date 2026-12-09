import 'dart:convert';
import 'package:http/http.dart' as http;

class MarketRegion {
  final String id;
  final String name;
  final String stateLabel;
  final double latitude;
  final double longitude;

  const MarketRegion({
    required this.id,
    required this.name,
    required this.stateLabel,
    required this.latitude,
    required this.longitude,
  });

  static const List<MarketRegion> presets = [
    MarketRegion(
      id: 'nagpur',
      name: 'Nagpur',
      stateLabel: 'Central India (MH)',
      latitude: 21.1458,
      longitude: 79.0882,
    ),
    MarketRegion(
      id: 'indore',
      name: 'Indore',
      stateLabel: 'Malwa Belt (MP)',
      latitude: 22.7196,
      longitude: 75.8577,
    ),
    MarketRegion(
      id: 'karnal',
      name: 'Karnal',
      stateLabel: 'North Grain Belt (HR)',
      latitude: 29.6857,
      longitude: 76.9905,
    ),
    MarketRegion(
      id: 'jaipur',
      name: 'Jaipur',
      stateLabel: 'Rajasthan (RJ)',
      latitude: 26.9124,
      longitude: 75.7873,
    ),
    MarketRegion(
      id: 'nashik',
      name: 'Nashik',
      stateLabel: 'West India (MH)',
      latitude: 19.9975,
      longitude: 73.7898,
    ),
    MarketRegion(
      id: 'lucknow',
      name: 'Lucknow',
      stateLabel: 'UP Grain Belt (UP)',
      latitude: 26.8467,
      longitude: 80.9462,
    ),
  ];
}

enum HarvestOutlookLevel {
  boom,
  stable,
  moistureWatch,
  droughtWatch,
  unavailable,
}

class HarvestOutlook {
  final HarvestOutlookLevel level;
  final String headline;
  final String summary;
  final String businessImpact;

  const HarvestOutlook({
    required this.level,
    required this.headline,
    required this.summary,
    required this.businessImpact,
  });
}

class GrainRateInfo {
  final String grain;
  final String season;
  final String mspPrice;
  final String note;

  const GrainRateInfo({
    required this.grain,
    required this.season,
    required this.mspPrice,
    required this.note,
  });
}

class PolicyItem {
  final String title;
  final String badge;
  final String details;

  const PolicyItem({
    required this.title,
    required this.badge,
    required this.details,
  });
}

class MarketInsightsReport {
  final MarketRegion region;
  final bool weatherAvailable;
  final String temperature;
  final String humidity;
  final String precipitation;
  final String soilTemp;
  final String soilMoisture;
  final String forecastRain7d;
  final String forecastTempRange7d;
  final String rainyDays7d;
  final HarvestOutlook outlook;
  final DateTime lastUpdated;
  final List<GrainRateInfo> grainRates;
  final List<PolicyItem> tradePolicies;
  final List<PolicyItem> governmentSchemes;

  const MarketInsightsReport({
    required this.region,
    required this.weatherAvailable,
    required this.temperature,
    required this.humidity,
    required this.precipitation,
    required this.soilTemp,
    required this.soilMoisture,
    required this.forecastRain7d,
    required this.forecastTempRange7d,
    required this.rainyDays7d,
    required this.outlook,
    required this.lastUpdated,
    required this.grainRates,
    required this.tradePolicies,
    required this.governmentSchemes,
  });
}

abstract class MarketInsightsService {
  Future<Map<String, String>> getInsights();
  Future<MarketInsightsReport> getFullReport({MarketRegion? region});
}

class OpenMeteoMarketInsightsService implements MarketInsightsService {
  static const List<GrainRateInfo> indiaMspRates = [
    GrainRateInfo(
      grain: 'Wheat (गेहूँ)',
      season: 'Rabi 2026–27 / 2027–28',
      mspPrice: '₹2,585 / ₹2,610',
      note: 'Govt. MSP per quintal; RMS 2027–28 raised to ₹2,610.',
    ),
    GrainRateInfo(
      grain: 'Paddy / Rice (धान)',
      season: 'Kharif 2026–27',
      mspPrice: '₹2,441 (Gr. A: ₹2,461)',
      note: 'Common & Grade A Paddy MSP per quintal.',
    ),
    GrainRateInfo(
      grain: 'Bajra (बाजरा)',
      season: 'Kharif 2026–27',
      mspPrice: '₹2,900',
      note: 'Pearl Millet official MSP per quintal.',
    ),
    GrainRateInfo(
      grain: 'Jowar / Sorghum (ज्वार)',
      season: 'Kharif 2026–27',
      mspPrice: '₹4,023 (Maldandi: ₹4,073)',
      note: 'Hybrid ₹4,023 & Maldandi ₹4,073 per quintal.',
    ),
    GrainRateInfo(
      grain: 'Maize (मक्का)',
      season: 'Kharif 2026–27',
      mspPrice: '₹2,410',
      note: 'Official MSP per quintal.',
    ),
    GrainRateInfo(
      grain: 'Chickpeas / Chana (चना)',
      season: 'Rabi 2026–27 / 2027–28',
      mspPrice: '₹5,875 / ₹5,958',
      note: 'Rabi pulse MSP per quintal.',
    ),
    GrainRateInfo(
      grain: 'Toor Dal / Tur (तुअर)',
      season: 'Kharif 2026–27',
      mspPrice: '₹8,450',
      note: 'Tur / Arhar pulse MSP per quintal.',
    ),
    GrainRateInfo(
      grain: 'Soybean (सोयाबीन)',
      season: 'Kharif 2026–27',
      mspPrice: '₹5,708',
      note: 'Yellow Soybean MSP per quintal.',
    ),
  ];

  static const List<PolicyItem> indiaTradePolicies = [
    PolicyItem(
      title: 'Wheat & Wheat Products',
      badge: 'Quota-Regulated',
      details:
          'Formally restricted for export to safeguard domestic food security, with calibrated DGFT export quota windows (such as 25 LMT wheat & G2G allocations) opened when buffer stocks and harvest arrivals are strong.',
    ),
    PolicyItem(
      title: 'Rice (Basmati & Non-Basmati)',
      badge: 'Active Exports',
      details:
          'Basmati rice enjoys steady global export demand. Non-basmati and GI-recognized rice shipments follow DGFT HSN 1006 classifications tied to domestic buffer comfort.',
    ),
    PolicyItem(
      title: 'Tur Dal & Pulses Imports',
      badge: 'Duty-Free Extended',
      details:
          'Free import policy for Tur (Pigeon Peas) and Urad extended by DGFT up to March 31, 2027 to maintain steady domestic availability and moderate dal prices.',
    ),
    PolicyItem(
      title: 'Chana (Chickpeas)',
      badge: 'Buffer Managed',
      details:
          'Domestic chana supplies and MSP support are actively stabilized through NAFED and NCCF buffer procurement around peak Rabi harvest arrivals.',
    ),
  ];

  static const List<PolicyItem> indiaSchemes = [
    PolicyItem(
      title: 'PM-KISAN',
      badge: 'Income Support',
      details:
          '₹6,000/year in three ₹2,000 DBT installments to eligible farmer families (approved for continuation from 2026–27 to 2030–31).',
    ),
    PolicyItem(
      title: 'e-NAM (National Agriculture Market)',
      badge: 'Digital Mandis',
      details:
          'Pan-India online trading portal linking 1,656+ APMC mandis for transparent bidding and competitive grain price discovery.',
    ),
    PolicyItem(
      title: 'PM-AASHA',
      badge: 'MSP Procurement',
      details:
          'Supports MSP procurement and price deficiency coverage for pulses and oilseeds via NAFED and NCCF to prevent distress selling.',
    ),
    PolicyItem(
      title: 'PMFBY (Fasal Bima Yojana)',
      badge: 'Crop Insurance',
      details:
          'Protects farmers against crop loss from drought, excess rain, or pests using satellite and AgriStack-linked claim verification.',
    ),
    PolicyItem(
      title: 'Agriculture Infrastructure Fund (AIF)',
      badge: 'Storage & Cleaning',
      details:
          'Interest subvention and credit support for warehouses, cold storage, and grain cleaning, grading & packaging units.',
    ),
  ];

  /// Computes a transparent, data-driven harvest and business outlook
  /// from actual weather & soil metrics.
  static HarvestOutlook evaluateHarvestOutlook({
    required double currentTempC,
    required double soilMoisture,
    required double totalRain7dMm,
    required double maxTemp7dC,
  }) {
    final rainStr = totalRain7dMm.toStringAsFixed(1);
    final moistureStr = soilMoisture.toStringAsFixed(3);
    final peakStr = maxTemp7dC.toStringAsFixed(1);

    if ((totalRain7dMm < 5.0 && soilMoisture < 0.15 && maxTemp7dC >= 35.0) ||
        (soilMoisture < 0.10 && totalRain7dMm < 3.0)) {
      return HarvestOutlook(
        level: HarvestOutlookLevel.droughtWatch,
        headline: 'Dry / Drought Stress Watch',
        summary:
            'Soil moisture is low ($moistureStr m³/m³) with minimal 7-day rain ($rainStr mm) and peak temperatures up to $peakStr °C.',
        businessImpact:
            'Yields may face moisture stress. Local mandi arrivals could tighten, supporting firmer grain prices—monitor credit exposure and stock procurement carefully.',
      );
    }

    if (totalRain7dMm >= 70.0 || soilMoisture >= 0.38) {
      return HarvestOutlook(
        level: HarvestOutlookLevel.moistureWatch,
        headline: 'Heavy Rain & High Moisture Watch',
        summary:
            '7-day rainfall is projected at $rainStr mm with elevated soil moisture ($moistureStr m³/m³).',
        businessImpact:
            'Wet conditions can delay harvest drying and raise grain moisture—expect higher demand for grain cleaning, sorting, and moisture-safe packaging.',
      );
    }

    if (soilMoisture >= 0.15 &&
        soilMoisture < 0.38 &&
        maxTemp7dC < 36.0 &&
        totalRain7dMm < 70.0) {
      return HarvestOutlook(
        level: HarvestOutlookLevel.boom,
        headline: 'Favorable Harvest & Trade Outlook',
        summary:
            'Balanced soil moisture ($moistureStr m³/m³), moderate 7-day peak ($peakStr °C), and $rainStr mm forecast rain support healthy crop growth.',
        businessImpact:
            'Conditions look supportive for a strong harvest and steady mandi arrivals, pointing to healthy grain trading and cleaning volume.',
      );
    }

    return HarvestOutlook(
      level: HarvestOutlookLevel.stable,
      headline: 'Stable Agricultural Conditions',
      summary:
          'Current temp ${currentTempC.toStringAsFixed(1)} °C, soil moisture $moistureStr m³/m³, and $rainStr mm rain expected over the next 7 days.',
      businessImpact:
          'No extreme weather stress indicated in the 7-day window; normal mandi arrivals and steady trade activity expected.',
    );
  }

  @override
  Future<MarketInsightsReport> getFullReport({MarketRegion? region}) async {
    final target = region ?? MarketRegion.presets.first;

    try {
      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=${target.latitude}&longitude=${target.longitude}'
        '&current=temperature_2m,relative_humidity_2m,precipitation'
        '&hourly=soil_temperature_0cm,soil_moisture_0_to_1cm'
        '&daily=temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max'
        '&forecast_days=7&timezone=auto',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final current = data['current'] as Map<String, dynamic>;
        final hourly = data['hourly'] as Map<String, dynamic>;
        final daily = data['daily'] as Map<String, dynamic>;

        final tempVal = (current['temperature_2m'] as num).toDouble();
        final humidityVal = (current['relative_humidity_2m'] as num?)?.toDouble();
        final precipVal = (current['precipitation'] as num).toDouble();

        int hourIdx = 0;
        final times = hourly['time'] as List?;
        final currentTime = current['time'] as String?;
        if (times != null && currentTime != null) {
          final prefix = currentTime.length >= 13
              ? currentTime.substring(0, 13)
              : currentTime;
          final matched =
              times.indexWhere((t) => t.toString().startsWith(prefix));
          if (matched >= 0) hourIdx = matched;
        }

        final soilTempVal =
            ((hourly['soil_temperature_0cm'] as List)[hourIdx] as num).toDouble();
        final soilMoistureVal =
            ((hourly['soil_moisture_0_to_1cm'] as List)[hourIdx] as num)
                .toDouble();

        final dailyRain = ((daily['precipitation_sum'] as List?) ?? [])
            .map((e) => (e as num?)?.toDouble() ?? 0.0)
            .toList();
        final dailyMax = ((daily['temperature_2m_max'] as List?) ?? [])
            .map((e) => (e as num?)?.toDouble() ?? tempVal)
            .toList();
        final dailyMin = ((daily['temperature_2m_min'] as List?) ?? [])
            .map((e) => (e as num?)?.toDouble() ?? tempVal)
            .toList();

        final totalRain7d = dailyRain.fold<double>(0.0, (a, b) => a + b);
        final rainyDays = dailyRain.where((r) => r >= 1.0).length;
        final maxTemp7d = dailyMax.isEmpty
            ? tempVal
            : dailyMax.reduce((a, b) => a > b ? a : b);
        final minTemp7d = dailyMin.isEmpty
            ? tempVal
            : dailyMin.reduce((a, b) => a < b ? a : b);

        final outlook = evaluateHarvestOutlook(
          currentTempC: tempVal,
          soilMoisture: soilMoistureVal,
          totalRain7dMm: totalRain7d,
          maxTemp7dC: maxTemp7d,
        );

        return MarketInsightsReport(
          region: target,
          weatherAvailable: true,
          temperature: '${tempVal.toStringAsFixed(1)} °C',
          humidity: humidityVal != null ? '${humidityVal.toStringAsFixed(0)}%' : '--',
          precipitation: '${precipVal.toStringAsFixed(1)} mm',
          soilTemp: '${soilTempVal.toStringAsFixed(1)} °C',
          soilMoisture: '${soilMoistureVal.toStringAsFixed(3)} m³/m³',
          forecastRain7d: '${totalRain7d.toStringAsFixed(1)} mm',
          forecastTempRange7d:
              '${minTemp7d.toStringAsFixed(0)}–${maxTemp7d.toStringAsFixed(0)} °C',
          rainyDays7d: '$rainyDays of 7 days',
          outlook: outlook,
          lastUpdated: DateTime.now(),
          grainRates: indiaMspRates,
          tradePolicies: indiaTradePolicies,
          governmentSchemes: indiaSchemes,
        );
      }
    } catch (_) {
      // Fall through to offline-safe report
    }

    return MarketInsightsReport(
      region: target,
      weatherAvailable: false,
      temperature: '-- °C',
      humidity: '--',
      precipitation: '-- mm',
      soilTemp: '-- °C',
      soilMoisture: '-- m³/m³',
      forecastRain7d: '-- mm',
      forecastTempRange7d: '-- °C',
      rainyDays7d: '--',
      outlook: const HarvestOutlook(
        level: HarvestOutlookLevel.unavailable,
        headline: 'Live Weather Unavailable',
        summary:
            'Could not reach Open-Meteo for the 7-day forecast. Check your internet connection and pull to refresh.',
        businessImpact:
            'Reference MSP rates, India EXIM policies, and government schemes remain available offline below.',
      ),
      lastUpdated: DateTime.now(),
      grainRates: indiaMspRates,
      tradePolicies: indiaTradePolicies,
      governmentSchemes: indiaSchemes,
    );
  }

  @override
  Future<Map<String, String>> getInsights() async {
    final report = await getFullReport();
    return {
      'Temperature': report.temperature,
      'Precipitation': report.precipitation,
      'Soil Temp': report.soilTemp,
      'Soil Moisture': report.soilMoisture,
      'Insight': '${report.outlook.headline}: ${report.outlook.businessImpact}',
      'Last Updated': report.lastUpdated.toIso8601String(),
    };
  }
}
