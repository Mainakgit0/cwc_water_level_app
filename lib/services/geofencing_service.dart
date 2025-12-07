import 'dart:async';
import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/monitoring_site.dart';
import '../database/database_helper.dart';
import 'location_service.dart';

class GeofencingService {
  static final GeofencingService _instance = GeofencingService._internal();
  factory GeofencingService() => _instance;
  GeofencingService._internal();

  final LocationService _locationService = LocationService();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  
  // Default radius for geofencing in meters
  static const double DEFAULT_RADIUS = 100.0;
  
  // Testing mode key for SharedPreferences
  static const String TESTING_MODE_KEY = 'geofencing_testing_mode';

  /// Check if testing mode is enabled
  Future<bool> isTestingModeEnabled() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(TESTING_MODE_KEY) ?? false;
    } catch (e) {
      print('Error checking testing mode: $e');
      return false;
    }
  }

  /// Enable or disable testing mode
  Future<void> setTestingMode(bool enabled) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(TESTING_MODE_KEY, enabled);
      print('Geofencing testing mode ${enabled ? 'enabled' : 'disabled'}');
    } catch (e) {
      print('Error setting testing mode: $e');
    }
  }

  /// Check if user is within geofence of a monitoring site
  Future<GeofenceResult> checkGeofence(String siteId, {double? customRadius}) async {
    try {
      // Check if testing mode is enabled
      bool testingMode = await isTestingModeEnabled();
      if (testingMode) {
        print('Geofencing: Testing mode enabled - bypassing location check');
        MonitoringSite? site = await _dbHelper.getSiteById(siteId);
        return GeofenceResult(
          isWithinGeofence: true,
          site: site,
          distance: 0.0,
          testingMode: true,
          message: 'Testing mode: Geofencing bypassed'
        );
      }

      // Get current location
      Position? currentLocation = await _locationService.getCurrentLocation();
      if (currentLocation == null) {
        return GeofenceResult(
          isWithinGeofence: false,
          site: null,
          distance: -1,
          testingMode: false,
          message: 'Unable to get current location'
        );
      }

      // Get monitoring site details
      MonitoringSite? site = await _dbHelper.getSiteById(siteId);
      if (site == null) {
        return GeofenceResult(
          isWithinGeofence: false,
          site: null,
          distance: -1,
          testingMode: false,
          message: 'Monitoring site not found'
        );
      }

      // Calculate distance
      double distance = Geolocator.distanceBetween(
        currentLocation.latitude,
        currentLocation.longitude,
        site.latitude,
        site.longitude
      );

      double radius = customRadius ?? DEFAULT_RADIUS;
      bool isWithin = distance <= radius;

      return GeofenceResult(
        isWithinGeofence: isWithin,
        site: site,
        distance: distance,
        testingMode: false,
        message: isWithin 
          ? 'You are within ${distance.toStringAsFixed(1)}m of ${site.siteName}'
          : 'You are ${distance.toStringAsFixed(1)}m from ${site.siteName}. Please move closer (within ${radius}m)'
      );
    } catch (e) {
      print('Error in geofence check: $e');
      return GeofenceResult(
        isWithinGeofence: false,
        site: null,
        distance: -1,
        testingMode: false,
        message: 'Error checking geofence: $e'
      );
    }
  }

  /// Find nearest monitoring site
  Future<NearestSiteResult?> findNearestSite() async {
    try {
      Position? currentLocation = await _locationService.getCurrentLocation();
      if (currentLocation == null) {
        return null;
      }

      List<MonitoringSite> sites = await _dbHelper.getAllSites();
      if (sites.isEmpty) {
        return null;
      }

      double minDistance = double.infinity;
      MonitoringSite? nearestSite;

      for (MonitoringSite site in sites) {
        double distance = Geolocator.distanceBetween(
          currentLocation.latitude,
          currentLocation.longitude,
          site.latitude,
          site.longitude
        );

        if (distance < minDistance) {
          minDistance = distance;
          nearestSite = site;
        }
      }

      if (nearestSite != null) {
        return NearestSiteResult(
          site: nearestSite,
          distance: minDistance,
          isWithinGeofence: minDistance <= DEFAULT_RADIUS
        );
      }

      return null;
    } catch (e) {
      print('Error finding nearest site: $e');
      return null;
    }
  }

  /// Check if user is within any monitoring site geofence
  Future<List<GeofenceResult>> checkAllGeofences({double? customRadius}) async {
    try {
      List<MonitoringSite> sites = await _dbHelper.getAllSites();
      List<GeofenceResult> results = [];

      for (MonitoringSite site in sites) {
        GeofenceResult result = await checkGeofence(site.siteId, customRadius: customRadius);
        results.add(result);
      }

      return results;
    } catch (e) {
      print('Error checking all geofences: $e');
      return [];
    }
  }

  /// Monitor geofence continuously
  Stream<GeofenceResult> monitorGeofence(String siteId, {double? customRadius, Duration interval = const Duration(seconds: 10)}) {
    StreamController<GeofenceResult> controller = StreamController<GeofenceResult>();
    
    Timer.periodic(interval, (timer) async {
      try {
        GeofenceResult result = await checkGeofence(siteId, customRadius: customRadius);
        controller.add(result);
      } catch (e) {
        print('Error in geofence monitoring: $e');
        controller.addError(e);
      }
    });

    return controller.stream;
  }

  /// Calculate distance between two coordinates
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  /// Check if coordinates are within radius
  static bool isWithinRadius(double lat1, double lon1, double lat2, double lon2, double radiusInMeters) {
    double distance = calculateDistance(lat1, lon1, lat2, lon2);
    return distance <= radiusInMeters;
  }
}

class GeofenceResult {
  final bool isWithinGeofence;
  final MonitoringSite? site;
  final double distance;
  final bool testingMode;
  final String message;

  GeofenceResult({
    required this.isWithinGeofence,
    required this.site,
    required this.distance,
    required this.testingMode,
    required this.message,
  });

  Map<String, dynamic> toMap() {
    return {
      'isWithinGeofence': isWithinGeofence,
      'siteId': site?.siteId,
      'siteName': site?.siteName,
      'distance': distance,
      'testingMode': testingMode,
      'message': message,
    };
  }
}

class NearestSiteResult {
  final MonitoringSite site;
  final double distance;
  final bool isWithinGeofence;

  NearestSiteResult({
    required this.site,
    required this.distance,
    required this.isWithinGeofence,
  });

  Map<String, dynamic> toMap() {
    return {
      'site': site.toMap(),
      'distance': distance,
      'isWithinGeofence': isWithinGeofence,
    };
  }
}