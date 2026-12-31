import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/main_shell.dart';
import 'providers/app_providers.dart';

class AgriResearcherApp extends ConsumerWidget {
  const AgriResearcherApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: prefs.darkMode ? ThemeMode.dark : ThemeMode.light,
      home: prefs.onboardingComplete
          ? const MainShell()
          : const OnboardingScreen(),
    );
  }
}
