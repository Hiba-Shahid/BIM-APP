import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../router/app_routes.dart';
import '../../services/ai_diet_plan_service.dart';
import '../../models/user_profile.dart';
import '../widgets/primary_button.dart';
import '../../data/models/diet_plan_models.dart';
import '../../data/data_manager.dart';

class AIDietPlanScreen extends StatefulWidget {
  final UserProfile profile;
  final String healthGoal;
  final double? targetWeight;
  final String activityLevel;
  final String country;
  final String? province;
  final String? city;
  final String? region;
  final List<String> medicalConditions;
  final String? allergies;
  final String? pastMedicalConditions;

  const AIDietPlanScreen({
    super.key,
    required this.profile,
    required this.healthGoal,
    required this.targetWeight,
    required this.activityLevel,
    required this.country,
    required this.province,
    required this.city,
    required this.region,
    required this.medicalConditions,
    required this.allergies,
    required this.pastMedicalConditions,
  });

  @override
  State<AIDietPlanScreen> createState() => _AIDietPlanScreenState();
}

class _AIDietPlanScreenState extends State<AIDietPlanScreen> {
  late final AIDietPlanService _aiService;
  String? _dietPlan;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _savedPlanId;
  String? _errorMessage;
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _chatHistory = [];

  // store generated days to render Day 1..7 and their meals
  List<DietPlanDay> _days = [];
  Map<String, String> _parsedSections = {};

