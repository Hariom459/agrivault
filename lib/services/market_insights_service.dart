import 'dart:convert';
import 'package:http/http.dart' as http;

abstract class MarketInsightsService {
  Future<Map<String, String>> getInsights();
}

class OpenMeteoMarketInsightsService implements MarketInsightsService {
  @override
  Future<Map<String, String>> getInsights() async {
    try {
      // Using a general central India location (Nagpur) as default since location is unavailable.
      final url = Uri.parse(
          'https://api.open-meteo.com/v1/forecast?latitude=21.1458&longitude=79.0882&current=temperature_2m,precipitation&hourly=soil_temperature_0cm,soil_moisture_0_to_1cm');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final current = data['current'];
        final hourly = data['hourly'];

        final temp = current['temperature_2m'].toString();
        final precip = current['precipitation'].toString();
        
        // Take the latest hourly soil data (index 0 corresponds to midnight, we can just take the current hour index or a safe value, actually open-meteo hourly array is huge. We can find the current hour or just take index 12 for midday)
        // A simpler approach is to use current data for everything, but soil is in hourly. Let's just grab the first available hourly value for today as a simple proxy.
        final soilTemp = hourly['soil_temperature_0cm'][0].toString();
        final soilMoisture = hourly['soil_moisture_0_to_1cm'][0].toString();

        double moistureVal = double.tryParse(soilMoisture) ?? 0.0;
        double tempVal = double.tryParse(temp) ?? 0.0;

        String insight;
        if (moistureVal > 0.3) {
          insight = "Soil moisture is high. Good for sowing water-intensive crops.";
        } else if (tempVal > 35) {
          insight = "High temperatures detected. Ensure adequate irrigation.";
        } else if ((double.tryParse(precip) ?? 0.0) > 5.0) {
          insight = "Heavy rainfall expected. Delay fertilizer application.";
        } else {
          insight = "Conditions are stable for general agricultural activities.";
        }

        return {
          "Temperature": "$temp °C",
          "Precipitation": "$precip mm",
          "Soil Temp": "$soilTemp °C",
          "Soil Moisture": "$soilMoisture m³/m³",
          "Insight": insight,
          "Last Updated": DateTime.now().toIso8601String(),
        };
      }
    } catch (e) {
      // Fallback in case of network error
    }

    return {
      "Temperature": "-- °C",
      "Precipitation": "-- mm",
      "Soil Temp": "-- °C",
      "Soil Moisture": "-- m³/m³",
      "Insight": "Unable to fetch live agricultural insights. Please check network.",
      "Last Updated": DateTime.now().toIso8601String(),
    };
  }
}
