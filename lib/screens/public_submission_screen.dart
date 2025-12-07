import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../services/camera_service.dart';
import '../services/location_service.dart';
import '../services/qr_service.dart';
import '../services/geofencing_service.dart';
import '../database/database_helper.dart';
import '../models/water_reading.dart';
import '../models/monitoring_site.dart';
import 'package:uuid/uuid.dart';
import 'package:geolocator/geolocator.dart';

enum SubmissionStep {
  selectMethod,
  scanQr,
  enterWaterLevel,
  capturePhoto,
  complete
}

class PublicSubmissionScreen extends StatefulWidget {
  @override
  _PublicSubmissionScreenState createState() => _PublicSubmissionScreenState();
}

class _PublicSubmissionScreenState extends State<PublicSubmissionScreen> {
  SubmissionStep _currentStep = SubmissionStep.selectMethod;
  bool _isLoading = false;
  String? _errorMessage;
  
  // QR Scanner related
  MobileScannerController? _qrController;
  bool _qrScanning = false;
  MonitoringSite? _scannedSite;
  
  // Water level input
  TextEditingController _waterLevelController = TextEditingController();
  double? _waterLevelValue;
  
  // Camera related
  CameraService? _cameraService;
  bool _cameraInitialized = false;
  String? _capturedPhotoPath;
  
