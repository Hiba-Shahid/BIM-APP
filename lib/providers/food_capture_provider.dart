import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/food_models.dart';
import '../services/calorie_log_service.dart';
import '../services/food_recognition_service.dart';

class FoodCaptureProvider extends ChangeNotifier {
  final CalorieLogService _logService = CalorieLogService();
  final ImagePicker _imagePicker = ImagePicker();
  final FoodRecognitionService _recognitionService =
      const FoodRecognitionService();

  // State
  FoodCaptureState _state = FoodCaptureState.initial;
  File? _capturedImage;
  FoodRecognitionResult? _recognitionResult;
  FoodItem? _currentFoodItem;
  String? _errorMessage;
  double _uploadProgress = 0.0;
  double _analysisProgress = 0.0;

  // Camera
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;

  // Getters
  FoodCaptureState get state => _state;
  File? get capturedImage => _capturedImage;
  FoodRecognitionResult? get recognitionResult => _recognitionResult;
  FoodItem? get currentFoodItem => _currentFoodItem;
  String? get errorMessage => _errorMessage;
  double get uploadProgress => _uploadProgress;
  double get analysisProgress => _analysisProgress;
  CameraController? get cameraController => _cameraController;
  bool get isCameraInitialized => _isCameraInitialized;

  // ------------------------ CAMERA ------------------------
  Future<void> initializeCamera() async {
    try {
      _setState(FoodCaptureState.capturing);
      final cameraPermission = await Permission.camera.request();
      if (!cameraPermission.isGranted) {
        throw Exception('Camera permission denied');
      }
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw Exception('No cameras found');

      _cameraController = CameraController(
        _cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _cameraController!.initialize();
      _isCameraInitialized = true;
      notifyListeners();
    } catch (e) {
      _setError('Failed to initialize camera: $e');
    }
  }

  Future<void> capturePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      _setError('Camera not initialized');
      return;
    }
    try {
      _setState(FoodCaptureState.capturing);
      final XFile photo = await _cameraController!.takePicture();
      _capturedImage = File(photo.path);
      _setState(FoodCaptureState.previewing);
    } catch (e) {
      _setError('Failed to capture photo: $e');
    }
  }

  Future<void> pickFromGallery() async {
    try {
      _setState(FoodCaptureState.capturing);
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (photo != null) {
        _capturedImage = File(photo.path);
        _setState(FoodCaptureState.previewing);
      } else {
        _setState(FoodCaptureState.initial);
      }
    } catch (e) {
      _setError('Failed to pick image: $e');
    }
  }

  // ------------------------ IMAGE ANALYSIS ------------------------
  Future<void> analyzeImage() async {
    if (_capturedImage == null) {
      _setError('No image to analyze');
      return;
    }

    try {
      _setState(FoodCaptureState.uploading);

      // Simulate upload progress
      await _simulateProgress((progress) {
        _uploadProgress = progress;
        notifyListeners();
      }, duration: 1000);

      _setState(FoodCaptureState.analyzing);

      // Simulate analysis progress
      await _simulateProgress((progress) {
        _analysisProgress = progress;
        notifyListeners();
      }, duration: 2000);

      // Call Edamam Vision API via shared service
      _recognitionResult =
          await _recognitionService.recognizeFoodEdamam(_capturedImage!);

      // Convert to FoodItem
      _currentFoodItem = _recognitionResult!.toFoodItem(
          imageUrl:
              'https://example.com/images/${DateTime.now().millisecondsSinceEpoch}.jpg');

      _setState(FoodCaptureState.results);
    } catch (e) {
      _setError('Failed to analyze image: $e');
    }
  }

  // ------------------------ PORTION & LOG ------------------------
  void updatePortionSize(double quantity) {
    if (_currentFoodItem == null) return;
    _currentFoodItem = _currentFoodItem!.copyWith(
      quantity: quantity,
      isEdited: quantity != 1.0,
    );
    notifyListeners();
  }

  Future<void> addToLog() async {
    if (_currentFoodItem == null) {
      _setError('No food item to add');
      return;
    }
    try {
      await _logService.addFoodToLog(_currentFoodItem!);
      _resetState();
      notifyListeners();
    } catch (e) {
      _setError('Failed to add to log: $e');
    }
  }

  void retakePhoto() {
    _capturedImage = null;
    _setState(FoodCaptureState.initial);
  }

  void cancel() => _resetState();

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  // ------------------------ PRIVATE METHODS ------------------------
  void _setState(FoodCaptureState newState) {
    _state = newState;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String error) {
    _state = FoodCaptureState.error;
    _errorMessage = error;
    notifyListeners();
  }

  void _resetState() {
    _state = FoodCaptureState.initial;
    _capturedImage = null;
    _recognitionResult = null;
    _currentFoodItem = null;
    _errorMessage = null;
    _uploadProgress = 0.0;
    _analysisProgress = 0.0;
    notifyListeners();
  }

  Future<void> _simulateProgress(
    void Function(double) onProgress, {
    int duration = 2000,
  }) async {
    const int steps = 20;
    final stepDuration = duration ~/ steps;

    for (int i = 0; i <= steps; i++) {
      await Future.delayed(Duration(milliseconds: stepDuration));
      onProgress(i / steps);
    }
  }
}