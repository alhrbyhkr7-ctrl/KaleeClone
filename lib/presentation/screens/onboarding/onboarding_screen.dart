import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/nutrition_calculator.dart';
import '../../../domain/entities/nutrition_targets.dart';
import '../../../domain/entities/user_profile.dart';
import '../../state/app_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.controller,
    this.isRecalculateMode = false,
  });

  final AppController controller;
  final bool isRecalculateMode;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 6;

  late int _step;
  late TextEditingController _nameController;
  late Gender _gender;
  late int _age;
  late double _heightCm;
  late double _weightKg;
  late double _targetWeightKg;
  late ActivityLevel _activityLevel;
  late HealthGoal _goal;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.profile;
    _step = widget.isRecalculateMode ? 1 : 0;
    _nameController = TextEditingController(text: p.name);
    _gender = p.gender;
    _age = p.age;
    _heightCm = p.heightCm;
    _weightKg = p.weightKg;
    _targetWeightKg = p.targetWeightKg;
    _activityLevel = p.activityLevel;
    _goal = p.goal;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  UserProfile get _draftProfile => widget.controller.profile.copyWith(
        name: _nameController.text.trim(),
        gender: _gender,
        age: _age,
        heightCm: _heightCm,
        weightKg: _weightKg,
        targetWeightKg: _targetWeightKg,
        activityLevel: _activityLevel,
        goal: _goal,
      );

  NutritionTargets get _computedTargets =>
      NutritionCalculator.calculateTargets(_draftProfile);

  Future<void> _finish() async {
    await widget.controller.completeOnboarding(
      _draftProfile,
      _computedTargets,
    );
    if (!mounted) return;
    if (widget.isRecalculateMode) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = (_step + 1) / _totalSteps;

    return Scaffold(
      appBar: AppBar(
        leading: _step > (widget.isRecalculateMode ? 1 : 0)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                onPressed: () => setState(() => _step--),
              )
            : (widget.isRecalculateMode
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null),
        title: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: isDark ? AppColors.darkTrack : AppColors.lightTrack,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              final nextCode = s.isArabic ? 'en' : 'ar';
              widget.controller.setLocale(nextCode);
            },
            child: Text(s.isArabic ? 'EN' : 'عربي'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _buildStepBody(s, isDark),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: FilledButton(
                onPressed: () {
                  if (_step < _totalSteps - 1) {
                    setState(() => _step++);
                  } else {
                    _finish();
                  }
                },
                child: Text(
                  _step == _totalSteps - 1
                      ? s.t('start_journey')
                      : s.t('next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBody(AppStrings s, bool isDark) {
    return switch (_step) {
      0 => _buildWelcomeStep(s, isDark),
      1 => _buildProfileStep(s),
      2 => _buildBodyStep(s, isDark),
      3 => _buildActivityStep(s),
      4 => _buildGoalStep(s),
      _ => _buildPlanStep(s, isDark),
    };
  }

  Widget _buildWelcomeStep(AppStrings s, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(
            Icons.eco_rounded,
            size: 40,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          s.t('onb_welcome_title'),
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Text(
          s.t('onb_welcome_sub'),
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 28),
        _FeatureTile(
          icon: Icons.camera_alt_rounded,
          color: AppColors.primary,
          title: s.t('scan_with_ai'),
          subtitle: s.t('scan_with_ai_desc'),
        ),
        const SizedBox(height: 12),
        _FeatureTile(
          icon: Icons.pie_chart_rounded,
          color: AppColors.calories,
          title: s.t('onb_step_plan'),
          subtitle: s.t('onb_step_plan_sub'),
        ),
        const SizedBox(height: 12),
        _FeatureTile(
          icon: Icons.water_drop_rounded,
          color: AppColors.water,
          title: s.t('water_tracker'),
          subtitle: s.t('progress_title'),
        ),
      ],
    );
  }

  Widget _buildProfileStep(AppStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('onb_step_profile'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(s.t('onb_step_profile_sub')),
        const SizedBox(height: 20),
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: s.t('onb_name_hint'),
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          s.t('onb_gender'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SelectCard(
                label: s.t('male'),
                icon: Icons.male,
                selected: _gender == Gender.male,
                onTap: () => setState(() => _gender = Gender.male),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SelectCard(
                label: s.t('female'),
                icon: Icons.female,
                selected: _gender == Gender.female,
                onTap: () => setState(() => _gender = Gender.female),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              s.t('age'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              '$_age ${s.t('years')}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: _age.toDouble(),
          min: 14,
          max: 85,
          divisions: 71,
          activeColor: AppColors.primary,
          onChanged: (v) => setState(() => _age = v.round()),
        ),
      ],
    );
  }

  Widget _buildBodyStep(AppStrings s, bool isDark) {
    final bmi = NutritionCalculator.calculateBmi(
      weightKg: _weightKg,
      heightCm: _heightCm,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('onb_step_body'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(s.t('onb_step_body_sub')),
        const SizedBox(height: 20),
        _SliderCard(
          label: s.t('height'),
          valueText: '${_heightCm.round()} ${s.t('cm')}',
          value: _heightCm,
          min: 130,
          max: 220,
          onChanged: (v) => setState(() => _heightCm = v.roundToDouble()),
        ),
        const SizedBox(height: 14),
        _SliderCard(
          label: s.t('current_weight'),
          valueText: '${_weightKg.toStringAsFixed(1)} ${s.t('kg')}',
          value: _weightKg,
          min: 35,
          max: 180,
          onChanged: (v) =>
              setState(() => _weightKg = double.parse(v.toStringAsFixed(1))),
        ),
        const SizedBox(height: 14),
        _SliderCard(
          label: s.t('target_weight'),
          valueText: '${_targetWeightKg.toStringAsFixed(1)} ${s.t('kg')}',
          value: _targetWeightKg,
          min: 35,
          max: 180,
          onChanged: (v) => setState(
            () => _targetWeightKg = double.parse(v.toStringAsFixed(1)),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  s.t('bmi_label'),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                Text(
                  bmi.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityStep(AppStrings s) {
    final options = [
      (ActivityLevel.sedentary, 'act_sedentary', 'act_sedentary_desc'),
      (ActivityLevel.lightlyActive, 'act_light', 'act_light_desc'),
      (ActivityLevel.moderatelyActive, 'act_moderate', 'act_moderate_desc'),
      (ActivityLevel.veryActive, 'act_very', 'act_very_desc'),
      (ActivityLevel.extremelyActive, 'act_extreme', 'act_extreme_desc'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('onb_step_activity'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(s.t('onb_step_activity_sub')),
        const SizedBox(height: 20),
        for (final item in options) ...[
          _OptionTile(
            title: s.t(item.$2),
            subtitle: s.t(item.$3),
            selected: _activityLevel == item.$1,
            onTap: () => setState(() => _activityLevel = item.$1),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildGoalStep(AppStrings s) {
    final goals = [
      (HealthGoal.lose, 'goal_lose', 'goal_lose_desc'),
      (HealthGoal.maintain, 'goal_maintain', 'goal_maintain_desc'),
      (HealthGoal.gain, 'goal_gain', 'goal_gain_desc'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('onb_step_goal'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(s.t('onb_step_goal_sub')),
        const SizedBox(height: 20),
        for (final item in goals) ...[
          _OptionTile(
            title: s.t(item.$2),
            subtitle: s.t(item.$3),
            selected: _goal == item.$1,
            onTap: () => setState(() => _goal = item.$1),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildPlanStep(AppStrings s, bool isDark) {
    final t = _computedTargets;
    final bmr = NutritionCalculator.calculateBmr(
      gender: _gender,
      age: _age,
      weightKg: _weightKg,
      heightCm: _heightCm,
    );
    final tdee = NutritionCalculator.calculateTdee(
      bmr: bmr,
      activityLevel: _activityLevel,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('onb_step_plan'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(s.t('onb_step_plan_sub')),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  s.t('calories'),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${t.calories} ${s.t('kcal')}',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: AppColors.calories,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'BMR: ${bmr.round()} · TDEE: ${tdee.round()} ${s.t('kcal')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                const Divider(height: 28),
                Row(
                  children: [
                    _PlanMacroCell(
                      label: s.t('protein'),
                      value: '${t.proteinGrams}${s.t('g')}',
                      color: AppColors.protein,
                    ),
                    _PlanMacroCell(
                      label: s.t('carbs'),
                      value: '${t.carbsGrams}${s.t('g')}',
                      color: AppColors.carbs,
                    ),
                    _PlanMacroCell(
                      label: s.t('fat'),
                      value: '${t.fatGrams}${s.t('g')}',
                      color: AppColors.fat,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
      ),
    );
  }
}

class _SelectCard extends StatelessWidget {
  const _SelectCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: selected
                ? AppColors.primary
                : Theme.of(context).dividerColor.withValues(alpha: 0.4),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: selected ? AppColors.primary : null,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.primary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderCard extends StatelessWidget {
  const _SliderCard({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  valueText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              activeColor: AppColors.primary,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: selected
                ? AppColors.primary
                : Theme.of(context).dividerColor.withValues(alpha: 0.4),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanMacroCell extends StatelessWidget {
  const _PlanMacroCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
