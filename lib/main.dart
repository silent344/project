import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'controllers/family_controller.dart';
import 'services/notification_service.dart';
import 'services/voice_assistant_service.dart';
import 'services/web_notification_helper.dart';
import 'widgets/celebration_notification_banner.dart';
import 'widgets/family_scope.dart';
import 'services/storage_service.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = StorageService();
  final voiceSettings = await storageService.loadVoiceSettings();
  await VoiceAssistantService().initialize(voiceSettings);

  final notificationService = NotificationService();
  await notificationService.initialize();

  if (kIsWeb) {
    WebNotificationHelper.setOnNotificationTriggered((title, body) {
      CelebrationBanner.showGlobal(
        title: title.isNotEmpty ? title : "🎉 Special Day Reminder!",
        body: body.isNotEmpty
            ? body
            : "Don't forget to celebrate and send warm wishes. 💖",
      );
    });
  }

  final familyController = FamilyController(
    storageService,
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
        navigatorKey: CelebrationBanner.globalNavigatorKey,
        title: 'Special Remainder',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFFFF0EE),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF6B6B),
            primary: const Color(0xFFFF6B6B),
            surface: Colors.white,
            brightness: Brightness.light,
          ),
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            elevation: 0,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            systemOverlayStyle: SystemUiOverlayStyle.dark,
            iconTheme: IconThemeData(color: Color(0xFF1E2238)),
            titleTextStyle: TextStyle(
              color: Color(0xFF1E2238),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
              TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
              TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
            },
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
