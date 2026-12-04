import 'package:flutter/material.dart';
import '../models/weather_info.dart';
import '../screens/weather_screen.dart';
import '../services/weather_service.dart';
import 'dual_wave_painter.dart';

class WeatherSummaryCard extends StatelessWidget {
  const WeatherSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final service = WeatherService();

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final weather = service.currentWeather;
        final isLoading = service.isLoading;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF64748B).withValues(alpha: 0.16),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.9),
                  width: 1.4,
                ),
              ),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WeatherScreen()),
                  );
                },
                child: Ink(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFF3F6FA),
                        Color(0xFFE3EAF2),
                      ],
                    ),
                  ),
                  child: CustomPaint(
                    painter: DualWavePainter(
                      backWaveColor:
                          const Color(0xFFCBD5E1).withValues(alpha: 0.42),
                      frontWaveColor:
                          const Color(0xFF94A3B8).withValues(alpha: 0.32),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          _WeatherGraphicBadge(
                            weather: weather,
                            isLoading: isLoading,
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 1.2,
                            height: 36,
                            color: const Color(0xFF334155)
                                .withValues(alpha: 0.45),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: weather != null
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              weather.locationName,
                                              style: const TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF0F172A),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              '• ${weather.conditionLabel}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF334155),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        weather.todayHighC != null &&
                                                weather.todayLowC != null
                                            ? 'High ${weather.todayHighC!.round()}° • Low ${weather.todayLowC!.round()}° • Humidity ${weather.humidity}%'
                                            : 'Feels like ${weather.apparentTempC.round()}°C • Humidity ${weather.humidity}%',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF475569),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Local Weather',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        isLoading
                                            ? 'Checking location & forecast...'
                                            : 'Tap to allow location & live forecast',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(width: 10),
                          if (weather != null)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${weather.temperatureC.round()}°',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1E293B),
                                    height: 1.0,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Text(
                                    'C',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Color(0xFF64748B),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WeatherGraphicBadge extends StatelessWidget {
  final WeatherSnapshot? weather;
  final bool isLoading;

  const _WeatherGraphicBadge({
    required this.weather,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && weather == null) {
      return const SizedBox(
        width: 48,
        height: 44,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Color(0xFFF59E0B),
            ),
          ),
        ),
      );
    }

    final code = weather?.weatherCode ?? 0;
    final isDay = weather?.isDay ?? true;
    final showRain = (code >= 51 && code <= 67) || (code >= 80 && code <= 82);
    final showStorm = code >= 95;
    final showSnow = (code >= 71 && code <= 77) || code == 85 || code == 86;

    return SizedBox(
      width: 50,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 2,
            left: 6,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDay
                      ? const [Color(0xFFFDE047), Color(0xFFF59E0B)]
                      : const [Color(0xFF93C5FD), Color(0xFF6366F1)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isDay
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF6366F1))
                        .withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 2,
            right: 2,
            child: Icon(
              showStorm
                  ? Icons.thunderstorm_rounded
                  : showRain
                      ? Icons.water_drop_rounded
                      : showSnow
                          ? Icons.ac_unit_rounded
                          : Icons.cloud_rounded,
              size: 28,
              color: showStorm || showRain
                  ? const Color(0xFF60A5FA)
                  : Colors.white,
              shadows: [
                Shadow(
                  color: const Color(0xFF64748B).withValues(alpha: 0.28),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
