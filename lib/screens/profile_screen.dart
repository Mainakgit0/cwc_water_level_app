import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/geofencing_service.dart';
import '../database/database_helper.dart';
import '../services/location_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final GeofencingService _geofencingService = GeofencingService();
  final LocationService _locationService = LocationService();
  final ImagePicker _picker = ImagePicker();
  
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _designationController = TextEditingController();
  final _organizationController = TextEditingController();
  
  User? _currentUser;
  File? _profileImage;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isTestingMode = false;
  
  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadTestingMode();
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _designationController.dispose();
    _organizationController.dispose();
    super.dispose();
  }
  
  Future<void> _loadUserData() async {
    try {
      setState(() => _isLoading = true);
      
      User? user = await _authService.getCurrentUser();
      if (user != null) {
        setState(() {
          _currentUser = user;
          _nameController.text = user.name;
          _emailController.text = user.email;
          _phoneController.text = user.phoneNumber ?? '';
          _designationController.text = user.designation ?? '';
          _organizationController.text = user.organization ?? '';
        });
        
        // Load profile image if exists
        await _loadProfileImage();
      }
    } catch (e) {
      _showErrorSnackBar('Error loading user data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _loadProfileImage() async {
    try {
      if (_currentUser?.profileImagePath != null) {
        File imageFile = File(_currentUser!.profileImagePath!);
        if (await imageFile.exists()) {
          setState(() => _profileImage = imageFile);
        }
      }
    } catch (e) {
      print('Error loading profile image: $e');
    }
  }
  
  Future<void> _loadTestingMode() async {
    bool testingMode = await _geofencingService.isTestingModeEnabled();
    setState(() => _isTestingMode = testingMode);
  }
  
  Future<void> _pickImage() async {
    try {
      showModalBottomSheet(
        context: context,
        builder: (BuildContext context) {
          return SafeArea(
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Gallery'),
                  onTap: () {
                    Navigator.pop(context);
                    _getImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Camera'),
                  onTap: () {
                    Navigator.pop(context);
                    _getImage(ImageSource.camera);
                  },
                ),
                if (_profileImage != null)
                  ListTile(
                    leading: const Icon(Icons.delete),
                    title: const Text('Remove Photo'),
                    onTap: () {
                      Navigator.pop(context);
                      _removeImage();
                    },
                  ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      _showErrorSnackBar('Error opening image picker: $e');
    }
  }
  
  Future<void> _getImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      
      if (pickedFile != null) {
        // Save image to app directory
        String savedImagePath = await _saveImageToAppDirectory(pickedFile.path);
        
        setState(() {
          _profileImage = File(savedImagePath);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Error picking image: $e');
    }
  }
  
  Future<String> _saveImageToAppDirectory(String imagePath) async {
    try {
      Directory appDir = await getApplicationDocumentsDirectory();
      String profileImagesDir = '${appDir.path}/profile_images';
      
      Directory profileDir = Directory(profileImagesDir);
      if (!await profileDir.exists()) {
        await profileDir.create(recursive: true);
      }
      
      String fileName = 'profile_${_currentUser?.userId ?? 'user'}.jpg';
      String savedPath = '$profileImagesDir/$fileName';
      
      File originalFile = File(imagePath);
      await originalFile.copy(savedPath);
      
      return savedPath;
    } catch (e) {
      throw Exception('Failed to save image: $e');
    }
  }
  
  void _removeImage() {
    setState(() {
      _profileImage = null;
    });
  }
  
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    try {
      setState(() => _isSaving = true);
      
      if (_currentUser == null) return;
      
      // Update user data
      User updatedUser = User(
        userId: _currentUser!.userId,
        username: _currentUser!.username,
        password: _currentUser!.password, // Keep existing password
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        role: _currentUser!.role,
        assignedSiteIds: _currentUser!.assignedSiteIds,
        phoneNumber: _phoneController.text.trim().isNotEmpty 
            ? _phoneController.text.trim() : null,
        designation: _designationController.text.trim().isNotEmpty 
            ? _designationController.text.trim() : null,
        organization: _organizationController.text.trim().isNotEmpty 
            ? _organizationController.text.trim() : null,
        profileImagePath: _profileImage?.path,
        createdAt: _currentUser!.createdAt,
        lastLoginAt: DateTime.now(),
      );
      
      // Update user in database and authentication service
      await _authService.updateUserProfile(updatedUser);
      
      setState(() => _currentUser = updatedUser);
      
      _showSuccessSnackBar('Profile updated successfully');
    } catch (e) {
      _showErrorSnackBar('Error saving profile: $e');
    } finally {
      setState(() => _isSaving = false);
    }
  }
  
  Future<void> _toggleTestingMode() async {
    try {
      bool newMode = !_isTestingMode;
      await _geofencingService.setTestingMode(newMode);
      setState(() => _isTestingMode = newMode);
      
      _showSuccessSnackBar(
        'Testing mode ${newMode ? 'enabled' : 'disabled'}'
      );
    } catch (e) {
      _showErrorSnackBar('Error toggling testing mode: $e');
    }
  }
  
  void _showLocationInfo() async {
    try {
      var position = await _locationService.getCurrentLocation();
      if (position != null) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Current Location'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Latitude: ${position.latitude.toStringAsFixed(6)}'),
                Text('Longitude: ${position.longitude.toStringAsFixed(6)}'),
                Text('Accuracy: ${position.accuracy.toStringAsFixed(1)}m'),
                Text('Altitude: ${position.altitude.toStringAsFixed(1)}m'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      } else {
        _showErrorSnackBar('Unable to get current location');
      }
    } catch (e) {
      _showErrorSnackBar('Error getting location: $e');
    }
  }
  
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
  
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isSaving ? null : _saveProfile,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profile Image Section
                    _buildProfileImageSection(),
                    const SizedBox(height: 32),
                    
                    // User Information Form
                    _buildUserInfoForm(),
                    const SizedBox(height: 32),
                    
                    // Settings Section
                    _buildSettingsSection(),
                    const SizedBox(height: 32),
                    
                    // Actions Section
                    _buildActionsSection(),
                  ],
                ),
              ),
            ),
    );
  }
  
  Widget _buildProfileImageSection() {
    return Column(
      children: [
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey[200],
              border: Border.all(color: Colors.blue, width: 2),
            ),
            child: _profileImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(60),
                    child: Image.file(
                      _profileImage!,
                      fit: BoxFit.cover,
                    ),
                  )
                : const Icon(
                    Icons.person,
                    size: 60,
                    color: Colors.grey,
                  ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _pickImage,
          child: Text(
            _profileImage != null ? 'Change Photo' : 'Add Photo',
            style: const TextStyle(color: Colors.blue),
          ),
        ),
      ],
    );
  }
  
  Widget _buildUserInfoForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Personal Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your full name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your email';
                }
                if (!value.contains('@')) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _designationController,
              decoration: const InputDecoration(
                labelText: 'Designation',
                prefixIcon: Icon(Icons.work),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _organizationController,
              decoration: const InputDecoration(
                labelText: 'Organization',
                prefixIcon: Icon(Icons.business),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSettingsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Settings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            SwitchListTile(
              title: const Text('Testing Mode'),
              subtitle: const Text(
                'Bypass geofencing for testing purposes'
              ),
              value: _isTestingMode,
              onChanged: (value) => _toggleTestingMode(),
              activeColor: Colors.orange,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            ListTile(
              leading: const Icon(Icons.location_on),
              title: const Text('View Current Location'),
              onTap: _showLocationInfo,
            ),
            
            ListTile(
              leading: const Icon(Icons.assignment),
              title: const Text('Assigned Sites'),
              subtitle: Text('${_currentUser?.assignedSiteIds.length ?? 0} sites'),
              onTap: () {
                // Navigate to assigned sites screen
              },
            ),
            
            const Divider(),
            
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Logout',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () async {
                bool? confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Are you sure you want to logout?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );
                
                if (confirm == true) {
                  await _authService.logout();
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}