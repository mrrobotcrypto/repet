import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/storage_service.dart';
import 'core/services/background_service.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/presentation/screens/onboarding_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 1. Initialize Storage (Works on all platforms)
  final storage = StorageService();
  try {
    await storage.init();
  } catch (e) {
    debugPrint('Storage init failed: $e');
  }

  // 2. Platform Specific Initializations (Mobile only)
  if (!kIsWeb) {
    try {
      // Initialize Notifications
      await NotificationService.init();
    } catch (e) {
      debugPrint('Notification init failed: $e');
    }

    try {
      // Initialize Background Work
      await BackgroundService.init();
      
      // Register Task if onboarding is done
      if (storage.isOnboardingDone()) {
        final frequency = storage.getCheckFrequency();
        await BackgroundService.registerTask(frequency);
      }
    } catch (e) {
      debugPrint('Background Work init failed: $e');
    }
  } else {
    debugPrint('Running on Web: Background tasks and Notifications are disabled.');
  }
  
  runApp(
    const ProviderScope(
      child: RepetApp(),
    ),
  );
}

class RepetApp extends StatelessWidget {
  const RepetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Repet',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const OnboardingScreen(),
    );
  }
}
