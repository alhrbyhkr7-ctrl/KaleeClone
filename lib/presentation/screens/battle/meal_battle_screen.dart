import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/local/local_foods_catalog.dart';
import '../../../domain/entities/meal_battle_result.dart';
import '../../../domain/entities/meal_entry.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/repositories/ai_nutrition_service.dart';
import '../../state/app_controller.dart';

class MealBattleScreen extends StatefulWidget {
  const MealBattleScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
    this.onLogged,
  });

  final AppController controller;
  final VoidCallback onOpenSettings;
  final VoidCallback? onLogged;

  @override
  State<MealBattleScreen> createState() => _MealBattleScreenState();
}

class _MealBattleScreenState extends State<MealBattleScreen> {
  final TextEditingController _optionACtrl = TextEditingController();
  final TextEditingController _optionBCtrl = TextEditingController();

  bool _isComparing = false;
  String? _errorMessage;
  MealBattleResult? _result;
  MealType _selectedMealType = MealType.lunch;

  @override
  void dispose() {
    _optionACtrl.dispose();
    _optionBCtrl.dispose();
    super.dispose();
  }

  String _goalLabel(AppStrings s, HealthGoal goal) {
    return switch (goal) {
      HealthGoal.lose => s.t('battle_goal_cutting'),
      HealthGoal.gain => s.t('battle_goal_bulking'),
      HealthGoal.maintain => s.t('battle_goal_maintain'),
    };
  }

  Future<void> _pickLocalFood(TextEditingController targetCtrl) async {
    final s = AppStrings.of(context);
    var query = '';
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = LocalFoodsCatalog.items.where((item) {
              if (query.trim().isEmpty) return true;
              final q = query.trim().toLowerCase();
              return item.nameAr.toLowerCase().contains(q) ||
                  item.nameEn.toLowerCase().contains(q) ||
                  item.categoryAr.toLowerCase().contains(q) ||
                  item.categoryEn.toLowerCase().contains(q);
            }).toList();

            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('battle_local_title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setModalState(() => query = v),
                      decoration: InputDecoration(
                        hintText: s.t('battle_search_hint'),
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final item = filtered[index];
                          return ListTile(
                            title: Text(item.displayName(s.isArabic)),
                            subtitle: Text(item.displayCategory(s.isArabic)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(ctx)
                                .pop(item.displayName(s.isArabic)),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => targetCtrl.text = picked);
    }
  }

  Future<void> _runBattle() async {
    final s = AppStrings.of(context);
    if (!widget.controller.hasGeminiKey) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.t('ai_missing_key_title')),
          content: Text(s.t('ai_missing_key_body')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onOpenSettings();
              },
              child: Text(s.t('go_to_settings')),
            ),
          ],
        ),
      );
      return;
    }

    if (_optionACtrl.text.trim().isEmpty || _optionBCtrl.text.trim().isEmpty) {
      setState(() => _errorMessage = s.t('battle_need_both'));
      return;
    }

    setState(() {
      _isComparing = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.controller.compareMealsInBattle(
        optionA: _optionACtrl.text.trim(),
        optionB: _optionBCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _result = result);
    } on AiAnalysisException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isComparing = false);
      }
    }
  }

  Future<void> _logOption(
    MealBattleOptionStats option, {
    String extraNote = '',
  }) async {
    final s = AppStrings.of(context);
    final now = DateTime.now();
    final meal = MealEntry(
      id: 'meal_${now.millisecondsSinceEpoch}',
      dateKey: widget.controller.selectedDateKey,
      name: option.name,
      mealType: _selectedMealType,
      servingSize: option.servingSize,
      calories: option.calories,
      protein: option.protein,
      carbs: option.carbs,
      fat: option.fats,
      healthTips: extraNote,
      source: MealSource.aiText,
      createdAt: now,
    );
    await widget.controller.logMeal(meal);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t('battle_logged_toast'))),
    );
    widget.onLogged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ctrl = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('battle_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('battle_subtitle'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _ContextBadge(
                      label:
                          '${s.t('battle_context_goal')}: ${_goalLabel(s, ctrl.profile.goal)}',
                      color: AppColors.primary,
                    ),
                    _ContextBadge(
                      label:
                          '${s.t('battle_remaining')}: ${ctrl.remainingCalories} ${s.t('kcal')} · P ${ctrl.remainingProtein}${s.t('g')}',
                      color: AppColors.calories,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _BattleInputCard(
            label: s.t('battle_option_a'),
            hint: s.t('battle_hint_a'),
            controller: _optionACtrl,
            accentColor: AppColors.carbs,
            pickLabel: s.t('battle_pick_local'),
            onPickLocal: () => _pickLocalFood(_optionACtrl),
          ),
          const SizedBox(height: 8),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.calories.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                'VS',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.calories,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _BattleInputCard(
            label: s.t('battle_option_b'),
            hint: s.t('battle_hint_b'),
            controller: _optionBCtrl,
            accentColor: AppColors.primary,
            pickLabel: s.t('battle_pick_local'),
            onPickLocal: () => _pickLocalFood(_optionBCtrl),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _isComparing ? null : _runBattle,
            icon: _isComparing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.bolt_rounded),
            label: Text(
              _isComparing
                  ? s.t('battle_comparing')
                  : s.t('battle_compare_btn'),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.protein.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.protein),
              ),
            ),
          ],
          if (_result != null) ...[
            const SizedBox(height: 20),
            _BattleResultView(
              result: _result!,
              isDark: isDark,
              selectedMealType: _selectedMealType,
              onMealTypeChanged: (t) => setState(() => _selectedMealType = t),
              onLogWinner: () => _logOption(
                _result!.winningOption,
                extraNote: _result!.verdictReason,
              ),
              onLogA: () => _logOption(_result!.optionA),
              onLogB: () => _logOption(_result!.optionB),
            ),
          ],
        ],
      ),
    );
  }
}

