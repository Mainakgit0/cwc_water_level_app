import 'dart:convert';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../database/database_helper.dart';
import '../models/monitoring_site.dart';

class QrService {
  static final QrService _instance = QrService._internal();
  factory QrService() => _instance;
  QrService._internal();

  MobileScannerController? _controller;
  bool _isInitialized = false;
  bool _isScanning = false;

  MobileScannerController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  bool get isScanning => _isScanning;

  /// Request camera permission for QR scanning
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
      print('Error requesting camera permission for QR: $e');
      return false;
    }
  }

  /// Initialize QR scanner controller
  void setController(MobileScannerController controller) {
    _controller = controller;
    _isInitialized = true;
  }

  /// Start scanning for QR codes
  Future<void> startScanning() async {
    if (_controller != null && _isInitialized) {
      _isScanning = true;
      await _controller!.start();
    }
  }

  /// Stop scanning for QR codes
  Future<void> stopScanning() async {
    if (_controller != null && _isInitialized) {
      _isScanning = false;
      await _controller!.stop();
    }
  }

  /// Process scanned QR code and validate against monitoring sites
  Future<QrValidationResult> validateQrCode(String qrCode) async {
    try {
      // Stop scanning while processing
      await stopScanning();
      
      // First try to parse as JSON format
      QrValidationResult? jsonResult = await _validateJsonQrCode(qrCode);
      if (jsonResult != null) {
        return jsonResult;
      }
      
      // Fallback to legacy format validation
      QrValidationResult legacyResult = await _validateLegacyQrCode(qrCode);
      return legacyResult;
      
    } catch (e) {
      return QrValidationResult(
        isValid: false,
        qrCode: qrCode,
        errorMessage: 'Error validating QR code: $e',
      );
    }
  }
  
  /// Validate JSON format QR code
  Future<QrValidationResult?> _validateJsonQrCode(String qrCode) async {
    try {
      Map<String, dynamic> qrData = jsonDecode(qrCode);
      
      // Check if it's a CWC monitoring site QR code
      if (qrData['type'] != 'CWC_MONITORING_SITE') {
        return null;
      }
      
      String siteId = qrData['siteId'] ?? '';
      if (siteId.isEmpty) {
        return QrValidationResult(
          isValid: false,
          qrCode: qrCode,
          errorMessage: 'Invalid QR code format: Missing site ID',
        );
      }
      
      DatabaseHelper dbHelper = DatabaseHelper.instance;
      MonitoringSite? site = await dbHelper.getSiteById(siteId);
      
      if (site != null) {
        // Verify coordinates match (within tolerance)
        Map<String, dynamic>? coordinates = qrData['coordinates'];
        if (coordinates != null) {
          double qrLat = coordinates['latitude']?.toDouble() ?? 0.0;
          double qrLon = coordinates['longitude']?.toDouble() ?? 0.0;
          
          double latDiff = (site.latitude - qrLat).abs();
          double lonDiff = (site.longitude - qrLon).abs();
          
          // Allow small tolerance for coordinate differences
          if (latDiff > 0.001 || lonDiff > 0.001) {
            return QrValidationResult(
              isValid: false,
              qrCode: qrCode,
              errorMessage: 'QR code coordinates do not match site location',
            );
          }
        }
        
        return QrValidationResult(
          isValid: true,
          site: site,
          qrCode: qrCode,
          qrFormat: 'JSON',
        );
      } else {
        return QrValidationResult(
          isValid: false,
          qrCode: qrCode,
          errorMessage: 'Site ID "$siteId" not found in your assigned locations',
        );
      }
    } catch (e) {
      // Not a valid JSON, return null to try legacy format
      return null;
    }
  }
  
  /// Validate legacy format QR code
  Future<QrValidationResult> _validateLegacyQrCode(String qrCode) async {
    try {
      DatabaseHelper dbHelper = DatabaseHelper.instance;
      MonitoringSite? site = await dbHelper.getSiteByQrCode(qrCode);
      
      if (site != null) {
        return QrValidationResult(
          isValid: true,
          site: site,
          qrCode: qrCode,
          qrFormat: 'Legacy',
        );
      } else {
        // Check if it matches the expected legacy format
        if (isValidQrCodeFormat(qrCode)) {
          return QrValidationResult(
            isValid: false,
            qrCode: qrCode,
            errorMessage: 'Valid QR format but site not in your assigned locations',
          );
        } else {
          return QrValidationResult(
            isValid: false,
            qrCode: qrCode,
            errorMessage: 'Invalid QR code format',
          );
        }
      }
    } catch (e) {
      return QrValidationResult(
        isValid: false,
        qrCode: qrCode,
        errorMessage: 'Error validating QR code: $e',
      );
    }
  }

  /// Toggle flashlight
  Future<bool> toggleFlash() async {
    try {
      if (_controller != null && _isInitialized) {
        await _controller!.toggleTorch();
        return true;
      }
      return false;
    } catch (e) {
      print('Error toggling flash: $e');
      return false;
    }
  }

  /// Get flash status
  Future<bool?> getFlashStatus() async {
    try {
      if (_controller != null && _isInitialized) {
        return _controller!.torchEnabled;
      }
      return null;
    } catch (e) {
      print('Error getting flash status: $e');
      return null;
    }
  }

  /// Resume scanning after processing
  Future<void> resumeScanning() async {
    if (_controller != null && _isInitialized) {
      _isScanning = true;
      await _controller!.start();
    }
  }

  /// Dispose QR scanner resources
  Future<void> dispose() async {
    if (_controller != null) {
      await _controller!.dispose();
      _controller = null;
    }
    _isInitialized = false;
    _isScanning = false;
  }

  /// Check if QR code format is valid for CWC sites
  bool isValidQrCodeFormat(String qrCode) {
    // CWC QR codes should follow pattern: CWC_SITEID_RIVERNAME
    // Example: CWC_SITE001_YAMUNA
    RegExp qrRegex = RegExp(r'^CWC_[A-Z0-9]+_[A-Z]+$');
    return qrRegex.hasMatch(qrCode.toUpperCase());
  }

  /// Extract site ID from QR code
  String? extractSiteIdFromQrCode(String qrCode) {
    try {
      if (isValidQrCodeFormat(qrCode)) {
        List<String> parts = qrCode.toUpperCase().split('_');
        if (parts.length >= 2) {
          return parts[1]; // Return the site ID part
        }
      }
      return null;
    } catch (e) {
      print('Error extracting site ID from QR code: $e');
      return null;
    }
  }

  /// Generate QR code for a site (for testing purposes)
  String generateQrCodeForSite(MonitoringSite site) {
    String riverNameClean = site.riverName.toUpperCase().replaceAll(' ', '');
    return 'CWC_${site.siteId}_$riverNameClean';
  }
  
  /// Generate JSON format QR code for a site
  String generateJsonQrCodeForSite(MonitoringSite site) {
    Map<String, dynamic> qrData = {
      'type': 'CWC_MONITORING_SITE',
      'siteId': site.siteId,
      'siteName': site.siteName,
      'coordinates': {
        'latitude': site.latitude,
        'longitude': site.longitude,
      },
      'version': '1.0',
    };
    
    return jsonEncode(qrData);
  }
  
  /// Generate QR codes for all sites
  Future<Map<String, String>> generateQrCodesForAllSites({bool useJsonFormat = true}) async {
    try {
      DatabaseHelper dbHelper = DatabaseHelper.instance;
      List<MonitoringSite> sites = await dbHelper.getAllSites();
      
      Map<String, String> qrCodes = {};
      
      for (MonitoringSite site in sites) {
        String qrCode = useJsonFormat 
            ? generateJsonQrCodeForSite(site)
            : generateQrCodeForSite(site);
        qrCodes[site.siteId] = qrCode;
      }
      
      return qrCodes;
    } catch (e) {
      print('Error generating QR codes: $e');
      return {};
    }
  }
}

class QrValidationResult {
  final bool isValid;
  final String qrCode;
  final MonitoringSite? site;
  final String? errorMessage;
  final String? qrFormat;

  QrValidationResult({
    required this.isValid,
    required this.qrCode,
    this.site,
    this.errorMessage,
    this.qrFormat,
  });

  Map<String, dynamic> toMap() {
    return {
      'isValid': isValid,
      'qrCode': qrCode,
      'siteId': site?.siteId,
      'siteName': site?.siteName,
      'errorMessage': errorMessage,
      'qrFormat': qrFormat,
    };
  }
}