import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather_info.dart';

enum WeatherStatus {
  idle,
  loading,
  ready,
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
  error,
}

class WeatherService extends ChangeNotifier {
  static final WeatherService _instance = WeatherService._internal();
  factory WeatherService() => _instance;
  WeatherService._internal();

  static const String _cacheKey = 'weather_cache_v1';

  http.Client _client = http.Client();
  WeatherSnapshot? _currentWeather;
  WeatherStatus _status = WeatherStatus.idle;
  String? _errorMessage;
  bool _initialized = false;

  WeatherSnapshot? get currentWeather => _currentWeather;
  WeatherStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == WeatherStatus.loading;
  bool get needsLocationPermission =>
      _status == WeatherStatus.permissionDenied ||
      _status == WeatherStatus.permissionDeniedForever ||
      _status == WeatherStatus.serviceDisabled;

  @visibleForTesting
  void configureClientForTest(http.Client client) {
    _client = client;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _loadCachedWeather();

    // Silently refresh if location permission is already granted so we don't
    // pop an unexpected OS permission dialog during splash/startup.
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();
      if (serviceEnabled &&
          (permission == LocationPermission.whileInUse ||
              permission == LocationPermission.always)) {
        await refreshWithCurrentLocation(requestPermission: false);
      } else if (_currentWeather == null) {
        if (!serviceEnabled) {
          _status = WeatherStatus.serviceDisabled;
        } else if (permission == LocationPermission.deniedForever) {
          _status = WeatherStatus.permissionDeniedForever;
        } else {
          _status = WeatherStatus.permissionDenied;
        }
        notifyListeners();
      }
    } catch (_) {
      // Safe fallback when plugin isn't registered in headless tests.
    }
  }

  Future<void> _loadCachedWeather() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _currentWeather = WeatherSnapshot.fromJson(decoded);
        _status = WeatherStatus.ready;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveCachedWeather(WeatherSnapshot snapshot) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(snapshot.toJson()));
    } catch (_) {}
  }

  Future<WeatherSnapshot?> refreshWithCurrentLocation({
    bool requestPermission = true,
  }) async {
    _status = WeatherStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _status = WeatherStatus.serviceDisabled;
        _errorMessage =
            'Location services (GPS) are turned off. Please enable location or search a city.';
        notifyListeners();
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _status = WeatherStatus.permissionDenied;
        _errorMessage =
            'Location permission is needed to load weather for your area.';
        notifyListeners();
        return null;
      }

      if (permission == LocationPermission.deniedForever) {
        _status = WeatherStatus.permissionDeniedForever;
        _errorMessage =
            'Location permission is permanently denied. Enable it in Settings or search a city.';
        notifyListeners();
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );

      final placeName = await resolveLocationName(
        position.latitude,
        position.longitude,
      );

      return await fetchWeatherForCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
        locationName: placeName,
      );
    } catch (e) {
      _status =
          _currentWeather != null ? WeatherStatus.ready : WeatherStatus.error;
      _errorMessage = 'Could not get current location: $e';
      notifyListeners();
      return null;
    }
  }

  Future<WeatherSnapshot?> selectCity(WeatherCityResult city) {
    return fetchWeatherForCoordinates(
      latitude: city.latitude,
      longitude: city.longitude,
      locationName: city.name,
    );
  }

  Future<WeatherSnapshot?> fetchWeatherForCoordinates({
    required double latitude,
    required double longitude,
    required String locationName,
  }) async {
    _status = WeatherStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': latitude.toStringAsFixed(4),
        'longitude': longitude.toStringAsFixed(4),
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m',
        'hourly': 'temperature_2m,weather_code,precipitation_probability',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
        'timezone': 'auto',
        'forecast_days': '7',
      });

      final response = await _client.get(uri).timeout(
            const Duration(seconds: 12),
          );
      if (response.statusCode != 200) {
        throw Exception('Weather server returned HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final snapshot = WeatherSnapshot.fromOpenMeteoJson(
        decoded,
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
      );

      _currentWeather = snapshot;
      _status = WeatherStatus.ready;
      _errorMessage = null;
      await _saveCachedWeather(snapshot);
      notifyListeners();
      return snapshot;
    } catch (e) {
      _status =
          _currentWeather != null ? WeatherStatus.ready : WeatherStatus.error;
      _errorMessage = 'Could not load weather forecast. Please check internet.';
      notifyListeners();
      return null;
    }
  }

  Future<String> resolveLocationName(double latitude, double longitude) async {
    try {
      final uri = Uri.https(
        'api.bigdatacloud.net',
        '/data/reverse-geocode-client',
        {
          'latitude': latitude.toStringAsFixed(4),
          'longitude': longitude.toStringAsFixed(4),
          'localityLanguage': 'en',
        },
      );
      final response = await _client.get(uri).timeout(
            const Duration(seconds: 6),
          );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final city = data['city']?.toString().trim() ?? '';
        final locality = data['locality']?.toString().trim() ?? '';
        final subdivision =
            data['principalSubdivision']?.toString().trim() ?? '';
        if (city.isNotEmpty) return city;
        if (locality.isNotEmpty) return locality;
        if (subdivision.isNotEmpty) return subdivision;
      }
    } catch (_) {}
    return 'Current Location';
  }

  Future<List<WeatherCityResult>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    try {
      final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': trimmed,
        'count': '6',
        'language': 'en',
        'format': 'json',
      });
      final response = await _client.get(uri).timeout(
            const Duration(seconds: 8),
          );
      if (response.statusCode != 200) return const [];
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final raw = decoded['results'] as List<dynamic>? ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(WeatherCityResult.fromGeocodingJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<bool> openDeviceLocationSettings() async {
    if (kIsWeb) return false;
    return Geolocator.openLocationSettings();
  }

  Future<bool> openDeviceAppSettings() async {
    if (kIsWeb) return false;
    return Geolocator.openAppSettings();
  }
}