class _ContextBadge extends StatelessWidget {
  const _ContextBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _BattleInputCard extends StatelessWidget {
  const _BattleInputCard({
    required this.label,
    required this.hint,
    required this.controller,
    required this.accentColor,
    required this.pickLabel,
    required this.onPickLocal,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final Color accentColor;
  final String pickLabel;
  final VoidCallback onPickLocal;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
                TextButton.icon(
                  onPressed: onPickLocal,
                  icon: const Icon(Icons.restaurant_menu, size: 16),
                  label: Text(pickLabel),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              controller: controller,
              decoration: InputDecoration(hintText: hint),
            ),
          ],
        ),
      ),
    );
  }
}

class _BattleResultView extends StatelessWidget {
  const _BattleResultView({
    required this.result,
    required this.isDark,
    required this.selectedMealType,
    required this.onMealTypeChanged,
    required this.onLogWinner,
    required this.onLogA,
    required this.onLogB,
  });

  final MealBattleResult result;
  final bool isDark;
  final MealType selectedMealType;
  final ValueChanged<MealType> onMealTypeChanged;
  final VoidCallback onLogWinner;
  final VoidCallback onLogA;
  final VoidCallback onLogB;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final aWins = result.winner == 'A';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      result.verdictBadge,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      result.winningOption.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                result.verdictReason,
                style: const TextStyle(height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _OptionHeader(
                        title: result.optionA.name,
                        serving: result.optionA.servingSize,
                        isWinner: aWins,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _OptionHeader(
                        title: result.optionB.name,
                        serving: result.optionB.servingSize,
                        isWinner: !aWins,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                _ComparisonRow(
                  label: s.t('calories'),
                  valA: '${result.optionA.calories.round()} ${s.t('kcal')}',
                  valB: '${result.optionB.calories.round()} ${s.t('kcal')}',
                  color: AppColors.calories,
                ),
                _ComparisonRow(
                  label: s.t('protein'),
                  valA: '${result.optionA.protein.toStringAsFixed(1)}${s.t('g')}',
                  valB: '${result.optionB.protein.toStringAsFixed(1)}${s.t('g')}',
                  color: AppColors.protein,
                ),
                _ComparisonRow(
                  label: s.t('carbs'),
                  valA: '${result.optionA.carbs.toStringAsFixed(1)}${s.t('g')}',
                  valB: '${result.optionB.carbs.toStringAsFixed(1)}${s.t('g')}',
                  color: AppColors.carbs,
                ),
                _ComparisonRow(
                  label: s.t('fat'),
                  valA: '${result.optionA.fats.toStringAsFixed(1)}${s.t('g')}',
                  valB: '${result.optionB.fats.toStringAsFixed(1)}${s.t('g')}',
                  color: AppColors.fat,
                ),
                _ComparisonRow(
                  label: s.t('battle_fiber'),
                  valA: '${result.optionA.fiber.toStringAsFixed(1)}${s.t('g')}',
                  valB: '${result.optionB.fiber.toStringAsFixed(1)}${s.t('g')}',
                  color: AppColors.primary,
                ),
                _ComparisonRow(
                  label: s.t('battle_satiety'),
                  valA: '${result.optionA.satietyScore} / 10',
                  valB: '${result.optionB.satietyScore} / 10',
                  color: AppColors.water,
                ),
              ],
            ),
          ),
        ),
        if (result.losingOptionTip.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline, color: AppColors.calories),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.t('battle_tip_title'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          result.losingOptionTip,
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          s.t('meal_type'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: MealType.values.map((t) {
            return ChoiceChip(
              label: Text(s.t(t.name)),
              selected: selectedMealType == t,
              onSelected: (_) => onMealTypeChanged(t),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onLogWinner,
          icon: const Icon(Icons.emoji_events_outlined),
          label: Text(
            '${s.t('battle_log_winner')} (${result.winningOption.name})',
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onLogA,
                child: Text(s.t('battle_log_a')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: onLogB,
                child: Text(s.t('battle_log_b')),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OptionHeader extends StatelessWidget {
  const _OptionHeader({
    required this.title,
    required this.serving,
    required this.isWinner,
  });

  final String title;
  final String serving;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (isWinner) ...[
              const Icon(Icons.emoji_events, size: 16, color: AppColors.primary),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: isWinner ? AppColors.primary : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          serving,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11),
        ),
      ],
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.label,
    required this.valA,
    required this.valB,
    required this.color,
  });

  final String label;
  final String valA;
  final String valB;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              valA,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valB,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
