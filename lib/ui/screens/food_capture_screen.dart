import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import '../../models/food_models.dart';
import '../../providers/food_capture_provider.dart';
import '../widgets/primary_button.dart';

class FoodCaptureScreen extends StatefulWidget {
  const FoodCaptureScreen({super.key});

  @override
  State<FoodCaptureScreen> createState() => _FoodCaptureScreenState();
}

class _FoodCaptureScreenState extends State<FoodCaptureScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FoodCaptureProvider>().initializeCamera();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FoodCaptureProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: _buildAppBar(context, provider),
          body: _buildBody(context, provider),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, FoodCaptureProvider provider) {
    final theme = Theme.of(context);
    
    String title = 'Capture Food';
    switch (provider.state) {
      case FoodCaptureState.previewing:
        title = 'Preview Image';
        break;
      case FoodCaptureState.uploading:
        title = 'Uploading...';
        break;
      case FoodCaptureState.analyzing:
        title = 'Analyzing Food...';
        break;
      case FoodCaptureState.results:
        title = 'Food Recognized';
        break;
      default:
        break;
    }

    return AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text(title),
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () {
          provider.cancel();
          context.pop();
        },
      ),
      actions: provider.state == FoodCaptureState.results
          ? [
              TextButton(
                onPressed: () => _saveToLog(context, provider),
                child: Text(
                  'Save',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ]
          : null,
    );
  }

  Widget _buildBody(BuildContext context, FoodCaptureProvider provider) {
    switch (provider.state) {
      case FoodCaptureState.initial:
      case FoodCaptureState.capturing:
        return _buildCameraView(context, provider);
      case FoodCaptureState.previewing:
        return _buildPreviewView(context, provider);
      case FoodCaptureState.uploading:
        return _buildUploadingView(context, provider);
      case FoodCaptureState.analyzing:
        return _buildAnalyzingView(context, provider);
      case FoodCaptureState.results:
        return _buildResultsView(context, provider);
      case FoodCaptureState.error:
        return _buildErrorView(context, provider);
    }
  }

  Widget _buildCameraView(BuildContext context, FoodCaptureProvider provider) {
    if (!provider.isCameraInitialized || provider.cameraController == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return Stack(
      children: [
        // Camera preview
        Positioned.fill(
          child: CameraPreview(provider.cameraController!),
        ),
        
        // Camera overlay
        _buildCameraOverlay(context, provider),
        
        // Bottom controls
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildCameraControls(context, provider),
        ),
      ],
    );
  }

  Widget _buildCameraOverlay(BuildContext context, FoodCaptureProvider provider) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.white.withOpacity(0.5),
          width: 2,
        ),
      ),
      child: CustomPaint(
        painter: CameraOverlayPainter(),
        child: Container(),
      ),
    );
  }

  Widget _buildCameraControls(BuildContext context, FoodCaptureProvider provider) {
    return Container(
      padding: const EdgeInsets.all(24),
      color: Colors.black87,
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Gallery button
            _buildControlButton(
              Icons.photo_library,
              'Gallery',
              () => provider.pickFromGallery(),
            ),
            
            // Capture button
            GestureDetector(
              onTap: () => provider.capturePhoto(),
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                ),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            
            // Flash toggle (placeholder)
            _buildControlButton(
              Icons.flash_off,
              'Flash',
              () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton(IconData icon, String label, VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: Colors.white, size: 28),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewView(BuildContext context, FoodCaptureProvider provider) {
    return Stack(
      children: [
        // Image preview
        Positioned.fill(
          child: provider.capturedImage != null
              ? Image.file(
                  provider.capturedImage!,
                  fit: BoxFit.cover,
                )
              : const SizedBox(),
        ),
        
        // Bottom controls
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            color: Colors.black87,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Is this a good photo of your food?',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          text: 'Retake',
                          onPressed: provider.retakePhoto,
                          type: ButtonType.outlined,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: PrimaryButton(
                          text: 'Analyze',
                          onPressed: provider.analyzeImage,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadingView(BuildContext context, FoodCaptureProvider provider) {
    return Container(
      color: Colors.black,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 3,
          ),
          const SizedBox(height: 24),
          const Text(
            'Uploading image...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 48),
            child: LinearProgressIndicator(
              value: provider.uploadProgress,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(provider.uploadProgress * 100).toInt()}%',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzingView(BuildContext context, FoodCaptureProvider provider) {
    return Container(
      color: Colors.black,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated food analysis icon
          TweenAnimationBuilder<double>(
            duration: const Duration(seconds: 2),
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.8 + (0.2 * value),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(value),
                      width: 3,
                    ),
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: Colors.white,
                    size: 60,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'Analyzing your food...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Our AI is identifying the food and calculating nutrition',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 48),
            child: LinearProgressIndicator(
              value: provider.analysisProgress,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsView(BuildContext context, FoodCaptureProvider provider) {
    final theme = Theme.of(context);
    final result = provider.recognitionResult;
    final foodItem = provider.currentFoodItem;
    
    if (result == null || foodItem == null) {
      return _buildErrorView(context, provider);
    }

    return Container(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Food image
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  image: provider.capturedImage != null
                      ? DecorationImage(
                          image: FileImage(provider.capturedImage!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Food name and confidence
              Row(
                children: [
                  Expanded(
                    child: Text(
                      result.foodName,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${(result.confidence * 100).toInt()}% match',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              
              if (result.description != null) ...[
                const SizedBox(height: 8),
                Text(
                  result.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              
              const SizedBox(height: 24),
              
              // Portion size editor
              _buildPortionEditor(context, provider, theme),
              
              const SizedBox(height: 24),
              
              // Nutrition facts
              _buildNutritionFacts(context, foodItem, theme),
              
              const SizedBox(height: 32),
              
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      text: 'Retake Photo',
                      onPressed: provider.retakePhoto,
                      type: ButtonType.outlined,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: PrimaryButton(
                      text: 'Add to Log',
                      onPressed: () => _saveToLog(context, provider),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPortionEditor(BuildContext context, FoodCaptureProvider provider, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Portion Size',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              IconButton(
                onPressed: provider.currentFoodItem!.quantity > 0.25
                    ? () => provider.updatePortionSize(provider.currentFoodItem!.quantity - 0.25)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${provider.currentFoodItem!.quantity.toStringAsFixed(1)}x',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      provider.currentFoodItem!.portionSize,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: provider.currentFoodItem!.quantity < 10.0
                    ? () => provider.updatePortionSize(provider.currentFoodItem!.quantity + 0.25)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionFacts(BuildContext context, FoodItem foodItem, ThemeData theme) {
    final adjustedMacros = foodItem.adjustedMacros;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Nutrition Facts',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (foodItem.isEdited) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Edited',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          
          // Calories
          _buildNutritionRow(
            'Calories',
            '${foodItem.adjustedCalories.toInt()}',
            'cal',
            Icons.local_fire_department,
            theme.colorScheme.primary,
            theme,
          ),
          
          const Divider(height: 24),
          
          // Macros
          _buildNutritionRow(
            'Protein',
            adjustedMacros.protein.toStringAsFixed(1),
            'g',
            Icons.fitness_center,
            Colors.red,
            theme,
          ),
          const SizedBox(height: 12),
          _buildNutritionRow(
            'Carbs',
            adjustedMacros.carbs.toStringAsFixed(1),
            'g',
            Icons.grain,
            Colors.orange,
            theme,
          ),
          const SizedBox(height: 12),
          _buildNutritionRow(
            'Fat',
            adjustedMacros.fats.toStringAsFixed(1),
            'g',
            Icons.water_drop,
            Colors.blue,
            theme,
          ),
          const SizedBox(height: 12),
          _buildNutritionRow(
            'Fiber',
            adjustedMacros.fiber.toStringAsFixed(1),
            'g',
            Icons.spa,
            Colors.green,
            theme,
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionRow(String label, String value, String unit, IconData icon, Color color, ThemeData theme) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        Text(
          '$value$unit',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorView(BuildContext context, FoodCaptureProvider provider) {
    final theme = Theme.of(context);
    
    return Container(
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Oops! Something went wrong',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              provider.errorMessage ?? 'Unknown error occurred',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              text: 'Try Again',
              onPressed: () {
                provider.cancel();
                provider.initializeCamera();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _saveToLog(BuildContext context, FoodCaptureProvider provider) async {
    try {
      await provider.addToLog();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Food added to your daily log!'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add food: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

class CameraOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.3;

    // Draw center circle for food positioning guide
    canvas.drawCircle(center, radius, paint);

    // Draw corner guides
    const cornerLength = 30.0;
    final cornerOffset = radius + 20;

    // Top-left corner
    canvas.drawLine(
      Offset(center.dx - cornerOffset, center.dy - cornerOffset),
      Offset(center.dx - cornerOffset + cornerLength, center.dy - cornerOffset),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx - cornerOffset, center.dy - cornerOffset),
      Offset(center.dx - cornerOffset, center.dy - cornerOffset + cornerLength),
      paint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(center.dx + cornerOffset, center.dy - cornerOffset),
      Offset(center.dx + cornerOffset - cornerLength, center.dy - cornerOffset),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx + cornerOffset, center.dy - cornerOffset),
      Offset(center.dx + cornerOffset, center.dy - cornerOffset + cornerLength),
      paint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(center.dx - cornerOffset, center.dy + cornerOffset),
      Offset(center.dx - cornerOffset + cornerLength, center.dy + cornerOffset),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx - cornerOffset, center.dy + cornerOffset),
      Offset(center.dx - cornerOffset, center.dy + cornerOffset - cornerLength),
      paint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(center.dx + cornerOffset, center.dy + cornerOffset),
      Offset(center.dx + cornerOffset - cornerLength, center.dy + cornerOffset),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx + cornerOffset, center.dy + cornerOffset),
      Offset(center.dx + cornerOffset, center.dy + cornerOffset - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}