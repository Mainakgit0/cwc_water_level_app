import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../models/user.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String _userIdKey = 'logged_in_user_id';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _lastLoginTimeKey = 'last_login_time';

  User? _currentUser;
  bool _isLoggedIn = false;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;

  /// Initialize authentication service and check for existing session
  Future<void> initialize() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      
      _isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;
      
      if (_isLoggedIn) {
        String? userId = prefs.getString(_userIdKey);
        if (userId != null) {
          // Check session validity (optional: implement session timeout)
          String? lastLoginTimeStr = prefs.getString(_lastLoginTimeKey);
          if (lastLoginTimeStr != null) {
            DateTime lastLoginTime = DateTime.parse(lastLoginTimeStr);
            Duration sessionDuration = DateTime.now().difference(lastLoginTime);
            
            // Session expires after 24 hours
            if (sessionDuration.inHours > 24) {
              await logout();
              return;
            }
          }
          
          // Load user data from database
          DatabaseHelper dbHelper = DatabaseHelper.instance;
          _currentUser = await dbHelper.getUserById(userId);
          
          if (_currentUser == null) {
            // User not found in database, clear session
            await logout();
          }
        } else {
          // Invalid session data, clear it
          await logout();
        }
      }
    } catch (e) {
      print('Error initializing auth service: $e');
      await logout(); // Clear any corrupted data
    }
  }

  /// Authenticate user with userId and password
  Future<AuthResult> login(String userId, String password) async {
    try {
      // Validate input
      if (userId.trim().isEmpty || password.trim().isEmpty) {
        return AuthResult(
          success: false,
          errorMessage: 'Please enter both User ID and Password',
        );
      }

      // Check credentials against database
      DatabaseHelper dbHelper = DatabaseHelper.instance;
      User? user = await dbHelper.authenticateUser(userId.trim(), password);

      if (user != null) {
        _currentUser = user;
        _isLoggedIn = true;

        // Save session to shared preferences
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_isLoggedInKey, true);
        await prefs.setString(_userIdKey, user.userId);
        await prefs.setString(_lastLoginTimeKey, DateTime.now().toIso8601String());

        return AuthResult(
          success: true,
          user: user,
        );
      } else {
        return AuthResult(
          success: false,
          errorMessage: 'Invalid User ID or Password. Please try again.',
        );
      }
    } catch (e) {
      return AuthResult(
        success: false,
        errorMessage: 'Login failed: ${e.toString()}',
      );
    }
  }

  /// Logout current user
  Future<void> logout() async {
    try {
      _currentUser = null;
      _isLoggedIn = false;

      // Clear session from shared preferences
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_isLoggedInKey);
      await prefs.remove(_userIdKey);
      await prefs.remove(_lastLoginTimeKey);
    } catch (e) {
      print('Error during logout: $e');
    }
  }

  /// Check if current session is valid
  Future<bool> isSessionValid() async {
    try {
      if (!_isLoggedIn || _currentUser == null) {
        return false;
      }

      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? lastLoginTimeStr = prefs.getString(_lastLoginTimeKey);
      
      if (lastLoginTimeStr != null) {
        DateTime lastLoginTime = DateTime.parse(lastLoginTimeStr);
        Duration sessionDuration = DateTime.now().difference(lastLoginTime);
        
        // Session expires after 24 hours
        if (sessionDuration.inHours > 24) {
          await logout();
          return false;
        }
      }

      return true;
    } catch (e) {
      print('Error checking session validity: $e');
      await logout();
      return false;
    }
  }

  /// Refresh session timestamp
  Future<void> refreshSession() async {
    try {
      if (_isLoggedIn) {
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString(_lastLoginTimeKey, DateTime.now().toIso8601String());
      }
    } catch (e) {
      print('Error refreshing session: $e');
    }
  }

  /// Get user's assigned monitoring sites
  Future<List<String>> getUserAssignedSites() async {
    if (_currentUser != null) {
      return _currentUser!.assignedSiteIds;
    }
    return [];
  }

  /// Check if user has access to a specific site
  bool hasAccessToSite(String siteId) {
    if (_currentUser != null) {
      return _currentUser!.assignedSiteIds.contains(siteId);
    }
    return false;
  }

  /// Get user display information
  Map<String, String> getUserDisplayInfo() {
    if (_currentUser != null) {
      return {
        'userId': _currentUser!.userId,
        'name': _currentUser!.name,
        'organization': _currentUser!.organization ?? 'Not specified',
        'assignedSitesCount': _currentUser!.assignedSiteIds.length.toString(),
      };
    }
    return {};
  }

  /// Update user profile
  Future<bool> updateUserProfile(User updatedUser) async {
    try {
      DatabaseHelper dbHelper = DatabaseHelper.instance;
      int result = await dbHelper.updateUserProfile(updatedUser);
      
      if (result > 0) {
        // Update current user in memory if it's the same user
        if (_currentUser != null && _currentUser!.userId == updatedUser.userId) {
          _currentUser = updatedUser;
        }
        return true;
      }
      return false;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }
  
  /// Get current user
  Future<User?> getCurrentUser() async {
    if (_currentUser != null) {
      return _currentUser;
    }
    
    // Try to load from database if we have a session
    if (_isLoggedIn) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? userId = prefs.getString(_userIdKey);
      if (userId != null) {
        DatabaseHelper dbHelper = DatabaseHelper.instance;
        _currentUser = await dbHelper.getUserById(userId);
        return _currentUser;
      }
    }
    
    return null;
  }
  
  /// Check if credentials format is valid
  bool isValidCredentialFormat(String userId, String password) {
    // User ID should be alphanumeric and at least 3 characters
    RegExp userIdRegex = RegExp(r'^[A-Za-z0-9]{3,20}$');
    if (!userIdRegex.hasMatch(userId.trim())) {
      return false;
    }

    // Password should be at least 6 characters
    if (password.trim().length < 6) {
      return false;
    }

    return true;
  }
}

class AuthResult {
  final bool success;
  final User? user;
  final String? errorMessage;

  AuthResult({
    required this.success,
    this.user,
    this.errorMessage,
  });

  Map<String, dynamic> toMap() {
    return {
      'success': success,
      'user': user?.toMap(),
      'errorMessage': errorMessage,
    };
  }
}