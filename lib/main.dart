import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/env_config.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/language_selection_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'providers/akwaaba_provider.dart';
import 'providers/app_state_provider.dart';
import 'providers/language_provider.dart';
import 'screens/home_screen.dart';
import 'services/guidance_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load optional local .env configuration without hardcoding keys.
  await EnvConfig.loadDotEnv();

  // Initialize local Hive offline storage for verified guidance cache.
  try {
    await Hive.initFlutter();
    await Hive.openBox<String>(GuidanceRepository.hiveBoxName);
  } catch (_) {
    // Gracefully fallback to bundled assets/data/seed_guidance.json if Hive init fails.
  }

  // Optional Firebase initialization (read-only public guidance sync when configured;
  // Rule 2: Zero Authentication — never adds login, sign-up, or user accounts).
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Runs 100% offline-first using assets/data/seed_guidance.json when Firebase is not configured.
  }

  final provider = AkwaabaProvider();
  await provider.initialize();

  bool showOnboarding = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    showOnboarding =
        !(prefs.getBool(LanguageSelectionScreen.onboardingCompletePrefsKey) ??
            false);
  } catch (_) {
    showOnboarding = false;
  }

  runApp(
    AkwaabaAssistApp(
      provider: provider,
      showOnboarding: showOnboarding,
    ),
  );
}

class AkwaabaAssistApp extends StatelessWidget {
  final AkwaabaProvider provider;
  final LanguageProvider? languageProvider;
  final bool showOnboarding;

  const AkwaabaAssistApp({
    super.key,
    required this.provider,
    this.languageProvider,
    this.showOnboarding = false,
  });

  @override
  Widget build(BuildContext context) {
    final langProvider = languageProvider ??
        LanguageProvider(
          repository: provider.repository,
          initialLanguage: provider.currentLanguage,
        );
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(value: langProvider),
        ChangeNotifierProvider<AppStateProvider>.value(value: provider),
        ChangeNotifierProvider<AkwaabaProvider>.value(value: provider),
      ],
      child: MaterialApp(
        title: 'Akwaaba Assist',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        // AGENTS.md Rule 2: 100% open & account-free (zero login/registration screens)
        home: showOnboarding ? const WelcomeScreen() : const HomeScreen(),
      ),
    );
  }
}
