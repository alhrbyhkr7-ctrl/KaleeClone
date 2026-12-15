import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../domain/entities/ai_meal_analysis.dart';
import '../../../domain/entities/meal_entry.dart';
import '../../../domain/repositories/ai_nutrition_service.dart';
import '../../state/app_controller.dart';

class AiMealScannerScreen extends StatefulWidget {
  const AiMealScannerScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
    this.initialMealType = MealType.lunch,
    this.onSaved,
  });

  final AppController controller;
  final VoidCallback onOpenSettings;
  final MealType initialMealType;
  final VoidCallback? onSaved;

  @override
  State<AiMealScannerScreen> createState() => _AiMealScannerScreenState();
}

class _AiMealScannerScreenState extends State<AiMealScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _servingController = TextEditingController();
  final TextEditingController _caloriesController = TextEditingController();
  final TextEditingController _proteinController = TextEditingController();
  final TextEditingController _carbsController = TextEditingController();
  final TextEditingController _fatController = TextEditingController();

  XFile? _pickedImage;
  Uint8List? _imageBytes;
  bool _isAnalyzing = false;
  String? _errorMessage;
  AiMealAnalysis? _analysis;
  late MealType _selectedMealType;

  @override
  void initState() {
    super.initState();
    _selectedMealType = widget.initialMealType;
  }

  @override
  void dispose() {
    _descController.dispose();
    _nameController.dispose();
    _servingController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedImage = file;
        _imageBytes = bytes;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    }
  }

  Future<void> _runAnalysis() async {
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

    if (_imageBytes == null && _descController.text.trim().isEmpty) {
      setState(() => _errorMessage = s.t('ai_need_input'));
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.controller.analyzeMealWithAi(
        imageBytes: _imageBytes,
        imageMimeType: 'image/jpeg',
        description: _descController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _analysis = result;
        _nameController.text = result.foodName;
        _servingController.text = result.servingSize;
        _caloriesController.text = result.calories.round().toString();
        _proteinController.text = result.proteinGrams.toStringAsFixed(1);
        _carbsController.text = result.carbsGrams.toStringAsFixed(1);
        _fatController.text = result.fatsGrams.toStringAsFixed(1);
      });
    } on AiAnalysisException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  Future<void> _saveMeal() async {
    final s = AppStrings.of(context);
    final now = DateTime.now();
    final meal = MealEntry(
      id: 'meal_${now.millisecondsSinceEpoch}',
      dateKey: widget.controller.selectedDateKey,
      name: _nameController.text.trim().isEmpty
          ? 'Meal'
          : _nameController.text.trim(),
      mealType: _selectedMealType,
      servingSize: _servingController.text.trim().isEmpty
          ? '1 serving'
          : _servingController.text.trim(),
      calories: double.tryParse(_caloriesController.text) ?? 0,
      protein: double.tryParse(_proteinController.text) ?? 0,
      carbs: double.tryParse(_carbsController.text) ?? 0,
      fat: double.tryParse(_fatController.text) ?? 0,
      healthTips: _analysis?.healthTips ?? '',
      imagePath: _pickedImage?.path,
      source: _imageBytes != null ? MealSource.aiPhoto : MealSource.aiText,
      createdAt: now,
    );

    await widget.controller.addMeal(meal);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t('ai_saved'))),
    );
    setState(() {
      _pickedImage = null;
      _imageBytes = null;
      _descController.clear();
      _analysis = null;
    });
    widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('ai_scanner_title')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Container(
                      height: 190,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isDark
                            ? AppColors.darkBackground
                            : AppColors.cameraBg,
                      ),
                      child: _pickedImage != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.file(
                                    File(_pickedImage!.path),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: IconButton.filled(
                                    onPressed: () => setState(() {
                                      _pickedImage = null;
                                      _imageBytes = null;
                                    }),
                                    icon: const Icon(Icons.close, size: 18),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.fastfood_outlined,
                                  size: 48,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(height: 8),
                                Text(s.t('scan_with_ai_desc')),
                              ],
                            ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isAnalyzing
                                ? null
                                : () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: Text(s.t('ai_take_photo')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isAnalyzing
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(s.t('ai_pick_gallery')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: s.t('ai_describe_label'),
                hintText: s.t('ai_describe_hint'),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _isAnalyzing ? null : _runAnalysis,
              icon: _isAnalyzing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                _isAnalyzing ? s.t('ai_analyzing') : s.t('ai_analyze_btn'),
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
            if (_analysis != null) ...[
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.t('ai_result_title'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${(_analysis!.confidence * 100).round()}%',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.12),
                            side: BorderSide.none,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(labelText: s.t('meal_name')),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _servingController,
                        decoration:
                            InputDecoration(labelText: s.t('serving_size')),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _caloriesController,
                              keyboardType: TextInputType.number,
                              decoration:
                                  InputDecoration(labelText: s.t('calories')),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _proteinController,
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
                              controller: _carbsController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration:
                                  InputDecoration(labelText: s.t('carbs')),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _fatController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(labelText: s.t('fat')),
                            ),
                          ),
                        ],
                      ),
                      if (_analysis!.healthTips.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.t('ai_health_tips'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(_analysis!.healthTips),
                            ],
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
                        children: MealType.values.map((type) {
                          return ChoiceChip(
                            label: Text(s.t(type.name)),
                            selected: _selectedMealType == type,
                            onSelected: (_) =>
                                setState(() => _selectedMealType = type),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _saveMeal,
                        child: Text(s.t('add_meal')),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
