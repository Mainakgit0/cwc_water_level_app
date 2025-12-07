import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/monitoring_site.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  Position? _currentPosition;
  bool _isLocationEnabled = false;

  Position? get currentPosition => _currentPosition;
  bool get isLocationEnabled => _isLocationEnabled;

  /// Request location permissions from the user
  Future<bool> requestLocationPermission() async {
    try {
      // Check if location service is enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return false;
      }

      // Check location permission status
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return false;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        // Open app settings if permission is permanently denied
        await openAppSettings();
        return false;
      }

      _isLocationEnabled = true;
      return true;
    } catch (e) {
      print('Error requesting location permission: $e');
      return false;
    }
  }

  /// Get the current location of the device
  Future<Position?> getCurrentLocation() async {
    try {
      if (!_isLocationEnabled) {
        bool permissionGranted = await requestLocationPermission();
        if (!permissionGranted) {
          return null;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      );

      _currentPosition = position;
      return position;
    } catch (e) {
      print('Error getting current location: $e');
      return null;
    }
  }

  /// Calculate distance between two coordinates in meters
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  /// Check if current location is within the geofence of a monitoring site
  Future<GeofenceValidationResult> validateGeofence(MonitoringSite site) async {
    try {
      Position? currentPos = await getCurrentLocation();
      if (currentPos == null) {
        return GeofenceValidationResult(
          isValid: false,
          errorMessage: 'Unable to get current location',
          distance: null,
        );
      }

      double distance = calculateDistance(
        currentPos.latitude,
        currentPos.longitude,
        site.latitude,
        site.longitude,
      );

      bool isWithinGeofence = distance <= site.geofenceRadius;

      return GeofenceValidationResult(
        isValid: isWithinGeofence,
        distance: distance,
        currentLatitude: currentPos.latitude,
        currentLongitude: currentPos.longitude,
        errorMessage: isWithinGeofence 
            ? null 
            : 'You are ${(distance - site.geofenceRadius).toInt()}m outside the allowed area',
      );
    } catch (e) {
      return GeofenceValidationResult(
        isValid: false,
        errorMessage: 'Error validating location: $e',
        distance: null,
      );
    }
  }

  /// Get formatted distance string
  String formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toInt()}m';
    } else {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)}km';
    }
  }

  /// Stream location updates for real-time tracking
  Stream<Position> getLocationStream() {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update when moved 10 meters
    );
    
    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  /// Check if location services are available and enabled
  Future<LocationServiceStatus> checkLocationServiceStatus() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationServiceStatus.disabled;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      switch (permission) {
        case LocationPermission.denied:
          return LocationServiceStatus.permissionDenied;
        case LocationPermission.deniedForever:
          return LocationServiceStatus.permissionDeniedForever;
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          return LocationServiceStatus.enabled;
        case LocationPermission.unableToDetermine:
          return LocationServiceStatus.error;
      }
    } catch (e) {
      print('Error checking location service status: $e');
      return LocationServiceStatus.error;
    }
  }

  /// Open location settings
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }
}

class GeofenceValidationResult {
  final bool isValid;
  final double? distance;
  final double? currentLatitude;
  final double? currentLongitude;
  final String? errorMessage;

  GeofenceValidationResult({
    required this.isValid,
    this.distance,
    this.currentLatitude,
    this.currentLongitude,
    this.errorMessage,
  });

  Map<String, dynamic> toMap() {
    return {
      'isValid': isValid,
      'distance': distance,
      'currentLatitude': currentLatitude,
      'currentLongitude': currentLongitude,
      'errorMessage': errorMessage,
    };
  }
}

enum LocationServiceStatus {
  enabled,
  disabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}