  @override
  void initState() {
    super.initState();
    _aiService = AIDietPlanService();
    DataManager.instance.ensureInitialized().then((_) {
      if (mounted) setState(() {});
    }).catchError((e) {
      if (kDebugMode) print('[AIDietPlanScreen] DataManager init error: $e');
    });
    _generateDietPlan();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _generateDietPlan() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _parsedSections.clear();
      _days = [];
    });

    try {
      final plan = await _aiService.generateDietPlan(
        profile: widget.profile,
        healthGoal: widget.healthGoal,
        targetWeight: widget.targetWeight,
        activityLevel: widget.activityLevel,
        country: widget.country,
        province: widget.province,
        city: widget.city,
        region: widget.region,
        medicalConditions: widget.medicalConditions,
        allergies: widget.allergies,
        pastMedicalConditions: widget.pastMedicalConditions,
      );

      setState(() {
        _dietPlan = plan;
        _isLoading = false;
        _parseDietPlan(plan);
        _days = _createDaysFromPlan(plan);
        _chatHistory.add({'role': 'assistant', 'message': plan});
      });
    } catch (e) {
      if (kDebugMode) print('[AIDietPlanScreen] Error: $e');
      setState(() {
        _errorMessage = 'Error generating diet plan: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _parseDietPlan(String plan) {
    final sections = <String, String>{};
    final lines = plan.split('\n');
    String currentSection = 'Overview';
    String currentContent = '';

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final isHeader = trimmed.endsWith(':') ||
          (trimmed.toUpperCase() == trimmed && trimmed.length < 50) ||
          trimmed.contains('##') ||
          trimmed.contains('Day ') ||
          trimmed.toLowerCase().contains('nutrition') ||
          trimmed.contains('Meal');
      if (isHeader) {
        if (currentContent.isNotEmpty)
          sections[currentSection] = currentContent.trim();
        currentSection = trimmed.replaceAll(':', '').replaceAll('#', '').trim();
        currentContent = '';
      } else {
        currentContent += '$trimmed\n';
      }
    }
    if (currentContent.isNotEmpty)
      sections[currentSection] = currentContent.trim();

    setState(() => _parsedSections = sections);
  }

  List<InlineSpan> _formatText(String text) {
    final spans = <InlineSpan>[];
    final lines = text.split('\n');
    for (final line in lines) {
      final t = line.trim();
      if (t.isEmpty) {
        spans.add(const TextSpan(text: '\n'));
        continue;
      }
      if (t.startsWith('- ') || t.startsWith('• ') || t.startsWith('* ')) {
        spans.add(const WidgetSpan(
            child: Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.circle, size: 6, color: Colors.black87))));
        spans.add(TextSpan(
            text: ' ${t.replaceFirst(RegExp(r'^[-•*]\s*'), '')}\n',
            style: TextStyle(color: Colors.black87)));
      } else if (t.contains('**')) {
        final parts = t.split('**');
        for (int i = 0; i < parts.length; i++) {
          if (i % 2 == 1) {
            spans.add(TextSpan(
                text: parts[i],
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Color(0xFF2C5446))));
          } else {
            spans.add(TextSpan(
                text: parts[i], style: TextStyle(color: Colors.black87)));
          }
        }
        spans.add(const TextSpan(text: '\n'));
      } else {
        spans.add(
            TextSpan(text: '$t\n', style: TextStyle(color: Colors.black87)));
      }
    }
    return spans;
  }

  Widget _buildSectionCard(String title, String content, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: Colors.black, size: 18)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: Colors.black, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 12),
        RichText(
            text: TextSpan(
                style: const TextStyle(height: 1.6, fontSize: 14),
                children: _formatText(content))),
      ]),
    );
  }

  Widget _buildNutritionMetric(
      String label, String value, IconData icon, Color color) {
    return Column(children: [
      Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: color.withOpacity(0.18),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22)),
      const SizedBox(height: 8),
      Text(value,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold)),
      Text(label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
    ]);
  }

  Widget _buildMealTile(PlannedMeal meal) {
    double calories = 0, protein = 0, carbs = 0, fat = 0;
    for (final f in meal.foods) {
      final n = f.nutrition;
      calories += (n.calories ?? 0);
      protein += (n.protein ?? 0);
      carbs += (n.carbs ?? 0);
      fat += (n.fat ?? 0);
    }

    return ExpansionTile(
      collapsedBackgroundColor: Colors.transparent,
      backgroundColor: Colors.white.withOpacity(0.02),
      tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      title: Row(children: [
        const SizedBox(width: 4),
        // Show meal type (Breakfast/Lunch/Snack) in collapsed header
        Expanded(
            child: Text(_mealTypeLabel(meal.mealType),
                style: const TextStyle(
                    color: Colors.black, fontWeight: FontWeight.w600))),
        Text('${meal.servings} sv',
            style: const TextStyle(color: Colors.black87)),
      ]),
      children: [
        // When expanded, if a dish name is available (meal.name) and it's not
        // the same as the meal type, display it above ingredients.
        if (meal.name.isNotEmpty &&
            meal.name.toLowerCase() != meal.mealType.name)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              meal.name,
              style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
          ),

        if (meal.instructions != null && meal.instructions!.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Text('Preparation: ${meal.instructions}',
                  style: const TextStyle(color: Colors.black87))),
        if (meal.foods.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Align(
              alignment: Alignment.centerLeft,
              child: Text('Ingredients:',
                  style: TextStyle(
                      color: Colors.black, fontWeight: FontWeight.w600))),
          const SizedBox(height: 8),
          ...meal.foods.map((f) {
            final qty = (f.unit.isNotEmpty)
                ? '${f.quantity} ${f.unit}'
                : '${f.quantity}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Row(children: [
                const Icon(Icons.circle, size: 6, color: Colors.white54),
                const SizedBox(width: 8),
                Expanded(
                    child: Text('${f.name} — $qty',
                        style: const TextStyle(color: Colors.black87))),
              ]),
            );
          }),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.01),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withOpacity(0.03))),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _buildNutritionMetric('kcal', calories.toInt().toString(),
                Icons.local_fire_department, const Color(0xFFFF9800)),
            _buildNutritionMetric('Protein', '${protein.toStringAsFixed(0)}g',
                Icons.fitness_center, const Color(0xFF4CAF50)),
            _buildNutritionMetric('Carbs', '${carbs.toStringAsFixed(0)}g',
                Icons.energy_savings_leaf, const Color(0xFF2196F3)),
            _buildNutritionMetric('Fat', '${fat.toStringAsFixed(0)}g',
                Icons.water_drop, const Color(0xFFE91E63)),
          ]),
        ),
      ],
    );
  }

  Widget _buildNutritionSummary() {
    final targets = _extractNutritionTargets(_dietPlan ?? '');
    // ensure null-safe formatting
    final kcal = ((targets.dailyCalories ?? 0).toInt()).toString();
    final protein = (targets.dailyProtein ?? 0).toStringAsFixed(0);
    final carbs = (targets.dailyCarbs ?? 0).toStringAsFixed(0);
    final fat = (targets.dailyFat ?? 0).toStringAsFixed(0);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.04)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _buildNutritionMetric(
            'kcal', kcal, Icons.local_fire_department, const Color(0xFFFF9800)),
        _buildNutritionMetric('Protein', '${protein}g', Icons.fitness_center,
            const Color(0xFF4CAF50)),
        _buildNutritionMetric('Carbs', '${carbs}g', Icons.energy_savings_leaf,
            const Color(0xFF2196F3)),
        _buildNutritionMetric(
            'Fat', '${fat}g', Icons.water_drop, const Color(0xFFE91E63)),
      ]),
    );
  }

  Widget _buildDietPlanView(ThemeData theme) {
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF5DB075), Color(0xFF92CDA8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.auto_awesome,
                      color: Colors.white, size: 28)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('AI-Powered Diet Plan',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18)),
                    const SizedBox(height: 4),
                    Text('Personalized for ${widget.profile.name}',
                        style: TextStyle(color: Colors.white.withOpacity(0.9))),
                  ])),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 6, children: [
              _buildTag('Goal: ${widget.healthGoal}', theme, Colors.white),
              _buildTag('Diet: ${widget.profile.dietType.displayName}', theme,
                  Colors.white),
              _buildTag(
                  'Activity: ${widget.activityLevel}', theme, Colors.white),
              if (widget.targetWeight != null)
                _buildTag(
                    'Target: ${widget.targetWeight} kg', theme, Colors.white),
            ]),
          ]),
        ),

        // Nutrition summary
        if (_dietPlan != null)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildNutritionSummary()),

        // 7 Day tiles
        if (_days.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
                children: _days.map((day) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.01),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.03))),
                child: ExpansionTile(
                  tilePadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  childrenPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  title: Row(children: [
                    Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 72, 147, 93)
                                .withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10)),
                        child: Text('Day ${day.dayNumber}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(day.dayName ?? '',
                            style: const TextStyle(color: Colors.white70))),
                    Text('${day.meals.length} meals',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                  ]),
                  children: [
                    Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        child: Column(
                            children: day.meals
                                .map((m) => _buildMealTile(m))
                                .toList()))
                  ],
                ),
              );
            }).toList()),
          ),

        // Parsed sections
        if (_parsedSections.isNotEmpty)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                  children: _parsedSections.entries
                      .map((e) => _buildSectionCard(
                          e.key, e.value, _getIconForSection(e.key)))
                      .toList())),

        const SizedBox(height: 96), // space for bottom bar
      ]),
    );
  }

  IconData _getIconForSection(String sectionTitle) {
    final lower = sectionTitle.toLowerCase();
    if (lower.contains('overview') || lower.contains('summary'))
      return Icons.description;
    if (lower.contains('day') || lower.contains('schedule'))
      return Icons.calendar_today;
    if (lower.contains('meal') || lower.contains('food'))
      return Icons.restaurant;
    if (lower.contains('nutrition') || lower.contains('macro'))
      return Icons.monitor_weight;
    if (lower.contains('tip') || lower.contains('advice'))
      return Icons.lightbulb;
    return Icons.info;
  }

  Widget _buildTag(String text, ThemeData theme, Color textColor) {
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.08))),
        child: Text(text, style: TextStyle(color: textColor, fontSize: 13)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFA4C3B2),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF2D5740)),
            onPressed: () => context.go(AppRoutes.home)),
        title: const Text('AI Diet Planner',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF2D5740))),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh, color: Color(0xFF2D5740)),
              onPressed: _generateDietPlan,
              tooltip: 'Regenerate plan'),
          IconButton(
            icon: Icon(
                _savedPlanId != null ? Icons.bookmark : Icons.bookmark_outline,
                color: const Color(0xFF2D5740)),
            onPressed: _isSaving ? null : _saveDietPlan,
            tooltip: _isSaving
                ? 'Saving...'
                : (_savedPlanId != null ? 'Plan Saved' : 'Save plan'),
          ),
        ],
      ),
      body: Stack(children: [
        Container(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white])),
          child: Column(children: [
            Expanded(
                child: _isLoading
                    ? _buildLoading()
                    : (_errorMessage != null
                        ? _buildError()
                        : _buildDietPlanView(theme))),
            const SizedBox(height: 0),
          ]),
        ),
        if (_dietPlan != null && !_isLoading)
          Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomActionBar(theme)),
      ]),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFF5DB075), Color(0xFF92CDA8)]),
              shape: BoxShape.circle),
          child: const CircularProgressIndicator(color: Color(0xFF4A9D63)),
        ),
        const SizedBox(height: 24),
        const Text('Creating Your AI Diet Plan',
            style: TextStyle(
                color: Color.fromARGB(255, 0, 0, 0),
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('AI is analyzing your profile and preferences...',
            style: TextStyle(
                color: const Color.fromARGB(255, 52, 24, 24).withOpacity(0.75)),
            textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Color(0xFFEF4444), Color(0xFFDC2626)]),
                  shape: BoxShape.circle),
              child: const Icon(Icons.error_outline,
                  size: 56, color: Colors.white)),
          const SizedBox(height: 24),
          const Text('Oops! Something went wrong',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(_errorMessage ?? '',
              style: TextStyle(color: Colors.white.withOpacity(0.75)),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          PrimaryButton(
              text: 'Try Again',
              onPressed: _generateDietPlan,
              type: ButtonType.filled),
        ]),
      ),
    );
  }

  Widget _buildBottomActionBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: const Color(0xFFB5DEC5),
          border:
              Border(top: BorderSide(color: Colors.white.withOpacity(0.08)))),
      child: Row(children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  style: const TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                  decoration: InputDecoration(
                      hintText: 'Ask AI about your plan...',
                      hintStyle: TextStyle(
                          color: const Color.fromARGB(255, 81, 80, 80)
                              .withOpacity(0.5)),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12)),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send, color: Color(0xFF5DB075))),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 120,
          child: _isSaving
              ? Center(
                  child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          color: theme.colorScheme.primary, strokeWidth: 2)))
              : (_savedPlanId != null
                  ? ElevatedButton.icon(
                      onPressed: () =>
                          context.go('/diet-plans/view/$_savedPlanId'),
                      icon: const Icon(Icons.visibility, size: 16),
                      label: const Text('View', style: TextStyle(fontSize: 12)),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7B2CBF)),
                    )
                  : ElevatedButton.icon(
                      onPressed: _saveDietPlan,
                      icon: const Icon(Icons.save, size: 16),
                      label: const Text('Save', style: TextStyle(fontSize: 12)),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5DB075)),
                    )),
        ),
      ]),
    );
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;
    final message = _messageController.text.trim();
    _messageController.clear();
    setState(() => _chatHistory.add({'role': 'user', 'message': message}));
    Future.delayed(
        const Duration(seconds: 1),
        () => setState(() => _chatHistory.add(
            {'role': 'assistant', 'message': _getMockAIResponse(message)})));
  }

  String _getMockAIResponse(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('calorie'))
      return 'Approx ${_extractCaloriesFromPlan(_dietPlan ?? '').toInt()} kcal';
    if (lower.contains('protein') ||
        lower.contains('carb') ||
        lower.contains('fat'))
      return 'Macros: protein/carbs/fat based on plan.';
    return 'Please specify what you want to know about the generated plan.';
  }

  Future<void> _saveDietPlan() async {
    if (_dietPlan == null || _dietPlan!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No diet plan to save'),
          backgroundColor: Colors.orange));
      return;
    }
    setState(() => _isSaving = true);
    try {
      await DataManager.instance.ensureInitialized();
      final userId = await DataManager.instance.userStore.getCurrentUserId() ??
          'current_user';
      final dietPlan = DietPlan(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        name: _generatePlanName(),
        description: _dietPlan!,
        type: _getDietPlanTypeFromGoal(widget.healthGoal),
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 30)),
        isActive: true,
        isAiGenerated: true,
        days: _createDaysFromPlan(_dietPlan!),
        nutritionTargets: _extractNutritionTargets(_dietPlan!),
        allergens: widget.allergies?.split(',') ?? [],
        restrictions: widget.medicalConditions,
        metadata: const DietPlanMetadata(
            createdBy: 'ai',
            source: 'generated',
            tags: ['ai-generated'],
            additionalInfo: {}),
      );
      final result = await DataManager.instance.dietPlanStore.create(dietPlan);
      if (result.success) {
        if (mounted)
          setState(() {
            _savedPlanId = dietPlan.id;
            _isSaving = false;
          });
        await _showSaveSuccessDialog(dietPlan.name, dietPlan.id);
      } else {
        throw Exception(result.error ?? 'Failed to save diet plan');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error saving diet plan: $e'),
          backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _generatePlanName() {
    final goal = widget.healthGoal.toLowerCase();
    final date = DateTime.now();
    final formatted = '${date.month}/${date.day}/${date.year}';
    if (goal.contains('weight loss') || goal.contains('lose'))
      return 'AI Weight Loss Plan - $formatted';
    if (goal.contains('muscle') || goal.contains('gain'))
      return 'AI Muscle Gain Plan - $formatted';
    if (goal.contains('maintain')) return 'AI Maintenance Plan - $formatted';
    return 'AI Personalized Diet Plan - $formatted';
  }

  DietPlanType _getDietPlanTypeFromGoal(String goal) {
    final lower = goal.toLowerCase();
    if (lower.contains('weight loss') || lower.contains('lose weight'))
      return DietPlanType.weightLoss;
    if (lower.contains('muscle') || lower.contains('gain muscle'))
      return DietPlanType.weightGain;
    if (lower.contains('maintain')) return DietPlanType.maintenance;
    if (lower.contains('bulk')) return DietPlanType.bulking;
    if (lower.contains('cut')) return DietPlanType.cutting;
    return DietPlanType.custom;
  }

  List<DietPlanDay> _createDaysFromPlan(String plan) {
    // If we already parsed the plan into sections earlier, prefer building days
    // from those parsed sections. This ensures the UI uses the same AI content
    // that was displayed in the parsed sections area.
    if (_parsedSections.isNotEmpty) {
      final weekdayNames = RegExp(
          r'(Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)',
          caseSensitive: false);
      final dayKeys = _parsedSections.keys.where((k) {
        return RegExp(r'^day\s*\d+', caseSensitive: false).hasMatch(k.trim());
      }).toList();

      if (dayKeys.isNotEmpty) {
        final days = <DietPlanDay>[];
        for (var key in dayKeys) {
          final content = _parsedSections[key] ?? '';
          final dayNumberMatch = RegExp(r'\d+').firstMatch(key);
          final dayNumber = dayNumberMatch != null
              ? int.tryParse(dayNumberMatch.group(0)!) ?? (days.length + 1)
              : (days.length + 1);

          // Parse meals inside the section content
          final meals = <PlannedMeal>[];
          // Capture meal type and optional dish title after a colon or dash, e.g.
          // "Breakfast: Masala Omelette with Paratha"
          final mealHeader = RegExp(
              r'^(Breakfast|Brunch|Lunch|Dinner|Supper|Snack(?:\s*\d+)?|Pre[- ]?workout|Post[- ]?workout)\s*[:\-]\s*(.+)?',
              caseSensitive: false,
              multiLine: true);
          final mealMatches = mealHeader.allMatches(content).toList();

          if (mealMatches.isEmpty) {
            meals.add(PlannedMeal(
              id: 'day_${dayNumber}_meals',
              name: 'Meals',
              mealType: MealType.snack,
              foods: [],
              instructions: content.trim(),
              servings: 1,
              tags: [],
            ));
          } else {
            for (var i = 0; i < mealMatches.length; i++) {
              final m = mealMatches[i];
              final start = m.end;
              final end = (i + 1 < mealMatches.length)
                  ? mealMatches[i + 1].start
                  : content.length;
              final block = content.substring(start, end).trim();
              final mealType = m.group(1) ?? 'Meal';
              final dishTitle = m.groupCount >= 2 ? (m.group(2)?.trim()) : null;
              final mealName = (dishTitle != null && dishTitle.isNotEmpty)
                  ? dishTitle
                  : mealType;

              final ingredientLines = <String>[];
              for (final line in block.split('\n')) {
                final t = line.trim();
                if (t.isEmpty) continue;
                if (t.startsWith('-') ||
                    t.startsWith('*') ||
                    t.startsWith('•') ||
                    RegExp(r'^\d+\.').hasMatch(t)) {
                  ingredientLines
                      .add(t.replaceFirst(RegExp(r'^[-*•\d\.\s]+'), '').trim());
                }
              }

              final foods = <PlannedFood>[];
              for (final ing in ingredientLines) {
                final qMatch = RegExp(
                        r'([0-9]+(?:\.[0-9]+)?)\s*(g|kg|ml|cup|cups|tbsp|tsp|piece|pieces|pcs|serving|servings)?',
                        caseSensitive: false)
                    .firstMatch(ing);
                double qty = 0;
                String unit = '';
                String name = ing;
                if (qMatch != null) {
                  qty = double.tryParse(qMatch.group(1) ?? '0') ?? 0;
                  unit = qMatch.group(2) ?? '';
                  name = ing.replaceFirst(qMatch.group(0)!, '').trim();
                }
                if (name.isEmpty) name = ing;
                foods.add(_createFoodItem(name, qty > 0 ? qty : 100, unit));
              }

              meals.add(PlannedMeal(
                id: 'day_${dayNumber}_${mealName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}',
                name: mealName,
                mealType: _mealTypeFromName(mealType),
                foods: foods,
                instructions: ingredientLines.isEmpty ? block : null,
                servings: 1,
                tags: [],
              ));
            }
          }

          days.add(DietPlanDay(
              id: 'day_$dayNumber',
              dayNumber: dayNumber,
              dayName: key,
              meals: meals));
        }
        return days;
      }
    }

    // Attempt to parse Day sections from the AI plan text. Expected formats include
    // "Day 1", "Day 2:" etc. If parsing fails or no day headers are found,
    // fall back to the original mock generator.
    try {
      // Look for explicit "Day 1" headers first, then fall back to weekday names
      final dayHeader =
          RegExp(r'^\s*Day\s*(\d+)\b.*', caseSensitive: false, multiLine: true);
      var matches = dayHeader.allMatches(plan).toList();
      if (matches.isEmpty) {
        final weekdayNames =
            r'(Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)';
        final weekdayHeader = RegExp('^\\s*' + weekdayNames + r'\b.*',
            caseSensitive: false, multiLine: true);
        matches = weekdayHeader.allMatches(plan).toList();
      }
      if (matches.isEmpty) return _createMockWeekFromPlan(plan);

      final days = <DietPlanDay>[];
      for (var i = 0; i < matches.length; i++) {
        final current = matches[i];
        final start = current.start;
        final end =
            (i + 1 < matches.length) ? matches[i + 1].start : plan.length;
        final block = plan.substring(start, end).trim();

        // Determine day number either from Day N or by sequence
        int dayNumber = i + 1;
        final g1 = current.groupCount >= 1 ? (current.group(1)) : null;
        if (g1 != null) {
          final parsed = int.tryParse(g1);
          if (parsed != null) dayNumber = parsed;
        }

        // Parse meals within the day block
        final meals = <PlannedMeal>[];
        final mealHeader = RegExp(
            r'^(Breakfast|Brunch|Lunch|Dinner|Supper|Snack(?:\s*\d+)?|Pre[- ]?workout|Post[- ]?workout)\s*[:\-]\s*(.+)?',
            caseSensitive: false,
            multiLine: true);
        final mealMatches = mealHeader.allMatches(block).toList();

        if (mealMatches.isEmpty) {
          // No clear meal headers: create a single meal entry with the block as instructions
          meals.add(PlannedMeal(
            id: 'day_${dayNumber}_meals',
            name: 'Meals',
            mealType: MealType.snack,
            foods: [],
            instructions: block,
            servings: 1,
            tags: [],
          ));
        } else {
          for (var j = 0; j < mealMatches.length; j++) {
            final mh = mealMatches[j];
            final mStart = mh.end;
            final mEnd = (j + 1 < mealMatches.length)
                ? mealMatches[j + 1].start
                : block.length;
            final mealTypeStr = mh.group(1)!.trim();
            final dishTitle = mh.groupCount >= 2 ? (mh.group(2)?.trim()) : null;
            final mealName = (dishTitle != null && dishTitle.isNotEmpty)
                ? dishTitle
                : mealTypeStr;
            final mealContent = block.substring(mStart, mEnd).trim();

            // Extract ingredient lines (bulleted or new lines)
            final ingredientLines = <String>[];
            for (final line in mealContent.split('\n')) {
              final t = line.trim();
              if (t.isEmpty) continue;
              if (t.startsWith('-') ||
                  t.startsWith('*') ||
                  t.startsWith('•') ||
                  RegExp(r'^\d+\.').hasMatch(t)) {
                ingredientLines
                    .add(t.replaceFirst(RegExp(r'^[-*•\d\.\s]+'), '').trim());
              }
            }

            final foods = <PlannedFood>[];
            for (final ing in ingredientLines) {
              // Try to parse quantity and unit, e.g. "100 g", "1 cup"
              final qMatch = RegExp(
                      r'([0-9]+(?:\.[0-9]+)?)\s*(g|kg|ml|cup|cups|tbsp|tsp|piece|pieces|pcs|serving|servings)?',
                      caseSensitive: false)
                  .firstMatch(ing);
              double qty = 0;
              String unit = '';
              String name = ing;
              if (qMatch != null) {
                qty = double.tryParse(qMatch.group(1) ?? '0') ?? 0;
                unit = qMatch.group(2) ?? '';
                // remove the matched quantity/unit from the name
                name = ing.replaceFirst(qMatch.group(0)!, '').trim();
              }
              if (name.isEmpty) name = ing;
              final item = _createFoodItem(name, qty > 0 ? qty : 100, unit);
              foods.add(item);
            }

            final mealType = _mealTypeFromName(mealTypeStr);
            meals.add(PlannedMeal(
              id: 'day_${dayNumber}_${mealName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}',
              name: mealName,
              mealType: mealType,
              foods: foods,
              instructions: ingredientLines.isEmpty ? mealContent : null,
              servings: 1,
              tags: [],
            ));
          }
        }

        // Try to capture a day name from the header (e.g., "Day 1 - Monday")
        String? dayName;
        final headerLine = plan.substring(current.start,
            current.end > current.start ? current.end : current.start + 30);
        final dayNameMatch = RegExp(
                r'(Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)',
                caseSensitive: false)
            .firstMatch(headerLine);
        if (dayNameMatch != null) dayName = dayNameMatch.group(0);

        days.add(DietPlanDay(
            id: 'day_$dayNumber',
            dayNumber: dayNumber,
            dayName: dayName,
            meals: meals));
      }
      return days;
    } catch (e) {
      if (kDebugMode)
        print('[AIDietPlanScreen] _createDaysFromPlan parse error: $e');
      return _createMockWeekFromPlan(plan);
    }
  }

  // Fallback: original mock week generator used previously
  List<DietPlanDay> _createMockWeekFromPlan(String plan) {
    final days = <DietPlanDay>[];
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final dayDate = now.add(Duration(days: i));
      final dayName = _getDayName(dayDate.weekday);
      days.add(DietPlanDay(
          id: 'day_${i + 1}',
          dayNumber: i + 1,
          dayName: dayName,
          meals: _createMealsForDay(i + 1)));
    }
    return days;
  }

  MealType _mealTypeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('break')) return MealType.breakfast;
    if (lower.contains('lunch')) return MealType.lunch;
    if (lower.contains('dinner') || lower.contains('supper'))
      return MealType.dinner;
    if (lower.contains('snack')) return MealType.snack;
    return MealType.snack;
  }

  String _mealTypeLabel(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.lunch:
        return 'Lunch';
      case MealType.dinner:
        return 'Dinner';
      case MealType.snack:
        return 'Snack';
      default:
        return 'Meal';
    }
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return '';
    }
  }

  List<PlannedMeal> _createMealsForDay(int dayNumber) {
    return [
      PlannedMeal(
          id: '${dayNumber}_breakfast',
          name: 'Breakfast',
          mealType: MealType.breakfast,
          foods: [
            _createFoodItem('Oatmeal', 100, 'g'),
            _createFoodItem('Greek Yogurt', 150, 'g')
          ],
          instructions: 'Mix ingredients.',
          servings: 1,
          tags: []),
      PlannedMeal(
          id: '${dayNumber}_snack1',
          name: 'Snack 1',
          mealType: MealType.snack,
          foods: [_createFoodItem('Almonds', 30, 'g')],
          instructions: 'Enjoy a small snack.',
          servings: 1,
          tags: []),
      PlannedMeal(
          id: '${dayNumber}_lunch',
          name: 'Lunch',
          mealType: MealType.lunch,
          foods: [
            _createFoodItem('Grilled Chicken Breast', 150, 'g'),
            _createFoodItem('Brown Rice', 200, 'g')
          ],
          instructions: 'Cook and serve.',
          servings: 1,
          tags: []),
      PlannedMeal(
          id: '${dayNumber}_snack2',
          name: 'Snack 2',
          mealType: MealType.snack,
          foods: [_createFoodItem('Banana', 1, 'piece')],
          instructions: 'Quick snack.',
          servings: 1,
          tags: []),
      PlannedMeal(
          id: '${dayNumber}_dinner',
          name: 'Dinner',
          mealType: MealType.dinner,
          foods: [
            _createFoodItem('Salmon Fillet', 180, 'g'),
            _createFoodItem('Quinoa', 150, 'g')
          ],
          instructions: 'Bake and serve.',
          servings: 1,
          tags: []),
    ];
  }

  PlannedFood _createFoodItem(String name, double quantity, String unit) {
    return PlannedFood(
      id: '${name.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}',
      foodId: 'food_${name.toLowerCase().replaceAll(' ', '_')}',
      name: name,
      quantity: quantity,
      unit: unit,
      nutrition: _getNutritionForFood(name, quantity),
    );
  }

  NutritionInfo _getNutritionForFood(String name, double quantity) {
    final base = switch (name.toLowerCase()) {
      'oatmeal' =>
        const NutritionInfo(calories: 389, protein: 13, carbs: 66, fat: 6.9),
      'greek yogurt' =>
        const NutritionInfo(calories: 59, protein: 10, carbs: 3.6, fat: 0.4),
      'grilled chicken breast' =>
        const NutritionInfo(calories: 165, protein: 31, carbs: 0, fat: 3.6),
      'brown rice' =>
        const NutritionInfo(calories: 111, protein: 2.6, carbs: 23, fat: 0.9),
      'salmon fillet' =>
        const NutritionInfo(calories: 208, protein: 20, carbs: 0, fat: 13),
      'quinoa' =>
        const NutritionInfo(calories: 120, protein: 4.4, carbs: 21, fat: 1.9),
      'almonds' =>
        const NutritionInfo(calories: 579, protein: 21, carbs: 22, fat: 50),
      'banana' =>
        const NutritionInfo(calories: 89, protein: 1.1, carbs: 23, fat: 0.3),
      _ => const NutritionInfo(calories: 100, protein: 10, carbs: 15, fat: 3),
    };
    final multiplier = quantity / 100;
    return base.copyWith(
        calories: base.calories * multiplier,
        protein: base.protein * multiplier,
        carbs: base.carbs * multiplier,
        fat: base.fat * multiplier);
  }

  NutritionTargets _extractNutritionTargets(String plan) {
    final calories = _extractCaloriesFromPlan(plan);
    return NutritionTargets(
        dailyCalories: calories,
        dailyProtein: calories * 0.3 / 4,
        dailyCarbs: calories * 0.4 / 4,
        dailyFat: calories * 0.3 / 9,
        dailyWater: 2000.0);
  }

  double _extractCaloriesFromPlan(String plan) {
    final regex = RegExp(r'(\d+)\s*calories?', caseSensitive: false);
    final match = regex.firstMatch(plan);
    if (match != null) {
      final v = double.tryParse(match.group(1)!);
      if (v != null && v > 0) return v;
    }
    return switch (widget.activityLevel.toLowerCase()) {
      'sedentary' => 2000.0,
      'light' => 2200.0,
      'moderate' => 2400.0,
      'intense' => 2800.0,
      'athlete' => 3200.0,
      _ => 2400.0,
    };
  }

  Future<void> _showSaveSuccessDialog(String planName, String planId) async {
    return showDialog(
        context: context,
        builder: (c) => AlertDialog(
              title: const Row(children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 12),
                Text('Plan Saved Successfully!')
              ]),
              content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('"$planName" has been saved to your diet plans.'),
                    const SizedBox(height: 8),
                    Text('You can now view it in your diet plans list.',
                        style: TextStyle(color: Colors.grey[600]))
                  ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Close')),
                ElevatedButton(
                    onPressed: () {
                      Navigator.pop(c);
                      context.go('/diet-plans/view/$planId');
                    },
                    child: const Text('View Plan'))
              ],
            ));
  }
}
