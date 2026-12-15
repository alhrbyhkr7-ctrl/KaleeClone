import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/nutrition_constants.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/nutrition_calculator.dart';
import '../../../domain/entities/nutrition_targets.dart';
import '../../state/app_controller.dart';
import '../onboarding/onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiKeyController;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _apiKeyController = TextEditingController(
      text: widget.controller.geminiApiKey,
    );
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveApiKey() async {
    final s = AppStrings.of(context);
    await widget.controller.saveGeminiApiKey(_apiKeyController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t('key_saved_toast'))),
    );
  }

  Future<void> _showEditTargetsDialog() async {
    final s = AppStrings.of(context);
    final t = widget.controller.targets;
    final pCtrl = TextEditingController(text: '${t.proteinGrams}');
    final cCtrl = TextEditingController(text: '${t.carbsGrams}');
    final fCtrl = TextEditingController(text: '${t.fatGrams}');

    final updated = await showDialog<NutritionTargets>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('edit_targets_manually')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.t('auto_calc_note'),
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('protein')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: cCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('carbs')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: fCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('fat')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final p = int.tryParse(pCtrl.text.trim()) ?? t.proteinGrams;
              final c = int.tryParse(cCtrl.text.trim()) ?? t.carbsGrams;
              final f = int.tryParse(fCtrl.text.trim()) ?? t.fatGrams;
              final kcal = NutritionCalculator.caloriesFromMacros(
                proteinGrams: p,
                carbsGrams: c,
                fatGrams: f,
              );
              Navigator.of(ctx).pop(
                NutritionTargets(
                  calories: kcal,
                  proteinGrams: p,
                  carbsGrams: c,
                  fatGrams: f,
                ),
              );
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );

    pCtrl.dispose();
    cCtrl.dispose();
    fCtrl.dispose();

    if (updated != null) {
      await widget.controller.updateTargets(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('targets_updated'))),
      );
    }
  }

  Future<void> _showWaterGoalDialog() async {
    final s = AppStrings.of(context);
    final wCtrl = TextEditingController(
      text: '${widget.controller.profile.waterGoalMl}',
    );
    final goal = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('water_goal_label')),
        content: TextField(
          controller: wCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: s.t('water_goal_label')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(wCtrl.text.trim());
              if (val != null) Navigator.of(ctx).pop(val);
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    wCtrl.dispose();
    if (goal != null) {
      await widget.controller.updateWaterGoal(goal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ctrl = widget.controller;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('settings_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            s.t('gemini_section'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        ctrl.hasGeminiKey
                            ? Icons.verified_user
                            : Icons.key_off_outlined,
                        size: 18,
                        color: ctrl.hasGeminiKey
                            ? AppColors.primary
                            : AppColors.calories,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        ctrl.hasGeminiKey
                            ? s.t('gemini_key_saved')
                            : s.t('gemini_key_missing'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: ctrl.hasGeminiKey
                              ? AppColors.primary
                              : AppColors.calories,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      labelText: s.t('gemini_key_label'),
                      hintText: s.t('gemini_key_hint'),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureKey ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _saveApiKey,
                          child: Text(s.t('save_key')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          _apiKeyController.clear();
                          _saveApiKey();
                        },
                        child: Text(s.t('clear_key')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: NutritionConstants.availableGeminiModels
                            .contains(ctrl.geminiModel)
                        ? ctrl.geminiModel
                        : NutritionConstants.defaultGeminiModel,
                    decoration: InputDecoration(
                      labelText: s.t('gemini_model_label'),
                    ),
                    items: NutritionConstants.availableGeminiModels
                        .map(
                          (m) => DropdownMenuItem(value: m, child: Text(m)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) ctrl.setGeminiModel(val);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.t('preferences_section'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(s.t('language_label')),
                  trailing: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ar', label: Text('العربية')),
                      ButtonSegment(value: 'en', label: Text('EN')),
                    ],
                    selected: {ctrl.localeCode},
                    onSelectionChanged: (sel) => ctrl.setLocale(sel.first),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(s.t('theme_label')),
                  trailing: DropdownButton<ThemeMode>(
                    value: ctrl.themeMode,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text(s.t('theme_system')),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text(s.t('theme_light')),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text(s.t('theme_dark')),
                      ),
                    ],
                    onChanged: (mode) {
                      if (mode != null) ctrl.setThemeMode(mode);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.t('goals_section'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calculate_outlined),
                  title: Text(s.t('recalculate_goals')),
                  subtitle: Text(
                    '${ctrl.targets.calories} ${s.t('kcal')} · P ${ctrl.targets.proteinGrams}${s.t('g')} · C ${ctrl.targets.carbsGrams}${s.t('g')} · F ${ctrl.targets.fatGrams}${s.t('g')}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OnboardingScreen(
                          controller: ctrl,
                          isRecalculateMode: true,
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: Text(s.t('edit_targets_manually')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showEditTargetsDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.water_drop_outlined),
                  title: Text(s.t('water_goal_label')),
                  subtitle: Text('${ctrl.profile.waterGoalMl} ${s.t('ml')}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showWaterGoalDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
