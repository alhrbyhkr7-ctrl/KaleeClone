import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/nutrition_constants.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/meal_entry.dart';
import '../../state/app_controller.dart';
import '../../widgets/calorie_ring_painter.dart';
import '../../widgets/macro_progress_bar.dart';
import '../../widgets/meal_card.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenAiScanner,
    required this.onOpenMealBattle,
  });

  final AppController controller;
  final ValueChanged<MealType> onOpenAiScanner;
  final VoidCallback onOpenMealBattle;

  String _greeting(AppStrings s) {
    final hour = DateTime.now().hour;
    if (hour < 12) return s.t('good_morning');
    if (hour < 17) return s.t('good_afternoon');
    return s.t('good_evening');
  }

  Future<void> _showManualEntrySheet(
    BuildContext context, {
    MealType initialType = MealType.lunch,
  }) async {
    final s = AppStrings.of(context);
    final nameCtrl = TextEditingController();
    final servingCtrl = TextEditingController(text: '1 serving');
    final calCtrl = TextEditingController();
    final proCtrl = TextEditingController(text: '0');
    final carbCtrl = TextEditingController(text: '0');
    final fatCtrl = TextEditingController(text: '0');
    var selectedType = initialType;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.t('manual_entry'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(labelText: s.t('meal_name')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: servingCtrl,
                      decoration:
                          InputDecoration(labelText: s.t('serving_size')),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: calCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                InputDecoration(labelText: s.t('calories')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: proCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration:
                                InputDecoration(labelText: s.t('protein')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: carbCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(labelText: s.t('carbs')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: fatCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(labelText: s.t('fat')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: MealType.values.map((t) {
                        return ChoiceChip(
                          label: Text(s.t(t.name)),
                          selected: selectedType == t,
                          onSelected: (_) =>
                              setModalState(() => selectedType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        final now = DateTime.now();
                        final meal = MealEntry(
                          id: 'meal_${now.millisecondsSinceEpoch}',
                          dateKey: controller.selectedDateKey,
                          name: nameCtrl.text.trim().isEmpty
                              ? s.t(selectedType.name)
                              : nameCtrl.text.trim(),
                          mealType: selectedType,
                          servingSize: servingCtrl.text.trim().isEmpty
                              ? '1 serving'
                              : servingCtrl.text.trim(),
                          calories: double.tryParse(calCtrl.text.trim()) ?? 0,
                          protein: double.tryParse(proCtrl.text.trim()) ?? 0,
                          carbs: double.tryParse(carbCtrl.text.trim()) ?? 0,
                          fat: double.tryParse(fatCtrl.text.trim()) ?? 0,
                          healthTips: '',
                          source: MealSource.manual,
                          createdAt: now,
                        );
                        await controller.addMeal(meal);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: Text(s.t('add_meal')),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    servingCtrl.dispose();
    calCtrl.dispose();
    proCtrl.dispose();
    carbCtrl.dispose();
    fatCtrl.dispose();
  }

  Future<void> _confirmDelete(BuildContext context, MealEntry meal) async {
    final s = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('delete_meal')),
        content: Text(s.t('delete_meal_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.protein),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteMeal(meal.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final summary = controller.selectedDaySummary;
    final targets = controller.targets;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekDays = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );

    final userName = controller.profile.name.trim();
    final greetingText =
        userName.isEmpty ? _greeting(s) : '${_greeting(s)}, $userName';

    final waterGoal = controller.profile.waterGoalMl;
    final waterProgress =
        (summary.waterMl / (waterGoal <= 0 ? 1 : waterGoal)).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    greetingText,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onOpenMealBattle,
                  tooltip: s.t('battle_title'),
                  icon: const Icon(Icons.compare_arrows_rounded),
                ),
                IconButton(
                  onPressed: () => _showManualEntrySheet(context),
                  tooltip: s.t('manual_entry'),
                  icon: const Icon(Icons.edit_note_rounded),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.calories.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department,
                        size: 16,
                        color: AppColors.calories,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${controller.streakDays} ${s.t('day_streak')}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.calories,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: weekDays.map((day) {
                final selected =
                    DateFormatter.isSameDay(day, controller.selectedDate);
                final isToday = DateFormatter.isSameDay(day, today);
                return GestureDetector(
                  onTap: () => controller.selectDate(day),
                  child: Container(
                    width: 44,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isToday && !selected
                            ? AppColors.primary
                            : (isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          DateFormatter.shortWeekday(
                            day,
                            controller.localeCode,
                          ),
                          style: TextStyle(
                            fontSize: 11,
                            color: selected
                                ? Colors.white
                                : (isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CalorieRing(
                          consumed: summary.totalCalories,
                          target: targets.calories,
                          remainingLabel: s.t('calories_left'),
                          overLabel: s.t('calories_over'),
                          kcalLabel: s.t('kcal'),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _CalorieMetricRow(
                                label: s.t('target'),
                                value: '${targets.calories} ${s.t('kcal')}',
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 14),
                              _CalorieMetricRow(
                                label: s.t('consumed'),
                                value:
                                    '${summary.totalCalories.round()} ${s.t('kcal')}',
                                color: AppColors.calories,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        MacroProgressBar(
                          label: s.t('protein'),
                          consumed: summary.totalProtein,
                          target: targets.proteinGrams,
                          unit: s.t('g'),
                          color: AppColors.protein,
                        ),
                        const SizedBox(width: 8),
                        MacroProgressBar(
                          label: s.t('carbs'),
                          consumed: summary.totalCarbs,
                          target: targets.carbsGrams,
                          unit: s.t('g'),
                          color: AppColors.carbs,
                        ),
                        const SizedBox(width: 8),
                        MacroProgressBar(
                          label: s.t('fat'),
                          consumed: summary.totalFat,
                          target: targets.fatGrams,
                          unit: s.t('g'),
                          color: AppColors.fat,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.water_drop,
                          color: AppColors.water,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.t('water_tracker'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${summary.waterMl} / $waterGoal ${s.t('ml')}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: () => controller
                              .adjustWater(-NutritionConstants.waterStepMl),
                          icon: const Icon(Icons.remove, size: 18),
                        ),
                        const SizedBox(width: 6),
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.waterBtnBg,
                            foregroundColor: AppColors.waterBtnText,
                          ),
                          onPressed: () => controller
                              .adjustWater(NutritionConstants.waterStepMl),
                          child: const Text('+250'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: waterProgress,
                        minHeight: 8,
                        backgroundColor: isDark
                            ? AppColors.darkTrack
                            : AppColors.waterBtnBg,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.water,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (summary.meals.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.restaurant_menu_outlined,
                        size: 42,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.t('no_meals_day'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.t('no_meals_hint'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => onOpenAiScanner(MealType.lunch),
                              icon: const Icon(Icons.auto_awesome, size: 18),
                              label: Text(s.t('nav_scan')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _showManualEntrySheet(context),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text(s.t('manual_entry')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final type in MealType.values)
                _MealCategorySection(
                  type: type,
                  meals: summary.meals
                      .where((m) => m.mealType == type)
                      .toList(),
                  onAddAi: () => onOpenAiScanner(type),
                  onAddManual: () =>
                      _showManualEntrySheet(context, initialType: type),
                  onToggleFavorite: controller.toggleFavorite,
                  onDelete: (m) => _confirmDelete(context, m),
                ),
          ],
        ),
      ),
    );
  }
}

class _CalorieMetricRow extends StatelessWidget {
  const _CalorieMetricRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ],
    );
  }
}

class _MealCategorySection extends StatelessWidget {
  const _MealCategorySection({
    required this.type,
    required this.meals,
    required this.onAddAi,
    required this.onAddManual,
    required this.onToggleFavorite,
    required this.onDelete,
  });

  final MealType type;
  final List<MealEntry> meals;
  final VoidCallback onAddAi;
  final VoidCallback onAddManual;
  final ValueChanged<MealEntry> onToggleFavorite;
  final ValueChanged<MealEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    if (meals.isEmpty) return const SizedBox.shrink();
    final s = AppStrings.of(context);
    final totalKcal =
        meals.fold<double>(0, (sum, m) => sum + m.calories).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Text(
                s.t(type.name),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '($totalKcal ${s.t('kcal')})',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.calories,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onAddAi,
                icon: const Icon(Icons.auto_awesome, size: 20),
                tooltip: s.t('scan_with_ai'),
              ),
              IconButton(
                onPressed: onAddManual,
                icon: const Icon(Icons.add_circle_outline, size: 20),
                tooltip: s.t('manual_entry'),
              ),
            ],
          ),
        ),
        for (final meal in meals)
          MealCard(
            meal: meal,
            onToggleFavorite: () => onToggleFavorite(meal),
            onDelete: () => onDelete(meal),
          ),
      ],
    );
  }
}
