import 'dart:io';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter/foundation.dart';

class CameraService {
  static final CameraService _instance = CameraService._internal();
  factory CameraService() => _instance;
  CameraService._internal();

  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  TextRecognizer? _textRecognizer;
  bool _isInitialized = false;

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  List<CameraDescription> get cameras => _cameras;

  /// Initialize camera service
  Future<bool> initializeCamera() async {
    try {
      // For web platform, camera functionality is limited
      if (kIsWeb) {
        print('Camera service: Web platform detected, camera features limited');
        _isInitialized = true;
        return true;
      }

      // Request camera permission
      bool permissionGranted = await requestCameraPermission();
      if (!permissionGranted) {
        return false;
      }

      // Get available cameras
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        return false;
      }

      // Initialize the back camera (index 0 is usually back camera)
      CameraDescription backCamera = _cameras.first;
      for (var camera in _cameras) {
        if (camera.lensDirection == CameraLensDirection.back) {
          backCamera = camera;
          break;
        }
      }

      _controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();
      
      // Initialize text recognizer for OCR
      _textRecognizer = TextRecognizer();
      
      _isInitialized = true;
      return true;
    } catch (e) {
      print('Error initializing camera: $e');
      return false;
    }
  }

  /// Request camera permission
  Future<bool> requestCameraPermission() async {
    try {
      var status = await Permission.camera.status;
      
      if (status.isDenied) {
        status = await Permission.camera.request();
      }
      
      if (status.isPermanentlyDenied) {
        await openAppSettings();
        return false;
      }
      
      return status.isGranted;
    } catch (e) {
      print('Error requesting camera permission: $e');
      return false;
    }
  }

  /// Capture photo and save to device storage
  Future<CameraResult> capturePhoto(String userId, String siteId) async {
    try {
      if (kIsWeb) {
        // For web platform, return mock success
        String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
        String fileName = '${userId}_${siteId}_$timestamp.jpg';
        return CameraResult(
          success: true,
          filePath: 'web_mock_photo_path',
          fileName: fileName,
        );
      }

      if (!_isInitialized || _controller == null) {
        return CameraResult(
          success: false,
          errorMessage: 'Camera not initialized',
        );
      }

      // Generate unique filename
      String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      String fileName = '${userId}_${siteId}_$timestamp.jpg';

      // Get application documents directory
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String photosDir = join(appDocDir.path, 'photos');
      
      // Create photos directory if it doesn't exist
      Directory photosDirObj = Directory(photosDir);
      if (!await photosDirObj.exists()) {
        await photosDirObj.create(recursive: true);
      }

      String filePath = join(photosDir, fileName);

      // Capture the photo
      XFile photo = await _controller!.takePicture();
      
      // Move the photo to our app directory
      File savedPhoto = await File(photo.path).copy(filePath);
      
      // Delete the temporary file
      await File(photo.path).delete();

      return CameraResult(
        success: true,
        filePath: savedPhoto.path,
        fileName: fileName,
      );
    } catch (e) {
      print('Error capturing photo: $e');
      return CameraResult(
        success: false,
        errorMessage: 'Failed to capture photo: $e',
      );
    }
  }

  /// Extract text from image using OCR
  Future<OcrResult> extractTextFromImage(String imagePath) async {
    try {
      if (kIsWeb) {
        // For web platform, return mock OCR result
        return OcrResult(
          success: true,
          fullText: 'Mock OCR text for web platform',
          extractedNumbers: [1.23, 4.56],
          suggestedReading: 1.23,
        );
      }

      if (_textRecognizer == null) {
        _textRecognizer = TextRecognizer();
      }

      final inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognizedText = await _textRecognizer!.processImage(inputImage);

      // Extract all text
      String fullText = recognizedText.text;
      
      // Try to extract numbers (potential water level readings)
      List<double> extractedNumbers = _extractNumbers(fullText);
      
      return OcrResult(
        success: true,
        fullText: fullText,
        extractedNumbers: extractedNumbers,
        suggestedReading: extractedNumbers.isNotEmpty ? extractedNumbers.first : null,
      );
    } catch (e) {
      print('Error extracting text from image: $e');
      return OcrResult(
        success: false,
        errorMessage: 'OCR failed: $e',
        fullText: '',
        extractedNumbers: [],
      );
    }
  }

  /// Extract numbers from text that could be water level readings
  List<double> _extractNumbers(String text) {
    List<double> numbers = [];
    
    // Regular expression to find decimal numbers
    RegExp numberRegex = RegExp(r'\d+\.?\d*');
    Iterable<RegExpMatch> matches = numberRegex.allMatches(text);
    
    for (RegExpMatch match in matches) {
      String numberStr = match.group(0)!;
      try {
        double number = double.parse(numberStr);
        // Filter reasonable water level readings (0.01m to 50m)
        if (number >= 0.01 && number <= 50.0) {
          numbers.add(number);
        }
      } catch (e) {
        // Skip invalid numbers
      }
    }
    
    // Sort numbers and remove duplicates
    numbers = numbers.toSet().toList();
    numbers.sort();
    
    return numbers;
  }

  /// Get photo file from storage
  Future<File?> getPhotoFile(String fileName) async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String filePath = join(appDocDir.path, 'photos', fileName);
      File file = File(filePath);
      
      if (await file.exists()) {
        return file;
      }
      return null;
    } catch (e) {
      print('Error getting photo file: $e');
      return null;
    }
  }

  /// Delete photo file
  Future<bool> deletePhoto(String fileName) async {
    try {
      File? file = await getPhotoFile(fileName);
      if (file != null && await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      print('Error deleting photo: $e');
      return false;
    }
  }

  /// Get total storage used by photos
  Future<int> getPhotosStorageSize() async {
    try {
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String photosDir = join(appDocDir.path, 'photos');
      Directory photosDirObj = Directory(photosDir);
      
      if (!await photosDirObj.exists()) {
        return 0;
      }

      int totalSize = 0;
      await for (FileSystemEntity entity in photosDirObj.list()) {
        if (entity is File) {
          totalSize += await entity.length();
        }
      }
      
      return totalSize;
    } catch (e) {
      print('Error calculating photos storage size: $e');
      return 0;
    }
  }

  /// Format storage size
  String formatStorageSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  /// Toggle flash if available
  Future<bool> toggleFlash() async {
    try {
      if (_controller == null || !_isInitialized) return false;
      
      FlashMode currentFlashMode = _controller!.value.flashMode;
      FlashMode newFlashMode = currentFlashMode == FlashMode.off 
          ? FlashMode.torch 
          : FlashMode.off;
      
      await _controller!.setFlashMode(newFlashMode);
      return newFlashMode == FlashMode.torch;
    } catch (e) {
      print('Error toggling flash: $e');
      return false;
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _controller?.dispose();
    await _textRecognizer?.close();
    _isInitialized = false;
  }
}

class CameraResult {
  final bool success;
  final String? filePath;
  final String? fileName;
  final String? errorMessage;

  CameraResult({
    required this.success,
    this.filePath,
    this.fileName,
    this.errorMessage,
  });
}

class OcrResult {
  final bool success;
  final String fullText;
  final List<double> extractedNumbers;
  final double? suggestedReading;
  final String? errorMessage;

  OcrResult({
    required this.success,
    required this.fullText,
    required this.extractedNumbers,
    this.suggestedReading,
    this.errorMessage,
  });
}
