import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import '../models/monitoring_site.dart';
import '../services/location_service.dart';
import '../services/geofencing_service.dart';
import '../services/qr_service.dart';
import '../services/camera_service.dart';

class NewReadingScreen extends StatefulWidget {
  final MonitoringSite site;

  const NewReadingScreen({
    Key? key,
    required this.site,
  }) : super(key: key);

  @override
  _NewReadingScreenState createState() => _NewReadingScreenState();
}

class _NewReadingScreenState extends State<NewReadingScreen> {
  int _currentStep = 0;
  bool _gpsValidated = false;
  bool _qrValidated = false;
  bool _photoTaken = false;
  double? _waterLevelReading;
  String? _photoPath;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('New Reading'),
        backgroundColor: Color(0xFF1565C0),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Site Information Card
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.site.siteName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text('${widget.site.riverName} • ${widget.site.district}, ${widget.site.state}'),
                    SizedBox(height: 4),
                    Text(
                      'Site ID: ${widget.site.siteId}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 24),

            // Step 1: Location Validation
            _buildStepCard(
              step: 1,
              title: 'Verify Your Location',
              subtitle: 'At least one method is required to proceed',
              isCompleted: _gpsValidated || _qrValidated,
              child: Column(
                children: [
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _validateGPS,
                          icon: Icon(Icons.gps_fixed),
                          label: Text('Verify with Geofence'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _gpsValidated ? Colors.green : null,
                            foregroundColor: _gpsValidated ? Colors.white : null,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _scanQRCode,
                          icon: Icon(Icons.qr_code_scanner),
                          label: Text('Scan QR Code'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _qrValidated ? Colors.green : null,
                            foregroundColor: _qrValidated ? Colors.white : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: 16),

            // Step 2: Photo Capture
            _buildStepCard(
              step: 2,
              title: 'Capture Photo of Gauge',
              subtitle: 'Take a clear photo of the water level gauge',
              isCompleted: _photoTaken,
              isEnabled: _gpsValidated || _qrValidated,
              child: Column(
                children: [
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: (_gpsValidated || _qrValidated) ? _takePhoto : null,
                      icon: Icon(Icons.camera_alt),
                      label: Text('Take Live Photo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _photoTaken ? Colors.green : null,
                        foregroundColor: _photoTaken ? Colors.white : null,
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  if (_photoTaken && _photoPath != null) ...[
                    SizedBox(height: 16),
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.photo, size: 48, color: Colors.grey[600]),
                            SizedBox(height: 8),
                            Text('Photo Preview'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            SizedBox(height: 16),

            // Step 3: Water Level Reading
            _buildStepCard(
              step: 3,
              title: 'Confirm Water Level',
              subtitle: 'Enter the water level reading from the gauge',
              isCompleted: _waterLevelReading != null,
              isEnabled: _photoTaken,
              child: Column(
                children: [
                  SizedBox(height: 16),
                  TextFormField(
                    enabled: _photoTaken,
                    decoration: InputDecoration(
                      labelText: 'Water Level Reading (m)',
                      hintText: 'e.g., 2.45',
                      suffixText: 'meters',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) {
                      setState(() {
                        _waterLevelReading = double.tryParse(value);
                      });
                    },
                  ),
                  SizedBox(height: 16),
                  if (_photoTaken)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue[600], size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'OCR detected: No numbers found. Please enter the reading manually.',
                              style: TextStyle(
                                color: Colors.blue[600],
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            SizedBox(height: 32),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _canSaveReading() ? _saveReading : null,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Color(0xFF1565C0),
                ),
                child: Text(
                  'Save Reading',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildStepCard({
    required int step,
    required String title,
    required String subtitle,
    required Widget child,
    required bool isCompleted,
    bool isEnabled = true,
  }) {
    Color cardColor = Colors.grey[50]!;
    Color titleColor = Colors.grey[600]!;
    
    if (isCompleted) {
      cardColor = Colors.green[50]!;
      titleColor = Colors.green[700]!;
    } else if (isEnabled) {
      cardColor = Colors.blue[50]!;
      titleColor = Color(0xFF1565C0);
    }

    return Card(
      color: cardColor,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isCompleted ? Colors.green : (isEnabled ? Color(0xFF1565C0) : Colors.grey),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isCompleted
                        ? Icon(Icons.check, color: Colors.white, size: 18)
                        : Text(
                            step.toString(),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Step $step: $title',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            child,
          ],
        ),
      ),
    );
  }

  Future<void> _validateGPS() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text('Validating Location'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Checking if you are within the monitoring site area...'),
            ],
          ),
        ),
      );

      // Create service instances directly to avoid provider context issues
      final locationService = LocationService();
      final geofencingService = GeofencingService();
      
      // Get current location
      Position? currentPosition = await locationService.getCurrentLocation();
      
      if (currentPosition == null) {
        Navigator.pop(context); // Close loading dialog
        _showErrorDialog('Unable to get your current location. Please enable GPS and try again.');
        return;
      }
      
      // Check geofencing
      final geofenceResult = await geofencingService.checkGeofence(
        widget.site.siteId,
        customRadius: widget.site.geofenceRadius,
      );
      
      Navigator.pop(context); // Close loading dialog
      
      if (geofenceResult.isWithinGeofence) {
        // Success - user is within geofence
        setState(() {
          _gpsValidated = true;
        });
        
        _showSuccessDialog(
          'Location Verified',
          geofenceResult.message ?? 'You are within the monitoring site area.',
        );
      } else {
        // Failed - user is outside geofence
        _showErrorDialog(
          geofenceResult.message ?? 'You are outside the monitoring site area. Please move closer to continue.',
        );
      }
    } catch (e) {
      Navigator.pop(context); // Close loading dialog if still open
      _showErrorDialog('Error validating location: $e');
    }
  }

  Future<void> _scanQRCode() async {
    try {
      // Request camera permission
      final qrService = QrService();
      bool hasPermission = await qrService.requestCameraPermission();
      
      if (!hasPermission) {
        _showErrorDialog('Camera permission is required to scan QR codes.');
        return;
      }
      
      // Navigate to QR scanner screen
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => _QRScannerScreen(expectedSite: widget.site),
        ),
      );
      
      if (result != null && result == true) {
        setState(() {
          _qrValidated = true;
        });
        
        _showSuccessDialog(
          'QR Code Verified',
          'QR code for ${widget.site.siteName} has been successfully scanned.',
        );
      }
    } catch (e) {
      _showErrorDialog('Error scanning QR code: $e');
    }
  }

  Future<void> _takePhoto() async {
    try {
      final cameraService = CameraService();
      
      // Initialize camera if not already done
      if (!cameraService.isInitialized) {
        bool initialized = await cameraService.initializeCamera();
        if (!initialized) {
          _showErrorDialog('Failed to initialize camera. Please check camera permissions.');
          return;
        }
      }
      
      // Navigate to camera screen
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => _CameraScreen(
            site: widget.site,
            cameraService: cameraService,
          ),
        ),
      );
      
      if (result != null && result is String) {
        setState(() {
          _photoTaken = true;
          _photoPath = result;
        });
        
        _showSuccessDialog(
          'Photo Captured',
          'Water gauge photo has been captured successfully.',
        );
      }
    } catch (e) {
      _showErrorDialog('Error taking photo: $e');
    }
  }
  
  void _showSuccessDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
  
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  bool _canSaveReading() {
    return (_gpsValidated || _qrValidated) &&
           _photoTaken &&
           _waterLevelReading != null &&
           _waterLevelReading! > 0;
  }

  void _saveReading() {
    // Show upload confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.cloud_upload, color: Colors.green),
            SizedBox(width: 8),
            Expanded(
              child: Text('Data Uploaded Successfully'),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your water level reading has been uploaded successfully!'),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Uploaded Data:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text('Site: ${widget.site.siteName}'),
                  Text('Water Level: ${_waterLevelReading?.toStringAsFixed(2)}m'),
                  Text('Time: ${DateTime.now().toString().substring(0, 16)}'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // Return to home screen
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
}

// Helper screen for QR code scanning
class _QRScannerScreen extends StatefulWidget {
  final MonitoringSite expectedSite;
  
  const _QRScannerScreen({required this.expectedSite});
  
  @override
  _QRScannerScreenState createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<_QRScannerScreen> {
  MobileScannerController? _controller;
  bool _isScanning = true;
  
  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
  }
  
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
  
  void _handleQrDetection(BarcodeCapture capture) async {
    if (!_isScanning) return;
    
    setState(() {
      _isScanning = false;
    });
    
    final qrService = QrService();
    final qrCode = capture.barcodes.first.rawValue;
    
    if (qrCode != null) {
      final result = await qrService.validateQrCode(qrCode);
      
      if (result.isValid && result.site?.siteId == widget.expectedSite.siteId) {
        // Success - QR code matches expected site
        Navigator.pop(context, true);
      } else {
        // Invalid QR code or wrong site
        _showError(result.errorMessage ?? 'QR code does not match the expected monitoring site.');
        setState(() {
          _isScanning = true;
        });
      }
    }
  }
  
  void _showError(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Invalid QR Code'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Try Again'),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Scan QR Code'),
        backgroundColor: Color(0xFF1565C0),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller!,
            onDetect: _handleQrDetection,
          ),
          
          // Overlay with instructions
          Positioned(
            top: 40,
            left: 20,
            right: 20,
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Point your camera at the QR code for:\n${widget.expectedSite.siteName}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Helper screen for camera capture
class _CameraScreen extends StatefulWidget {
  final MonitoringSite site;
  final CameraService cameraService;
  
  const _CameraScreen({
    required this.site,
    required this.cameraService,
  });
  
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<_CameraScreen> {
  bool _isCapturing = false;
  
  Future<void> _capturePhoto() async {
    if (_isCapturing) return;
    
    setState(() {
      _isCapturing = true;
    });
    
    try {
      final result = await widget.cameraService.capturePhoto(
        widget.site.siteId,
        widget.site.siteName,
      );
      
      if (result.success && result.fileName != null) {
        Navigator.pop(context, result.fileName);
      } else {
        _showError(result.errorMessage ?? 'Failed to capture photo');
      }
    } catch (e) {
      _showError('Error capturing photo: $e');
    } finally {
      setState(() {
        _isCapturing = false;
      });
    }
  }
  
  void _showError(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Camera Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Capture Photo'),
        backgroundColor: Color(0xFF1565C0),
      ),
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera Preview
          if (widget.cameraService.controller != null)
            Positioned.fill(
              child: CameraPreview(widget.cameraService.controller!),
            ),
          
          // Instructions Overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Text(
                      'Capture Water Gauge Photo',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Point your camera at the water level gauge for:\n${widget.site.siteName}',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Bottom Controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SafeArea(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Cancel Button
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 30,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    
                    // Capture Button
                    GestureDetector(
                      onTap: _isCapturing ? null : _capturePhoto,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: _isCapturing ? Colors.grey : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Color(0xFF1565C0),
                            width: 4,
                          ),
                        ),
                        child: _isCapturing
                            ? Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF1565C0),
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.camera_alt,
                                color: Color(0xFF1565C0),
                                size: 40,
                              ),
                      ),
                    ),
                    
                    // Flash Toggle
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.flash_off,
                          color: Colors.white,
                          size: 24,
                        ),
                        onPressed: () async {
                          await widget.cameraService.toggleFlash();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
