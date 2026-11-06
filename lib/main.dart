import 'package:flutter/material.dart';
import 'controllers/family_controller.dart';
import 'screens/main_navigation_shell.dart';
import 'services/notification_service.dart';
import 'widgets/family_scope.dart';
import 'services/storage_service.dart';
import 'services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://oplaqlfvbblxhhfrvklz.supabase.co',
    publishableKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9wbGFxbGZ2YmJseGhoZnJ2a2x6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc5NDA3OTgsImV4cCI6MjEwMzUxNjc5OH0.q-x0f-yAssB3gFsUuwUIbvjRktQXbeMwrCFtanbSagE',
  );

  final notificationService = NotificationService();
  await notificationService.initialize();

  final storageService = StorageService();
  final supabaseService = SupabaseService();
  final familyController = FamilyController(
    storageService,
    supabaseService,
    notificationService,
  );
  runApp(FamilyDobApp(controller: familyController));
}

class FamilyDobApp extends StatelessWidget {
  final FamilyController controller;

  const FamilyDobApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return FamilyScope(
      controller: controller,
      child: MaterialApp(
        title: 'Family DOB & Special Dates',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFF0A0E27),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF00D4FF),
            primary: const Color(0xFF00D4FF),
            surface: const Color(0xFF131B3A),
            brightness: Brightness.dark,
          ),
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            elevation: 0,
            backgroundColor: Color(0xFF0A0E27),
            scrolledUnderElevation: 0,
            iconTheme: IconThemeData(color: Colors.white),
            titleTextStyle: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
              TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
            },
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
