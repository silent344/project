import 'package:flutter/material.dart';

class HourlyWeatherPoint {
  final DateTime time;
  final double temperatureC;
  final int weatherCode;
  final int precipitationProbability;

  const HourlyWeatherPoint({
    required this.time,
    required this.temperatureC,
    required this.weatherCode,
    this.precipitationProbability = 0,
  });

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'temperatureC': temperatureC,
        'weatherCode': weatherCode,
        'precipitationProbability': precipitationProbability,
      };

  factory HourlyWeatherPoint.fromJson(Map<String, dynamic> json) {
    return HourlyWeatherPoint(
      time: DateTime.tryParse(json['time']?.toString() ?? '') ?? DateTime.now(),
      temperatureC: (json['temperatureC'] as num?)?.toDouble() ?? 0.0,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      precipitationProbability:
          (json['precipitationProbability'] as num?)?.toInt() ?? 0,
    );
  }
}

class DailyWeatherPoint {
  final DateTime date;
  final double maxTempC;
  final double minTempC;
  final int weatherCode;
  final int precipitationProbabilityMax;

  const DailyWeatherPoint({
    required this.date,
    required this.maxTempC,
    required this.minTempC,
    required this.weatherCode,
    this.precipitationProbabilityMax = 0,
  });

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'maxTempC': maxTempC,
        'minTempC': minTempC,
        'weatherCode': weatherCode,
        'precipitationProbabilityMax': precipitationProbabilityMax,
      };

  factory DailyWeatherPoint.fromJson(Map<String, dynamic> json) {
    return DailyWeatherPoint(
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      maxTempC: (json['maxTempC'] as num?)?.toDouble() ?? 0.0,
      minTempC: (json['minTempC'] as num?)?.toDouble() ?? 0.0,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      precipitationProbabilityMax:
          (json['precipitationProbabilityMax'] as num?)?.toInt() ?? 0,
    );
  }
}

class WeatherCityResult {
  final String name;
  final String country;
  final String region;
  final double latitude;
  final double longitude;

  const WeatherCityResult({
    required this.name,
    required this.country,
    this.region = '',
    required this.latitude,
    required this.longitude,
  });

  String get displayName {
    final parts = [
      name,
      if (region.isNotEmpty && region != name) region,
      if (country.isNotEmpty) country,
    ];
    return parts.join(', ');
  }

