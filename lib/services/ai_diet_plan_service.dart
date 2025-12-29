import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import '../models/user_profile.dart';
import '../config/ai_config.dart';

enum AIProvider {
  azureOpenAI,
  gemini,
}

class AIDietPlanService {
  static final AIDietPlanService _instance = AIDietPlanService._internal();

  factory AIDietPlanService() {
    return _instance;
  }

  AIDietPlanService._internal();

  // Use Azure OpenAI as the default provider
  AIProvider get _provider => AIProvider.azureOpenAI;

  /// Build a comprehensive prompt from user onboarding data
  String _buildDietPlanPrompt({
    required String userName,
    required int? age,
    required double height,
    required double weight,
    required String heightUnit,
    required String weightUnit,
    required String dietType,
    required String healthGoal,
    required double? targetWeight,
    required String activityLevel,
    required String country,
    required String? province,
    required String? city,
    required String? region,
    required List<String> medicalConditions,
    required String? allergies,
    required String? pastMedicalConditions,
  }) {
    final bmi = _calculateBMI(weight, height, heightUnit);
    final tdee = _calculateTDEE(weight, height, age ?? 30, activityLevel);

    return '''
You are an expert nutritionist and diet planner. Based on the following user profile, generate ONLY a personalized, comprehensive 7-day diet plan (with meals, snacks, calories, macros, and shopping list) for the user. 
**Do NOT repeat or summarize the user's profile or entered information in your reply.** 
Your response should be to the point and only include the diet plan, meal details, and shopping list as requested below.

**USER PROFILE (for your reference only, do not include in your reply):**
- Name: $userName
- Age: ${age ?? "Not specified"}
- Height: $height $heightUnit
- Weight: $weight $weightUnit
- BMI: ${bmi.toStringAsFixed(1)}
- Daily TDEE (estimated): ${tdee.toStringAsFixed(0)} calories
- Diet Type Preference: $dietType
- Health Goal: $healthGoal
- Target Weight: ${targetWeight != null ? '$targetWeight $weightUnit' : 'Not specified'}
- Activity Level: $activityLevel
- Medical Conditions: ${medicalConditions.isNotEmpty ? medicalConditions.join(", ") : 'None'}
- Allergies: ${allergies?.isNotEmpty ?? false ? allergies : 'None'}
- Past Medical History: ${pastMedicalConditions?.isNotEmpty ?? false ? pastMedicalConditions : 'None'}
- Country: $country
- Province/State: ${province ?? "Not specified"}
- City: ${city ?? "Not specified"}
- Region/Neighborhood: ${region ?? "Not specified"}

**REQUIREMENTS:**
1. Create a 7-day meal plan with 3 meals per day and 2 snacks.
2. Adjust calorie intake based on the TDEE and health goal.
3. Respect all dietary preferences, allergies, and medical conditions.
4. Consider local foods available in $city, $province.
5. In your recommendations, explicitly take into account the typical season (spring, summer, autumn/fall, or winter) for the user's location at the current date, and prefer seasonal ingredients and appropriate meal types (e.g., lighter, cooling meals in summer; warming, hearty meals in winter). Adjust hydration and temperature-appropriate recipes accordingly.
5. Include macronutrient breakdown (proteins, carbs, fats).
6. For each meal, provide:
   - Meal name and description
   - Ingredients with quantities
   - Brief preparation instructions
   - Estimated calories and macros
7. Include helpful nutrition tips specific to the user's goals and conditions.
8. Do not include steric or stars in text.

**IMPORTANT:**  
Your reply should ONLY include the diet plan, meal details, and shopping list. Do NOT repeat or summarize the user's profile or entered information, do not include unnecessary details and tips.
''';
  }

  /// Calculate BMI (Body Mass Index)
  double _calculateBMI(double weight, double height, String heightUnit) {
    double heightInMeters = heightUnit.toLowerCase() == 'cm' 
        ? height / 100 
        : height * 0.3048; // Convert feet to meters
    return weight / (heightInMeters * heightInMeters);
  }

  /// Calculate TDEE (Total Daily Energy Expenditure)
  double _calculateTDEE(double weight, double height, int age, String activityLevel) {
    // Mifflin-St Jeor formula for BMR (simplified, assuming male for calculation)
    double bmr = (10 * weight) + (6.25 * height) - (5 * age) + 5;
    
    // Activity multipliers
    double activityMultiplier = switch (activityLevel.toLowerCase()) {
      'sedentary' => 1.2,
      'light' => 1.375,
      'moderate' => 1.55,
      'intense' => 1.725,
      'athlete' => 1.9,
      _ => 1.55,
    };

    return bmr * activityMultiplier;
  }

