import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import '../services/camera_service.dart';
import '../services/location_service.dart';
import '../services/qr_service.dart';
import '../services/geofencing_service.dart';
import '../database/database_helper.dart';
import '../models/water_reading.dart';
import '../models/monitoring_site.dart';

class EnhancedPublicSubmissionScreen extends StatefulWidget {
  const EnhancedPublicSubmissionScreen({Key? key}) : super(key: key);

  @override
  State<EnhancedPublicSubmissionScreen> createState() => _EnhancedPublicSubmissionScreenState();
}

class _EnhancedPublicSubmissionScreenState extends State<EnhancedPublicSubmissionScreen> 
    with SingleTickerProviderStateMixin {
  final CameraService _cameraService = CameraService();
  final LocationService _locationService = LocationService();
  final QrService _qrService = QrService();
  final GeofencingService _geofencingService = GeofencingService();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final ImagePicker _picker = ImagePicker();
  
  final TextEditingController _waterLevelController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _locationNameController = TextEditingController();
  final TextEditingController _submitterNameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  
  File? _capturedImage;
  Position? _currentLocation;
  MonitoringSite? _selectedSite;
  MobileScannerController? _scannerController;
  
  bool _isLoading = false;
  bool _isScanning = false;
  bool _submissionComplete = false;
  String? _errorMessage;
  int _currentStep = 0;
  
  late TabController _tabController;
  
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _getCurrentLocation();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _waterLevelController.dispose();
    _remarksController.dispose();
    _locationNameController.dispose();
    _submitterNameController.dispose();
    _contactController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }
  
  Future<void> _getCurrentLocation() async {
    try {
      setState(() => _isLoading = true);
      Position? position = await _locationService.getCurrentLocation();
      setState(() {
        _currentLocation = position;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error getting location: $e';
        _isLoading = false;
      });
    }
  }
  
  Future<void> _scanQRCode() async {
    setState(() {
      _isScanning = true;
      _scannerController = MobileScannerController();
    });
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Scan QR Code'),
        content: SizedBox(
          width: 300,
          height: 300,
          child: MobileScanner(
            controller: _scannerController,
            onDetect: (BarcodeCapture capture) async {
              if (capture.barcodes.isNotEmpty) {
                String qrCode = capture.barcodes.first.rawValue ?? '';
                await _processQRCode(qrCode);
                if (mounted) {
                  Navigator.pop(context);
                }
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _isScanning = false);
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _processQRCode(String qrCode) async {
    try {
      var result = await _qrService.validateQrCode(qrCode);
      
      setState(() => _isScanning = false);
      
      if (result.isValid && result.site != null) {
        setState(() {
          _selectedSite = result.site;
          _locationNameController.text = result.site!.siteName;
        });
        
        _showSnackBar('QR Code scanned successfully: ${result.site!.siteName}', Colors.green);
      } else {
        _showSnackBar('Invalid QR Code: ${result.errorMessage}', Colors.red);
      }
    } catch (e) {
      setState(() => _isScanning = false);
      _showSnackBar('Error processing QR code: $e', Colors.red);
    }
  }
  
  Future<void> _captureImage() async {
    try {
      showModalBottomSheet(
        context: context,
        builder: (BuildContext context) {
          return SafeArea(
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Camera'),
                  onTap: () {
                    Navigator.pop(context);
                    _getImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Gallery'),
                  onTap: () {
                    Navigator.pop(context);
                    _getImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      _showSnackBar('Error opening camera: $e', Colors.red);
    }
  }
  
  Future<void> _getImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      
      if (pickedFile != null) {
        setState(() {
          _capturedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      _showSnackBar('Error picking image: $e', Colors.red);
    }
  }
  
  Future<void> _submitData() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_capturedImage == null) {
      _showSnackBar('Please capture a photo', Colors.red);
      return;
    }
    
    if (_currentLocation == null) {
      _showSnackBar('Location is required. Please enable GPS', Colors.red);
      return;
    }
    
    try {
      setState(() => _isLoading = true);
      
      // Create water reading record
      final uuid = Uuid();
      final reading = WaterReading(
        readingId: uuid.v4(),
        siteId: _selectedSite?.siteId ?? 'PUBLIC_SUBMISSION',
        userId: 'PUBLIC_USER',
        timestamp: DateTime.now(),
        latitude: _currentLocation!.latitude,
        longitude: _currentLocation!.longitude,
        waterLevelValue: double.tryParse(_waterLevelController.text) ?? 0.0,
        photoFileName: 'public_${DateTime.now().millisecondsSinceEpoch}.jpg',
        validationMethod: _selectedSite != null 
            ? ValidationMethod.qr 
            : ValidationMethod.gps,
        syncStatus: SyncStatus.pending,
      );
      
      // Save image to app directory
      await _saveImageToAppDirectory(reading.photoFileName);
      
      // Save reading to database
      await _dbHelper.insertReading(reading);
      
      setState(() {
        _submissionComplete = true;
        _isLoading = false;
      });
      
      // Show success and auto-close after 3 seconds
      Future.delayed(const Duration(seconds: 3), () {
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
  
  Future<void> _saveImageToAppDirectory(String fileName) async {
    if (_capturedImage == null) return;
    
    try {
      // Copy image to app directory using path_provider
      Directory appDir = await getApplicationDocumentsDirectory();
      String photoDir = '${appDir.path}/photos';
      Directory(photoDir).createSync(recursive: true);
      String newPath = '$photoDir/$fileName';
      await _capturedImage!.copy(newPath);
    } catch (e) {
      print('Error saving image: $e');
    }
  }
  
  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Water Level Submission'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _submissionComplete ? _buildSuccessPage() : _buildSubmissionForm(),
    );
  }
  
  Widget _buildSuccessPage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              size: 60,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Thank You!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Your water level data has been submitted successfully. This information will help with water monitoring efforts.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Automatically returning...',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSubmissionForm() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Location Card
            _buildLocationCard(),
            const SizedBox(height: 16),
            
            // QR Scanner Card
            _buildQRScannerCard(),
            const SizedBox(height: 16),
            
            // Photo Card
            _buildPhotoCard(),
            const SizedBox(height: 16),
            
            // Water Level Input Card
            _buildWaterLevelCard(),
            const SizedBox(height: 16),
            
            // Submitter Information Card
            _buildSubmitterInfoCard(),
            const SizedBox(height: 24),
            
            // Submit Button
            ElevatedButton(
              onPressed: _isLoading ? null : _submitData,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      'Submit Water Level Data',
                      style: TextStyle(fontSize: 16),
                    ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildLocationCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: const Text(
                    'Location Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _locationNameController,
              decoration: const InputDecoration(
                labelText: 'Location Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.place),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter location name';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            
            if (_currentLocation != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GPS Coordinates:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('Latitude: ${_currentLocation!.latitude.toStringAsFixed(6)}'),
                    Text('Longitude: ${_currentLocation!.longitude.toStringAsFixed(6)}'),
                  ],
                ),
              ),
            ] else ...[
              const Text(
                'Getting location...',
                style: TextStyle(color: Colors.orange),
              ),
            ],
            
            if (_selectedSite != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified, color: Colors.green),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Official Site: ${_selectedSite!.siteName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildQRScannerCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.qr_code_scanner, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: const Text(
                    'QR Code Scanner (Optional)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Scan the QR code at the monitoring site to automatically fill location details.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            
            ElevatedButton.icon(
              onPressed: _isScanning ? null : _scanQRCode,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(_isScanning ? 'Scanning...' : 'Scan QR Code'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPhotoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.camera_alt, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: const Text(
                    'Water Level Photo',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Please capture a clear photo of the water level.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            
            if (_capturedImage != null) ...[
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    _capturedImage!,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            
            ElevatedButton.icon(
              onPressed: _captureImage,
              icon: const Icon(Icons.camera_alt),
              label: Text(_capturedImage != null ? 'Retake Photo' : 'Capture Photo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _capturedImage != null ? Colors.green : Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildWaterLevelCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.water, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: const Text(
                    'Water Level Reading',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _waterLevelController,
              decoration: const InputDecoration(
                labelText: 'Water Level (meters)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.height),
                suffixText: 'm',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  double? level = double.tryParse(value);
                  if (level == null) {
                    return 'Please enter a valid number';
                  }
                  if (level < 0 || level > 50) {
                    return 'Water level should be between 0-50 meters';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _remarksController,
              decoration: const InputDecoration(
                labelText: 'Remarks (Optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.note),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSubmitterInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: const Text(
                    'Your Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _submitterNameController,
              decoration: const InputDecoration(
                labelText: 'Your Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _contactController,
              decoration: const InputDecoration(
                labelText: 'Contact Number (Optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
      ),
    );
  }
}