  factory WeatherCityResult.fromGeocodingJson(Map<String, dynamic> json) {
    return WeatherCityResult(
      name: json['name']?.toString() ?? 'Unknown',
      country: json['country']?.toString() ?? '',
      region: json['admin1']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class WeatherSnapshot {
  final String locationName;
  final double latitude;
  final double longitude;
  final double temperatureC;
  final double apparentTempC;
  final int humidity;
  final double windSpeedKmh;
  final int weatherCode;
  final bool isDay;
  final DateTime fetchedAt;
  final List<HourlyWeatherPoint> hourly;
  final List<DailyWeatherPoint> daily;

  const WeatherSnapshot({
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.temperatureC,
    required this.apparentTempC,
    required this.humidity,
    required this.windSpeedKmh,
    required this.weatherCode,
    required this.isDay,
    required this.fetchedAt,
    this.hourly = const [],
    this.daily = const [],
  });

  String get conditionLabel => describeWmoCode(weatherCode);

  double? get todayHighC => daily.isNotEmpty ? daily.first.maxTempC : null;
  double? get todayLowC => daily.isNotEmpty ? daily.first.minTempC : null;

  String get spokenSummary {
    final high = todayHighC != null ? 'High ${todayHighC!.round()} degrees' : '';
    final low = todayLowC != null ? 'low ${todayLowC!.round()} degrees' : '';
    final range = [high, low].where((s) => s.isNotEmpty).join(', ');
    return 'Weather in $locationName is $conditionLabel, '
        'currently ${temperatureC.round()} degrees Celsius. '
        'Feels like ${apparentTempC.round()} degrees with $humidity percent humidity.'
        '${range.isNotEmpty ? ' Today: $range.' : ''}';
  }

  Map<String, dynamic> toJson() => {
        'locationName': locationName,
        'latitude': latitude,
        'longitude': longitude,
        'temperatureC': temperatureC,
        'apparentTempC': apparentTempC,
        'humidity': humidity,
        'windSpeedKmh': windSpeedKmh,
        'weatherCode': weatherCode,
        'isDay': isDay,
        'fetchedAt': fetchedAt.toIso8601String(),
        'hourly': hourly.map((e) => e.toJson()).toList(),
        'daily': daily.map((e) => e.toJson()).toList(),
      };

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) {
    final rawHourly = json['hourly'] as List<dynamic>? ?? const [];
    final rawDaily = json['daily'] as List<dynamic>? ?? const [];
    return WeatherSnapshot(
      locationName: json['locationName']?.toString() ?? 'Current Location',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      temperatureC: (json['temperatureC'] as num?)?.toDouble() ?? 0.0,
      apparentTempC: (json['apparentTempC'] as num?)?.toDouble() ?? 0.0,
      humidity: (json['humidity'] as num?)?.toInt() ?? 0,
      windSpeedKmh: (json['windSpeedKmh'] as num?)?.toDouble() ?? 0.0,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      isDay: json['isDay'] as bool? ?? true,
      fetchedAt:
          DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime.now(),
      hourly: rawHourly
          .whereType<Map<String, dynamic>>()
          .map(HourlyWeatherPoint.fromJson)
          .toList(),
      daily: rawDaily
          .whereType<Map<String, dynamic>>()
          .map(DailyWeatherPoint.fromJson)
          .toList(),
    );
  }

  static WeatherSnapshot fromOpenMeteoJson(
    Map<String, dynamic> json, {
    required String locationName,
    required double latitude,
    required double longitude,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final current = json['current'] as Map<String, dynamic>? ?? const {};

    final hourlyMap = json['hourly'] as Map<String, dynamic>? ?? const {};
    final hTimes = (hourlyMap['time'] as List<dynamic>? ?? const []);
    final hTemps = (hourlyMap['temperature_2m'] as List<dynamic>? ?? const []);
    final hCodes = (hourlyMap['weather_code'] as List<dynamic>? ?? const []);
    final hRain =
        (hourlyMap['precipitation_probability'] as List<dynamic>? ?? const []);

    final hourlyPoints = <HourlyWeatherPoint>[];
    final cutoff = referenceNow.subtract(const Duration(minutes: 45));
    for (var i = 0; i < hTimes.length; i++) {
      final parsedTime = DateTime.tryParse(hTimes[i]?.toString() ?? '');
      if (parsedTime == null || parsedTime.isBefore(cutoff)) continue;
      hourlyPoints.add(
        HourlyWeatherPoint(
          time: parsedTime,
          temperatureC:
              i < hTemps.length ? (hTemps[i] as num?)?.toDouble() ?? 0.0 : 0.0,
          weatherCode: i < hCodes.length ? (hCodes[i] as num?)?.toInt() ?? 0 : 0,
          precipitationProbability:
              i < hRain.length ? (hRain[i] as num?)?.toInt() ?? 0 : 0,
        ),
      );
      if (hourlyPoints.length >= 16) break;
    }

    final dailyMap = json['daily'] as Map<String, dynamic>? ?? const {};
    final dTimes = (dailyMap['time'] as List<dynamic>? ?? const []);
    final dMax =
        (dailyMap['temperature_2m_max'] as List<dynamic>? ?? const []);
    final dMin =
        (dailyMap['temperature_2m_min'] as List<dynamic>? ?? const []);
    final dCodes = (dailyMap['weather_code'] as List<dynamic>? ?? const []);
    final dRain =
        (dailyMap['precipitation_probability_max'] as List<dynamic>? ??
            const []);

    final dailyPoints = <DailyWeatherPoint>[];
    for (var i = 0; i < dTimes.length; i++) {
      final parsedDate = DateTime.tryParse(dTimes[i]?.toString() ?? '');
      if (parsedDate == null) continue;
      dailyPoints.add(
        DailyWeatherPoint(
          date: parsedDate,
          maxTempC: i < dMax.length ? (dMax[i] as num?)?.toDouble() ?? 0.0 : 0.0,
          minTempC: i < dMin.length ? (dMin[i] as num?)?.toDouble() ?? 0.0 : 0.0,
          weatherCode: i < dCodes.length ? (dCodes[i] as num?)?.toInt() ?? 0 : 0,
          precipitationProbabilityMax:
              i < dRain.length ? (dRain[i] as num?)?.toInt() ?? 0 : 0,
        ),
      );
    }

    return WeatherSnapshot(
      locationName: locationName,
      latitude: latitude,
      longitude: longitude,
      temperatureC: (current['temperature_2m'] as num?)?.toDouble() ?? 0.0,
      apparentTempC:
          (current['apparent_temperature'] as num?)?.toDouble() ??
          (current['temperature_2m'] as num?)?.toDouble() ??
          0.0,
      humidity: (current['relative_humidity_2m'] as num?)?.toInt() ?? 0,
      windSpeedKmh: (current['wind_speed_10m'] as num?)?.toDouble() ?? 0.0,
      weatherCode: (current['weather_code'] as num?)?.toInt() ?? 0,
      isDay: (current['is_day'] as num?)?.toInt() != 0,
      fetchedAt: referenceNow,
      hourly: hourlyPoints,
      daily: dailyPoints,
    );
  }

  static String describeWmoCode(int code) {
    switch (code) {
      case 0:
        return 'Clear Sky';
      case 1:
        return 'Mainly Clear';
      case 2:
        return 'Partly Cloudy';
      case 3:
        return 'Overcast';
      case 45:
      case 48:
        return 'Foggy';
      case 51:
      case 53:
      case 55:
        return 'Drizzle';
      case 56:
      case 57:
        return 'Freezing Drizzle';
      case 61:
      case 63:
      case 65:
        return 'Rain';
      case 66:
      case 67:
        return 'Freezing Rain';
      case 71:
      case 73:
      case 75:
      case 77:
        return 'Snow';
      case 80:
      case 81:
      case 82:
        return 'Rain Showers';
      case 85:
      case 86:
        return 'Snow Showers';
      case 95:
      case 96:
      case 99:
        return 'Thunderstorm';
      default:
        return 'Clear';
    }
  }

  static IconData iconForWmoCode(int code, {bool isDay = true}) {
    if (code == 0 || code == 1) {
      return isDay ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded;
    }
    if (code == 2) {
      return isDay ? Icons.wb_cloudy_rounded : Icons.cloud_rounded;
    }
    if (code == 3) return Icons.cloud_rounded;
    if (code == 45 || code == 48) return Icons.foggy;
    if (code >= 51 && code <= 67) return Icons.grain_rounded;
    if (code >= 71 && code <= 77) return Icons.ac_unit_rounded;
    if (code >= 80 && code <= 82) return Icons.beach_access_rounded;
    if (code >= 85 && code <= 86) return Icons.ac_unit_rounded;
    if (code >= 95) return Icons.thunderstorm_rounded;
    return Icons.wb_sunny_rounded;
  }
}