  /// Generate diet plan using Azure OpenAI API
  Future<String> _generateWithAzureOpenAI(String prompt) async {
    try {
      if (!AIConfig.isConfigured()) {
        throw Exception('Azure OpenAI API not configured. Please check AIConfig.');
      }

      final uri = Uri.parse(AIConfig.azureDietPlanEndpoint);
      final body = jsonEncode({
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a professional nutritionist and diet planner. Provide comprehensive, practical, and personalized diet plans.',
          },
          {
            'role': 'user',
            'content': prompt,
          },
        ],
        'temperature': AIConfig.temperature,
        'max_tokens': AIConfig.maxTokens,
      });

      // Retry once on transient network issues (mobile networks can drop TLS connections)
      http.Response response;
      try {
        response = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'api-key': AIConfig.getApiKey(),
              },
              body: body,
            )
            .timeout(AIConfig.apiTimeout);
      } on SocketException catch (_) {
        // quick retry
        response = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'api-key': AIConfig.getApiKey(),
              },
              body: body,
            )
            .timeout(AIConfig.apiTimeout);
      } on http.ClientException catch (_) {
        response = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'api-key': AIConfig.getApiKey(),
              },
              body: body,
            )
            .timeout(AIConfig.apiTimeout);
      }

      // Debug logs for response
      try {
        print('[AIDietPlanService] Azure response status: ${response.statusCode}');
        final respLen = response.body.length ?? 0;
        final snippet = respLen > 300 ? response.body.substring(0, 300) : response.body;
        print('[AIDietPlanService] Azure response body (snippet): $snippet');
      } catch (logErr) {
        print('[AIDietPlanService] Error logging response: $logErr');
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final choices = data['choices'];
        if (choices != null && choices.isNotEmpty) {
          return choices[0]['message']['content'] ?? 'No response received';
        } else {
          throw Exception('Azure OpenAI API returned empty response');
        }
      } else {
        final errorBody = response.body;
        throw Exception('Azure OpenAI API error: ${response.statusCode} - $errorBody');
      }
    } catch (e) {
      if (e.toString().contains('TimeoutException')) {
        throw Exception('Azure OpenAI API request timed out. Please try again.');
      }
      if (e is SocketException || e is http.ClientException) {
        throw Exception(
          'Network error reaching Azure OpenAI. Check your internet/VPN/firewall and that the Azure endpoint is reachable, then try again. ($e)',
        );
      }
      throw Exception('Error calling Azure OpenAI API: $e');
    }
  }

  /// Generate diet plan using Google Gemini API (kept for fallback)
  Future<String> _generateWithGemini(String prompt) async {
    try {
      final String endpoint = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=AIzaSyBZ3mH8i5JplzFpfZBBVgoShlgNGpNN8CM';

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': prompt,
                }
              ],
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 3000,
          },
          'systemInstruction': {
            'parts': [
              {
                'text': 'You are a professional nutritionist and diet planner. Provide comprehensive, practical, and personalized diet plans.',
              }
            ],
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'] ?? 'No response received';
      } else {
        throw Exception('Gemini API error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Error calling Gemini API: $e');
    }
  }

  /// Main method to generate personalized diet plan
  Future<String> generateDietPlan({
    required UserProfile profile,
    required String healthGoal,
    required double? targetWeight,
    required String activityLevel,
    required String country,
    required String? province,
    required String? city,
    required String? region,
    required List<String> medicalConditions,
    required String? allergies,
    required String? pastMedicalConditions,
  }) async {
    if (!AIConfig.isConfigured() && _provider == AIProvider.azureOpenAI) {
      throw Exception('Azure OpenAI API not configured. Please check AIConfig.');
    }

    final prompt = _buildDietPlanPrompt(
      userName: profile.name,
      age: profile.age,
      height: profile.displayHeight,
      weight: profile.displayWeight,
      heightUnit: profile.preferredHeightUnit.symbol,
      weightUnit: profile.preferredWeightUnit.symbol,
      dietType: profile.dietType.displayName,
      healthGoal: healthGoal,
      targetWeight: targetWeight,
      activityLevel: activityLevel,
      country: country,
      province: province,
      city: city,
      region: region,
      medicalConditions: medicalConditions,
      allergies: allergies,
      pastMedicalConditions: pastMedicalConditions,
    );

    // Use Azure OpenAI as the default provider
    switch (_provider) {
      case AIProvider.azureOpenAI:
        // Force use of Azure OpenAI for diet plan generation. Do not fall back to Gemini.
        return await _generateWithAzureOpenAI(prompt);
      case AIProvider.gemini:
        return _generateWithGemini(prompt);
    }
  }
}
