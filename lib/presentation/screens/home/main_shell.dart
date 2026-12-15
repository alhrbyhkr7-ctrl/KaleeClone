import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../domain/entities/meal_entry.dart';
import '../../state/app_controller.dart';
import '../battle/meal_battle_screen.dart';
import '../history/progress_history_screen.dart';
import '../scanner/ai_meal_scanner_screen.dart';
import '../settings/settings_screen.dart';
import 'home_dashboard_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  MealType _scannerMealType = MealType.lunch;

  void _openAiScanner(MealType type) {
    setState(() {
      _scannerMealType = type;
      _tabIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    final pages = [
      HomeDashboardScreen(
        controller: widget.controller,
        onOpenAiScanner: _openAiScanner,
        onOpenMealBattle: () => setState(() => _tabIndex = 3),
      ),
      ProgressHistoryScreen(controller: widget.controller),
      AiMealScannerScreen(
        controller: widget.controller,
        initialMealType: _scannerMealType,
        onOpenSettings: () => setState(() => _tabIndex = 4),
        onSaved: () => setState(() => _tabIndex = 0),
      ),
      MealBattleScreen(
        controller: widget.controller,
        onOpenSettings: () => setState(() => _tabIndex = 4),
        onLogged: () => setState(() => _tabIndex = 0),
      ),
      SettingsScreen(controller: widget.controller),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: pages,
      ),
      floatingActionButton: _tabIndex == 0
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _openAiScanner(MealType.lunch),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(s.t('nav_scan')),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: s.t('nav_home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: s.t('nav_progress'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome),
            label: s.t('nav_scan'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.compare_arrows_outlined),
            selectedIcon: const Icon(Icons.compare_arrows),
            label: s.t('nav_battle'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: s.t('nav_settings'),
          ),
        ],
      ),
    );
  }
}
