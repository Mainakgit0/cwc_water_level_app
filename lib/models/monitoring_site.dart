import 'package:json_annotation/json_annotation.dart';
import 'dart:math';

part 'monitoring_site.g.dart';

@JsonSerializable()
class MonitoringSite {
  final String siteId;
  final String siteName;
  final double latitude;
  final double longitude;
  final double geofenceRadius; // in meters
  final String qrCode;
  final String riverName;
  final String state;
  final String district;
  final bool isActive;

  MonitoringSite({
    required this.siteId,
    required this.siteName,
    required this.latitude,
    required this.longitude,
    required this.geofenceRadius,
    required this.qrCode,
    required this.riverName,
    required this.state,
    required this.district,
    this.isActive = true,
  });

  factory MonitoringSite.fromJson(Map<String, dynamic> json) => _$MonitoringSiteFromJson(json);
  Map<String, dynamic> toJson() => _$MonitoringSiteToJson(this);

  // Database conversion methods
  Map<String, dynamic> toMap() {
    return {
      'siteId': siteId,
      'siteName': siteName,
      'latitude': latitude,
      'longitude': longitude,
      'geofenceRadius': geofenceRadius,
      'qrCode': qrCode,
      'riverName': riverName,
      'state': state,
      'district': district,
      'isActive': isActive ? 1 : 0,
    };
  }

  factory MonitoringSite.fromMap(Map<String, dynamic> map) {
    return MonitoringSite(
      siteId: map['siteId'] ?? '',
      siteName: map['siteName'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      geofenceRadius: (map['geofenceRadius'] ?? 100.0).toDouble(),
      qrCode: map['qrCode'] ?? '',
      riverName: map['riverName'] ?? '',
      state: map['state'] ?? '',
      district: map['district'] ?? '',
      isActive: (map['isActive'] ?? 1) == 1,
    );
  }

  // PostgreSQL Row conversion
  factory MonitoringSite.fromPostgreSQLRow(List<dynamic> row) {
    return MonitoringSite(
      siteId: row[0] as String,
      siteName: row[1] as String,
      latitude: row[2] as double,
      longitude: row[3] as double,
      geofenceRadius: row[4] as double,
      qrCode: row[5] as String,
      riverName: row[6] as String,
      state: row[7] as String,
      district: row[8] as String,
      isActive: row[9] as bool,
    );
  }

  // Calculate distance from current location
  double distanceFromLocation(double currentLat, double currentLng) {
    // Simple distance calculation (for more accurate, use geolocator.distanceBetween)
    const double earthRadius = 6371000; // meters
    double lat1Rad = latitude * (3.14159265359 / 180);
    double lat2Rad = currentLat * (3.14159265359 / 180);
    double deltaLat = (currentLat - latitude) * (3.14159265359 / 180);
    double deltaLng = (currentLng - longitude) * (3.14159265359 / 180);

    double a = (deltaLat / 2) * (deltaLat / 2) +
        (deltaLat / 2) * (deltaLat / 2) * (deltaLng / 2) * (deltaLng / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  // Check if current location is within geofence
  bool isWithinGeofence(double currentLat, double currentLng) {
    double distance = distanceFromLocation(currentLat, currentLng);
    return distance <= geofenceRadius;
  }
}
