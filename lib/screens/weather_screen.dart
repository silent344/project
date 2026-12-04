import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/weather_info.dart';
import '../services/voice_assistant_service.dart';
import '../services/weather_service.dart';
import '../widgets/app_background.dart';
import '../widgets/family_scope.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final WeatherService _weatherService = WeatherService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  List<WeatherCityResult> _searchResults = const [];
  bool _isSearching = false;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _weatherService.initialize().then((_) {
      if (mounted &&
          _weatherService.currentWeather == null &&
          _weatherService.needsLocationPermission) {
        // Trigger clean OS permission flow when user deliberately opens Weather.
        _weatherService.refreshWithCurrentLocation(requestPermission: true);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _debounce?.cancel();
    final q = raw.trim();
    if (q.length < 2) {
      setState(() {
        _searchResults = const [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final results = await _weatherService.searchCities(q);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    });
  }

  Future<void> _selectCity(WeatherCityResult city) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _searchResults = const [];
      _searchController.clear();
    });
    await _weatherService.selectCity(city);
  }

  Future<void> _speakWeather(WeatherSnapshot weather) async {
    final settings = FamilyScope.read(context).voiceSettings;
    setState(() => _isSpeaking = true);
    await VoiceAssistantService().speakAnnouncement(
      weather.spokenSummary,
      settings: settings,
      force: true,
    );
    if (mounted) setState(() => _isSpeaking = false);
  }

  String _formatHour(DateTime dt, {bool isFirst = false}) {
    if (isFirst) return 'Now';
    final hour = dt.hour;
    final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h12 $period';
  }

  String _formatDayLabel(DateTime dt, int index) {
    if (index == 0) return 'Today';
    if (index == 1) return 'Tomorrow';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[dt.weekday - 1];
  }

  String _formatUpdatedTime(DateTime dt) {
    final h = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: Color(0xFF1E2238),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'Weather Forecast',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
            ),
          ),
          actions: [
            ListenableBuilder(
              listenable: _weatherService,
              builder: (context, _) {
                final weather = _weatherService.currentWeather;
                if (weather == null) return const SizedBox.shrink();
                return IconButton(
                  icon: Icon(
                    _isSpeaking
                        ? Icons.volume_up_rounded
                        : Icons.record_voice_over_rounded,
                    color: const Color(0xFFFF6B6B),
                  ),
                  tooltip: 'Read Weather Aloud',
                  onPressed: () => _speakWeather(weather),
                );
              },
            ),
            IconButton(
              icon: const Icon(
                Icons.my_location_rounded,
                color: Color(0xFFFF6B6B),
              ),
              tooltip: 'Use Current Location',
              onPressed: () => _weatherService.refreshWithCurrentLocation(
                requestPermission: true,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _weatherService,
            builder: (context, _) {
              final weather = _weatherService.currentWeather;
              final status = _weatherService.status;

              return RefreshIndicator(
                color: const Color(0xFFFF6B6B),
                onRefresh: () => _weatherService.refreshWithCurrentLocation(
                  requestPermission: true,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    // City Search Input
                    _buildSearchBar(),

                    if (_isSearching)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Color(0xFFFF6B6B),
                            ),
                          ),
                        ),
                      )
                    else if (_searchResults.isNotEmpty)
                      _buildSearchResultsCard(),

                    const SizedBox(height: 14),

                    if (_weatherService.needsLocationPermission)
                      _buildLocationPermissionCard(status),

                    if (_weatherService.errorMessage != null &&
                        !_weatherService.needsLocationPermission)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.redAccent.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          _weatherService.errorMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF991B1B),
                          ),
                        ),
                      ),

                    if (_weatherService.isLoading && weather == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFFF6B6B),
                          ),
                        ),
                      ),

                    if (weather != null) ...[
                      _buildHeroCard(weather),
                      const SizedBox(height: 16),
                      if (weather.hourly.isNotEmpty) ...[
                        _buildHourlyCard(weather),
                        const SizedBox(height: 16),
                      ],
                      if (weather.daily.isNotEmpty) _buildDailyCard(weather),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.18),
        ),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(color: Color(0xFF1E2238)),
        decoration: InputDecoration(
          hintText: 'Search city (e.g. Delhi, Mumbai, Jaipur)...',
          hintStyle: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF9CA3AF),
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFFFF6B6B),
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Color(0xFF9CA3AF),
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchResults = const [];
                      _isSearching = false;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildSearchResultsCard() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        children: _searchResults.map((city) {
          return ListTile(
            dense: true,
            leading: const Icon(
              Icons.location_city_rounded,
              color: Color(0xFFFF6B6B),
              size: 20,
            ),
            title: Text(
              city.displayName,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E2238),
              ),
            ),
            onTap: () => _selectCity(city),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLocationPermissionCard(WeatherStatus status) {
    final isForever = status == WeatherStatus.permissionDeniedForever;
    final isGpsOff = status == WeatherStatus.serviceDisabled;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0ED),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: Color(0xFFFF6B6B),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isGpsOff
                          ? 'Turn On Location'
                          : 'Allow Location for Live Weather',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E2238),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _weatherService.errorMessage ??
                          'Special Remainder uses your approximate city location to show local weather.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    if (isForever) {
                      _weatherService.openDeviceAppSettings();
                    } else if (isGpsOff) {
                      _weatherService.openDeviceLocationSettings();
                    } else {
                      _weatherService.refreshWithCurrentLocation(
                        requestPermission: true,
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B6B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    isForever || isGpsOff
                        ? Icons.settings_rounded
                        : Icons.my_location_rounded,
                    size: 18,
                  ),
                  label: Text(
                    isForever
                        ? 'Open App Settings'
                        : isGpsOff
                            ? 'Open Location Settings'
                            : 'Allow Location',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (isForever || isGpsOff) ...[
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => _weatherService.refreshWithCurrentLocation(
                    requestPermission: true,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFF6B6B),
                    side: BorderSide(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(WeatherSnapshot weather) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6B6B), Color(0xFFFF8E72)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF6B6B).withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  weather.locationName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                'Updated ${_formatUpdatedTime(weather.fetchedAt)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                WeatherSnapshot.iconForWmoCode(
                  weather.weatherCode,
                  isDay: weather.isDay,
                ),
                size: 56,
                color: Colors.white,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${weather.temperatureC.round()}°C',
                      style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      weather.conditionLabel,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (weather.todayHighC != null &&
                        weather.todayLowC != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'High ${weather.todayHighC!.round()}° • Low ${weather.todayLowC!.round()}°',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildHeroStat(
                  Icons.thermostat_rounded,
                  'Feels Like',
                  '${weather.apparentTempC.round()}°C',
                ),
                _buildHeroStat(
                  Icons.water_drop_outlined,
                  'Humidity',
                  '${weather.humidity}%',
                ),
                _buildHeroStat(
                  Icons.air_rounded,
                  'Wind',
                  '${weather.windSpeedKmh.round()} km/h',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStat(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildHourlyCard(WeatherSnapshot weather) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hourly Forecast',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 94,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: weather.hourly.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final h = weather.hourly[index];
                return Container(
                  width: 66,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: index == 0
                        ? const Color(0xFFFFF0ED)
                        : const Color(0xFFFFFAF9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFFF6B6B).withValues(
                        alpha: index == 0 ? 0.35 : 0.1,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatHour(h.time, isFirst: index == 0),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      Icon(
                        WeatherSnapshot.iconForWmoCode(h.weatherCode),
                        size: 22,
                        color: const Color(0xFFFF6B6B),
                      ),
                      Text(
                        '${h.temperatureC.round()}°',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyCard(WeatherSnapshot weather) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '7-Day Forecast',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2238),
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(weather.daily.length, (index) {
            final day = weather.daily[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 82,
                    child: Text(
                      _formatDayLabel(day.date, index),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            index == 0 ? FontWeight.bold : FontWeight.w600,
                        color: const Color(0xFF1E2238),
                      ),
                    ),
                  ),
                  Icon(
                    WeatherSnapshot.iconForWmoCode(day.weatherCode),
                    size: 20,
                    color: const Color(0xFFFF6B6B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      WeatherSnapshot.describeWmoCode(day.weatherCode),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6B7280),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (day.precipitationProbabilityMax > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${day.precipitationProbabilityMax}%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    '${day.minTempC.round()}° / ${day.maxTempC.round()}°',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E2238),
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
