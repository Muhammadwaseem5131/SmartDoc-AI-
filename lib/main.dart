import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'providers/chat_provider.dart';
import 'providers/doc_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';
import 'services/analytics_service.dart';
import 'services/biometric_service.dart';
import 'services/cache_service.dart';
import 'services/tts_service.dart';
import 'ui/screens/lock_screen.dart';
import 'ui/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (with check for duplicate initialization)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    if (!e.toString().contains('duplicate-app')) {
      rethrow;
    }
    // Firebase already initialized, continue
  }

  await CacheService.init();
  await TtsService.instance.ensureInitialized();
  await AnalyticsService.instance.init();
  await AnalyticsService.instance.logEvent('app_open_manual');

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final biometricEnabled = await BiometricService.instance.isEnabled();
  final biometricAvailable = await BiometricService.instance.isAvailable();
  final showLock = biometricEnabled && biometricAvailable;

  runApp(SmartDocApp(showLock: showLock));
}

class SmartDocApp extends StatelessWidget {
  const SmartDocApp({super.key, required this.showLock});

  final bool showLock;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => DocProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, themeProvider, localeProvider, _) {
          return MaterialApp(
            title: 'SmartDoc AI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            locale: localeProvider.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            navigatorObservers: [
              if (AnalyticsService.instance.observer != null)
                AnalyticsService.instance.observer!,
            ],
            home: showLock ? const LockScreen() : const SplashScreen(),
          );
        },
      ),
    );
  }
}
