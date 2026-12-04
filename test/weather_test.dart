import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dob_app/models/weather_info.dart';
import 'package:dob_app/services/weather_service.dart';
import 'package:dob_app/widgets/weather_summary_card.dart';

Map<String, dynamic> _sampleOpenMeteoJson(DateTime now) {
  final h0 = DateTime(now.year, now.month, now.day, now.hour);
  final h1 = h0.add(const Duration(hours: 1));
  final d0 = DateTime(now.year, now.month, now.day);
  final d1 = d0.add(const Duration(days: 1));

  return {
    'current': {
      'temperature_2m': 28.4,
      'relative_humidity_2m': 54,
      'apparent_temperature': 30.1,
      'is_day': 1,
      'weather_code': 2,
      'wind_speed_10m': 11.2,
    },
    'hourly': {
      'time': [h0.toIso8601String(), h1.toIso8601String()],
      'temperature_2m': [28.4, 27.1],
      'weather_code': [2, 1],
      'precipitation_probability': [10, 5],
    },
    'daily': {
      'time': [
        d0.toIso8601String().split('T').first,
        d1.toIso8601String().split('T').first,
      ],
      'weather_code': [2, 61],
      'temperature_2m_max': [31.0, 29.0],
      'temperature_2m_min': [18.5, 19.2],
      'precipitation_probability_max': [15, 70],
    },
  };
}

void main() {
  group('WeatherSnapshot & WeatherService', () {
    test('parses Open-Meteo JSON and preserves values in cache roundtrip', () {
      final now = DateTime(2026, 12, 1, 14, 0);
      final snapshot = WeatherSnapshot.fromOpenMeteoJson(
        _sampleOpenMeteoJson(now),
        locationName: 'New Delhi',
        latitude: 28.6139,
        longitude: 77.2090,
        now: now,
      );

      expect(snapshot.locationName, 'New Delhi');
      expect(snapshot.temperatureC, 28.4);
      expect(snapshot.conditionLabel, 'Partly Cloudy');
      expect(snapshot.hourly.length, 2);
      expect(snapshot.daily.length, 2);
      expect(snapshot.spokenSummary, contains('New Delhi'));
      expect(snapshot.spokenSummary, contains('28 degrees'));

      final restored = WeatherSnapshot.fromJson(snapshot.toJson());
      expect(restored.locationName, 'New Delhi');
      expect(restored.todayHighC, 31.0);
      expect(restored.todayLowC, 18.5);
    });

    test('fetches forecast, caches locally, and searches cities', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime.now();

      final mockClient = MockClient((request) async {
        if (request.url.host == 'api.open-meteo.com') {
          return http.Response(jsonEncode(_sampleOpenMeteoJson(now)), 200);
        }
        if (request.url.host == 'geocoding-api.open-meteo.com') {
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'name': 'Jaipur',
                  'country': 'India',
                  'admin1': 'Rajasthan',
                  'latitude': 26.9124,
                  'longitude': 75.7873,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final service = WeatherService()..configureClientForTest(mockClient);
      final cities = await service.searchCities('Jaipur');
      expect(cities.length, 1);
      expect(cities.first.displayName, 'Jaipur, Rajasthan, India');

      final fetched = await service.selectCity(cities.first);
      expect(fetched, isNotNull);
      expect(service.status, WeatherStatus.ready);
      expect(service.currentWeather?.locationName, 'Jaipur');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('weather_cache_v1'), isNotNull);
    });
  });

  group('Weather UI Widgets', () {
    testWidgets('WeatherSummaryCard renders current weather and opens WeatherScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime.now();
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode(_sampleOpenMeteoJson(now)), 200);
      });

      final service = WeatherService()..configureClientForTest(mockClient);
      await service.fetchWeatherForCoordinates(
        latitude: 19.0760,
        longitude: 72.8777,
        locationName: 'Mumbai',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WeatherSummaryCard(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mumbai'), findsOneWidget);
      expect(find.text('28°'), findsOneWidget);

      await tester.tap(find.text('Mumbai'));
      await tester.pumpAndSettle();

      expect(find.text('Weather Forecast'), findsOneWidget);
      expect(find.text('7-Day Forecast'), findsOneWidget);
    });
  });
}