  // Submission data
  Position? _currentPosition;
  bool _useQrMethod = true;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cameraService = Provider.of<CameraService>(context, listen: false);
  }

  @override
  void dispose() {
    _qrController?.dispose();
    _waterLevelController.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Get current location
      final locationService = Provider.of<LocationService>(context, listen: false);
      _currentPosition = await locationService.getCurrentLocation();
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Initialization error: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeQrScanner() async {
    try {
      _qrController = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        returnImage: false,
      );
      setState(() {
        _qrScanning = true;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'QR scanner initialization failed: $e';
      });
    }
  }

  Future<void> _initializeCamera() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      bool initialized = await _cameraService!.initializeCamera();

      if (!initialized) {
        setState(() {
          _errorMessage = 'Failed to initialize camera. Please check camera permissions.';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _cameraInitialized = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Camera initialization error: $e';
        _isLoading = false;
      });
    }
  }

  void _handleQrDetection(BarcodeCapture capture) async {
    if (!_qrScanning) return;
    
    setState(() {
      _qrScanning = false;
    });

    final qrService = QrService();
    final qrCode = capture.barcodes.first.rawValue;
    
    if (qrCode != null) {
      setState(() {
        _isLoading = true;
      });
      
      final result = await qrService.validateQrCode(qrCode);
      
      setState(() {
        _isLoading = false;
      });
      
      if (result.isValid && result.site != null) {
        setState(() {
          _scannedSite = result.site!;
          _currentStep = SubmissionStep.enterWaterLevel;
        });
      } else {
        _showErrorDialog(result.errorMessage ?? 'Invalid QR code');
        _resetQrScan();
      }
    }
  }

  void _resetQrScan() {
    setState(() {
      _qrScanning = true;
      _scannedSite = null;
    });
  }

  void _nextStep() {
    if (_currentStep == SubmissionStep.selectMethod) {
      if (_useQrMethod) {
        setState(() {
          _currentStep = SubmissionStep.scanQr;
        });
        _initializeQrScanner();
      } else {
        setState(() {
          _currentStep = SubmissionStep.enterWaterLevel;
        });
      }
    } else if (_currentStep == SubmissionStep.enterWaterLevel) {
      if (_validateWaterLevel()) {
        setState(() {
          _currentStep = SubmissionStep.capturePhoto;
        });
        _initializeCamera();
      }
    } else if (_currentStep == SubmissionStep.capturePhoto) {
      _captureAndSubmit();
    }
  }

  void _previousStep() {
    if (_currentStep == SubmissionStep.scanQr) {
      setState(() {
        _currentStep = SubmissionStep.selectMethod;
        _qrScanning = false;
      });
      _qrController?.dispose();
    } else if (_currentStep == SubmissionStep.enterWaterLevel) {
      setState(() {
        _currentStep = _useQrMethod ? SubmissionStep.scanQr : SubmissionStep.selectMethod;
      });
      if (_useQrMethod) {
        _resetQrScan();
      }
    } else if (_currentStep == SubmissionStep.capturePhoto) {
      setState(() {
        _currentStep = SubmissionStep.enterWaterLevel;
        _cameraInitialized = false;
      });
    }
  }

  bool _validateWaterLevel() {
    final text = _waterLevelController.text.trim();
    if (text.isEmpty) {
      _showErrorDialog('Please enter a water level value');
      return false;
    }
    
    final value = double.tryParse(text);
    if (value == null) {
      _showErrorDialog('Please enter a valid number');
      return false;
    }
    
    if (value < 0 || value > 50) {
      _showErrorDialog('Water level must be between 0 and 50 meters');
      return false;
    }
    
    setState(() {
      _waterLevelValue = value;
    });
    return true;
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Error'),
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

  Future<void> _captureAndSubmit() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Capture photo
      var cameraResult = await _cameraService!.capturePhoto(
        _scannedSite?.siteId ?? 'PUBLIC', 
        _scannedSite?.siteName ?? 'PUBLIC_SUBMISSION'
      );
      
      if (!cameraResult.success) {
        setState(() {
          _errorMessage = cameraResult.errorMessage ?? 'Failed to capture photo';
          _isLoading = false;
        });
        return;
      }

      // Use current position (already fetched)
      if (_currentPosition == null) {
        final locationService = Provider.of<LocationService>(context, listen: false);
        _currentPosition = await locationService.getCurrentLocation();
        
        if (_currentPosition == null) {
          setState(() {
            _errorMessage = 'Unable to get location. Please enable location services.';
            _isLoading = false;
          });
          return;
        }
      }

      // Create submission record
      final uuid = Uuid();
      final reading = WaterReading(
        readingId: uuid.v4(),
        siteId: _scannedSite?.siteId ?? 'PUBLIC_SUBMISSION',
        userId: 'PUBLIC_USER',
        timestamp: DateTime.now(),
        latitude: _currentPosition!.latitude,
        longitude: _currentPosition!.longitude,
        waterLevelValue: _waterLevelValue ?? 0.0,
        photoFileName: cameraResult.fileName!,
        validationMethod: _scannedSite != null ? ValidationMethod.qr : ValidationMethod.gps,
        syncStatus: SyncStatus.pending,
      );

      // Save to database
      final dbHelper = DatabaseHelper.instance;
      await dbHelper.insertReading(reading);

      // Show success
      setState(() {
        _currentStep = SubmissionStep.complete;
        _isLoading = false;
      });

      // Auto-close after 5 seconds
      Future.delayed(Duration(seconds: 5), () {
        if (mounted) {
          Navigator.pop(context);
        }
      });

    } catch (e) {
      setState(() {
        _errorMessage = 'Submission failed: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        backgroundColor: Color(0xFF1565C0),
        leading: _currentStep != SubmissionStep.selectMethod && _currentStep != SubmissionStep.complete
            ? IconButton(
                icon: Icon(Icons.arrow_back),
                onPressed: _previousStep,
              )
            : null,
      ),
      backgroundColor: _currentStep == SubmissionStep.capturePhoto ? Colors.black : Colors.white,
      body: _buildStepBody(),
    );
  }

  String _getAppBarTitle() {
    switch (_currentStep) {
      case SubmissionStep.selectMethod:
        return 'Water Level Submission';
      case SubmissionStep.scanQr:
        return 'Scan QR Code';
      case SubmissionStep.enterWaterLevel:
        return 'Enter Water Level';
      case SubmissionStep.capturePhoto:
        return 'Capture Photo';
      case SubmissionStep.complete:
        return 'Submission Complete';
    }
  }

  Widget _buildStepBody() {
    if (_isLoading && _currentStep != SubmissionStep.capturePhoto) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading...'),
          ],
        ),
      );
    }

    if (_errorMessage != null && _currentStep != SubmissionStep.capturePhoto) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[300],
              ),
              SizedBox(height: 16),
              Text(
                'Error',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _errorMessage = null;
                  });
                },
                child: Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    switch (_currentStep) {
      case SubmissionStep.selectMethod:
        return _buildMethodSelection();
      case SubmissionStep.scanQr:
        return _buildQrScanner();
      case SubmissionStep.enterWaterLevel:
        return _buildWaterLevelInput();
      case SubmissionStep.capturePhoto:
        return _buildPhotoCapture();
      case SubmissionStep.complete:
        return _buildCompletionScreen();
    }
  }

  // Individual step builders
  Widget _buildMethodSelection() {
    return Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 40),
          Text(
            'How would you like to submit water level data?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 40),
          
          // QR Code method
          Card(
            child: InkWell(
              onTap: () {
                setState(() {
                  _useQrMethod = true;
                });
                _nextStep();
              },
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.qr_code_scanner,
                      size: 64,
                      color: Color(0xFF1565C0),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Scan QR Code',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Scan the QR code at a monitoring site for accurate location data',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          SizedBox(height: 20),
          
          // Manual method
          Card(
            child: InkWell(
              onTap: () {
                setState(() {
                  _useQrMethod = false;
                });
                _nextStep();
              },
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 64,
                      color: Color(0xFF1565C0),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Manual Entry',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Enter water level data manually with GPS location',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[600],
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

  Widget _buildQrScanner() {
    if (_qrController == null) {
      return Center(
        child: CircularProgressIndicator(),
      );
    }

    return Stack(
      children: [
        MobileScanner(
          controller: _qrController!,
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
              'Point your camera at the QR code at a monitoring site',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        
        // Loading overlay
        if (_isLoading)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Validating QR code...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWaterLevelInput() {
    return Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_scannedSite != null) ...[
            SizedBox(height: 20),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monitoring Site',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      _scannedSite!.siteName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'River: ${_scannedSite!.riverName}',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    Text(
                      'Location: ${_scannedSite!.district}, ${_scannedSite!.state}',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 30),
          ],
          
          Text(
            'Enter Water Level Reading',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 16),
          TextField(
            controller: _waterLevelController,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            decoration: InputDecoration(
              labelText: 'Water Level (meters)',
              hintText: 'Enter value between 0 and 50',
              suffixText: 'm',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.height),
            ),
            autofocus: true,
          ),
          SizedBox(height: 20),
          Text(
            'Please read the water level from the gauge and enter the value in meters.',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          
          Spacer(),
          
          ElevatedButton(
            onPressed: _nextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF1565C0),
              padding: EdgeInsets.symmetric(vertical: 16),
            ),
            child: Text(
              'Next: Capture Photo',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoCapture() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[300],
              ),
              SizedBox(height: 16),
              Text(
                'Camera Error',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _errorMessage = null;
                  });
                  _initializeCamera();
                },
                child: Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoading && !_cameraInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Initializing camera...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    }

    final cameraService = Provider.of<CameraService>(context, listen: false);
    
    return Stack(
      children: [
        // Camera Preview
        if (_cameraInitialized && cameraService.controller != null)
          Positioned.fill(
            child: CameraPreview(cameraService.controller!),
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
                    'Capture Water Level Photo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Point your camera at the water gauge and tap capture',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (_waterLevelValue != null) ...[
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Color(0xFF1565C0),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Water Level: ${_waterLevelValue!.toStringAsFixed(2)}m',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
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
                  // Back Button
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 30,
                      ),
                      onPressed: _previousStep,
                    ),
                  ),

                  // Capture Button
                  GestureDetector(
                    onTap: _isLoading ? null : _captureAndSubmit,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: _isLoading ? Colors.grey : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Color(0xFF1565C0),
                          width: 4,
                        ),
                      ),
                      child: _isLoading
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
                        await cameraService.toggleFlash();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompletionScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check,
              size: 60,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Thank You!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          SizedBox(height: 16),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Your water level data has been submitted successfully. This information will help with water monitoring efforts.',
              style: TextStyle(
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          
          if (_scannedSite != null) ...[
            SizedBox(height: 24),
            Card(
              margin: EdgeInsets.symmetric(horizontal: 32),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Submitted Data:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text('Site: ${_scannedSite!.siteName}'),
                    Text('River: ${_scannedSite!.riverName}'),
                    if (_waterLevelValue != null)
                      Text('Water Level: ${_waterLevelValue!.toStringAsFixed(2)} meters'),
                  ],
                ),
              ),
            ),
          ],
          
          SizedBox(height: 32),
          Text(
            'Returning to main screen...',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
