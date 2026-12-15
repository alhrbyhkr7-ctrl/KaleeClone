import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../domain/entities/ai_meal_analysis.dart';
import '../../domain/entities/meal_battle_result.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/ai_nutrition_service.dart';

class GeminiNutritionService implements AiNutritionService {
  GeminiNutritionService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<AiMealAnalysis> analyzeMeal({
    required String apiKey,
    required String model,
    required String languageCode,
    Uint8List? imageBytes,
    String? imageMimeType,
    String? description,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const AiAnalysisException(
        'missing_key',
        'Gemini API key is missing. Configure it in Settings.',
      );
    }

    if (imageBytes == null &&
        (description == null || description.trim().isEmpty)) {
      throw const AiAnalysisException(
        'empty_input',
        'Provide a meal image or text description.',
      );
    }

    final targetLang = languageCode == 'ar' ? 'Arabic' : 'English';
    final userDesc = description?.trim() ?? '';

    final prompt = '''
You are an expert clinical nutritionist. Analyze the provided food ${imageBytes != null ? 'image' : ''}${imageBytes != null && userDesc.isNotEmpty ? ' and ' : ''}${userDesc.isNotEmpty ? 'description' : ''}.
${userDesc.isNotEmpty ? 'User description: "$userDesc"' : ''}

Respond ONLY with a valid JSON object matching this exact schema:
{
  "food_name": "Descriptive meal name in $targetLang",
  "serving_size": "Estimated serving size in $targetLang (e.g., 1 plate ~350g)",
  "calories": number (total kcal, integer or float),
  "protein_g": number (grams),
  "carbs_g": number (grams),
  "fats_g": number (grams),
  "confidence": number (0.0 to 1.0),
  "health_tips": "1-2 concise practical nutrition tips for this meal in $targetLang"
}
''';

    final parts = <Map<String, dynamic>>[
      {'text': prompt},
      if (imageBytes != null)
        {
          'inline_data': {
            'mime_type': imageMimeType ?? 'image/jpeg',
            'data': base64Encode(imageBytes),
          },
        },
    ];

    final parsed = await _callGeminiJson(
      apiKey: trimmedKey,
      model: model,
      parts: parts,
    );
    return AiMealAnalysis.fromJson(parsed);
  }

  @override
  Future<MealBattleResult> compareMeals({
    required String apiKey,
    required String model,
    required String languageCode,
    required String optionA,
    required String optionB,
    required HealthGoal goal,
    required int remainingCalories,
    required int remainingProtein,
    required int remainingCarbs,
    required int remainingFat,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const AiAnalysisException(
        'missing_key',
        'Gemini API key is missing. Configure it in Settings.',
      );
    }

    if (optionA.trim().isEmpty || optionB.trim().isEmpty) {
      throw const AiAnalysisException(
        'empty_input',
        'Please enter both Option A and Option B.',
      );
    }

    final targetLang = languageCode == 'ar' ? 'Arabic' : 'English';
    final goalText = switch (goal) {
      HealthGoal.lose => 'Cutting / Weight Loss',
      HealthGoal.gain => 'Bulking / Muscle Gain',
      HealthGoal.maintain => 'Weight Maintenance',
    };

    final prompt = '''
You are a sports nutritionist helping a user decide between two meal options.
User Goal: $goalText
Remaining Daily Budget: $remainingCalories kcal, Protein ${remainingProtein}g, Carbs ${remainingCarbs}g, Fats ${remainingFat}g.

Option A: "${optionA.trim()}"
Option B: "${optionB.trim()}"

Compare both meals head-to-head. Score Satiety (1-10) based on protein density, fiber, and food volume.
Determine which option aligns better with the user's goal and remaining daily macros.
Write all text fields (names, serving sizes, verdict_badge, verdict_reason, losing_option_tip) in $targetLang.
For verdict_badge, use a concise trophy label such as "🏆 الأفضل للتنشيف" / "🏆 الأفضل للضخامة العضلية" / "🏆 الأفضل للتوازن" (or English equivalent if language is English).

Respond ONLY with a valid JSON object matching this exact schema:
{
  "option_a": {
    "name": "Clean meal name in $targetLang",
    "serving_size": "Typical portion in $targetLang",
    "kcal": number,
    "protein": number,
    "carbs": number,
    "fats": number,
    "fiber": number,
    "satiety_score": integer (1 to 10)
  },
  "option_b": {
    "name": "Clean meal name in $targetLang",
    "serving_size": "Typical portion in $targetLang",
    "kcal": number,
    "protein": number,
    "carbs": number,
    "fats": number,
    "fiber": number,
    "satiety_score": integer (1 to 10)
  },
  "winner": "A" or "B",
  "verdict_badge": "Trophy verdict badge in $targetLang",
  "verdict_reason": "Concise 2-sentence explanation in $targetLang of why the winner fits the user's goal and remaining macros",
  "losing_option_tip": "1 practical modification tip in $targetLang to optimize the losing option if the user still craves it"
}
''';

    final parsed = await _callGeminiJson(
      apiKey: trimmedKey,
      model: model,
      parts: [
        {'text': prompt},
      ],
    );
    return MealBattleResult.fromJson(parsed);
  }

  Future<Map<String, dynamic>> _callGeminiJson({
    required String apiKey,
    required String model,
    required List<Map<String, dynamic>> parts,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );

    final body = jsonEncode({
      'contents': [
        {'parts': parts},
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
      },
    });

    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: body,
          )
          .timeout(const Duration(seconds: 45));
    } catch (e) {
      throw AiAnalysisException('network_error', 'Network error: $e');
    }

    if (response.statusCode != 200) {
      String detail = 'HTTP ${response.statusCode}';
      try {
        final errJson = jsonDecode(response.body) as Map<String, dynamic>;
        final msg = (errJson['error'] as Map<String, dynamic>?)?['message'];
        if (msg != null) detail = msg.toString();
      } catch (_) {}
      throw AiAnalysisException('api_error_${response.statusCode}', detail);
    }

    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw const AiAnalysisException(
          'empty_response',
          'Gemini returned no candidates.',
        );
      }

      final firstCandidate = candidates.first as Map<String, dynamic>;
      final content = firstCandidate['content'] as Map<String, dynamic>?;
      final contentParts = content?['parts'] as List<dynamic>?;
      if (contentParts == null || contentParts.isEmpty) {
        throw const AiAnalysisException(
          'empty_parts',
          'Gemini returned empty content.',
        );
      }

      final rawText =
          ((contentParts.first as Map<String, dynamic>)['text'] ?? '')
              .toString()
              .trim();
      final cleanedJson = _stripMarkdownFences(rawText);
      return jsonDecode(cleanedJson) as Map<String, dynamic>;
    } on AiAnalysisException {
      rethrow;
    } catch (e) {
      throw AiAnalysisException(
        'parse_error',
        'Failed to parse Gemini JSON: $e',
      );
    }
  }

  String _stripMarkdownFences(String raw) {
    var text = raw.trim();
    if (text.startsWith('```')) {
      final firstNewline = text.indexOf('\n');
      if (firstNewline != -1) {
        text = text.substring(firstNewline + 1);
      }
      if (text.endsWith('```')) {
        text = text.substring(0, text.length - 3);
      }
    }
    return text.trim();
  }
}
