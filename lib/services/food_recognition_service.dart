import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/edamam_config.dart';
import '../models/food_models.dart';

class FoodRecognitionService {
  const FoodRecognitionService();

  String _imageToBase64(File imageFile) {
    final bytes = imageFile.readAsBytesSync();
    return base64Encode(bytes);
  }

  /// Recognize food using Edamam nutrients-from-image API and return calories + macros.
  Future<FoodRecognitionResult> recognizeFoodEdamam(File imageFile) async {
    if (!EdamamConfig.isConfigured) {
      throw FoodRecognitionException(
        'Edamam credentials are not configured. Please set appId and appKey.',
      );
    }

    final base64Image = _imageToBase64(imageFile);
    // Edamam expects a data URI (base64 with mime prefix).
    final dataUri = 'data:image/jpeg;base64,$base64Image';

    final uri = Uri.parse(EdamamConfig.visionEndpoint).replace(
      queryParameters: <String, String>{
        'app_id': EdamamConfig.appId,
        'app_key': EdamamConfig.appKey,
        'beta': 'true',
      },
    );

    final response = await http.post(
      uri,
      headers: const {
        'Content-Type': 'application/json',
      },
      body: jsonEncode(<String, dynamic>{
        'image': dataUri,
      }),
    );

    if (response.statusCode != 200) {
      throw FoodRecognitionException(
        'Edamam vision failed: ${response.statusCode} - ${response.body}',
      );
    }

    final dynamic decoded = jsonDecode(response.body);

    // The nutrients-from-image endpoint can return either:
    // - a single JSON object: { "parsed": {...}, "recipe": { "totalNutrients": {...} } }
    // - or a list of such objects: [ { "parsed": {...}, "recipe": { "totalNutrients": {...} } }, ... ]
    //
    // We normalise this so that `data` is always the first object.
    final Map<String, dynamic> data;
    if (decoded is List && decoded.isNotEmpty) {
      data = (decoded.first as Map).cast<String, dynamic>();
    } else if (decoded is Map) {
      data = decoded.cast<String, dynamic>();
    } else {
      throw FoodRecognitionException('Unexpected response format from Edamam');
    }

    // According to the sample response, nutrients live under `recipe.totalNutrients`.
    final Map<String, dynamic> recipe =
        (data['recipe'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};

    final Map<String, dynamic> totalNutrients =
        (recipe['totalNutrients'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};

    Map<String, dynamic>? nut(String key) =>
        totalNutrients[key] as Map<String, dynamic>?;

    double q(String key) =>
        (nut(key)?['quantity'] as num?)?.toDouble() ?? 0.0;

    // Edamam nutrient keys (kcal, g).
    final double calories = q('ENERC_KCAL');
    final double protein = q('PROCNT');
    final double fat = q('FAT');
    final double carbs = q('CHOCDF');
    final double fiber = q('FIBTG');

    // If Edamam provided a label for the food (under parsed.food.label),
    // use that; otherwise fall back to a generic label.
    String label = 'Meal from image';
    final Map<String, dynamic> parsed =
        (data['parsed'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
    final Map<String, dynamic> parsedFood =
        (parsed['food'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
    final String? labelFromApi = parsedFood['label'] as String?;
    if (labelFromApi != null && labelFromApi.isNotEmpty) {
      label = labelFromApi;
    }
    const double confidence = 1.0;

    return FoodRecognitionResult(
      foodName: label,
      confidence: confidence,
      calories: calories,
      macros: MacroNutrients(
        protein: protein,
        carbs: carbs,
        fats: fat,
        fiber: fiber,
      ),
      // These totals are for the whole recognized meal in the image.
      detectedPortionSize: 'image',
      description: 'Nutrition analysis from Edamam nutrients-from-image API',
      imageId: null,
    );
  }
}

class FoodRecognitionException implements Exception {
  final String message;
  FoodRecognitionException(this.message);

  @override
  String toString() => 'FoodRecognitionException: $message';
}