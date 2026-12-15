import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/home/main_shell.dart';
import 'presentation/screens/onboarding/onboarding_screen.dart';
import 'presentation/state/app_controller.dart';

class KaleeCloneApp extends StatefulWidget {
  const KaleeCloneApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<KaleeCloneApp> createState() => _KaleeCloneAppState();
}

class _KaleeCloneAppState extends State<KaleeCloneApp> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        return MaterialApp(
          title: 'KaleeClone',
          debugShowCheckedModeBanner: false,
          locale: Locale(ctrl.localeCode),
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ctrl.themeMode,
          home: !ctrl.isInitialized
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : (ctrl.profile.hasCompletedOnboarding
                  ? MainShell(controller: ctrl)
                  : OnboardingScreen(controller: ctrl)),
        );
      },
    );
  }
}
