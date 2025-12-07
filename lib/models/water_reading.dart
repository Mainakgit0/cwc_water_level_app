import 'package:json_annotation/json_annotation.dart';

part 'water_reading.g.dart';

enum ValidationMethod { gps, qr }
enum SyncStatus { pending, synced, failed }

@JsonSerializable()
class WaterReading {
  final String readingId;
  final String siteId;
  final String userId;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final double waterLevelValue;
  final String photoFileName;
  final ValidationMethod validationMethod;
  final SyncStatus syncStatus;
  final String? errorMessage;

  WaterReading({
    required this.readingId,
    required this.siteId,
    required this.userId,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.waterLevelValue,
    required this.photoFileName,
    required this.validationMethod,
    this.syncStatus = SyncStatus.pending,
    this.errorMessage,
  });

  factory WaterReading.fromJson(Map<String, dynamic> json) => _$WaterReadingFromJson(json);
  Map<String, dynamic> toJson() => _$WaterReadingToJson(this);

  // Database conversion methods
  Map<String, dynamic> toMap() {
    return {
      'readingId': readingId,
      'siteId': siteId,
      'userId': userId,
      'timestamp': timestamp.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'waterLevelValue': waterLevelValue,
      'photoFileName': photoFileName,
      'validationMethod': validationMethod.toString().split('.').last,
      'syncStatus': syncStatus.toString().split('.').last,
      'errorMessage': errorMessage,
    };
  }

  factory WaterReading.fromMap(Map<String, dynamic> map) {
    return WaterReading(
      readingId: map['readingId'] ?? '',
      siteId: map['siteId'] ?? '',
      userId: map['userId'] ?? '',
      timestamp: DateTime.parse(map['timestamp'] ?? DateTime.now().toIso8601String()),
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      waterLevelValue: (map['waterLevelValue'] ?? 0.0).toDouble(),
      photoFileName: map['photoFileName'] ?? '',
      validationMethod: ValidationMethod.values.firstWhere(
        (e) => e.toString().split('.').last == map['validationMethod'],
        orElse: () => ValidationMethod.gps,
      ),
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.toString().split('.').last == map['syncStatus'],
        orElse: () => SyncStatus.pending,
      ),
      errorMessage: map['errorMessage'],
    );
  }

  // PostgreSQL Row conversion
  factory WaterReading.fromPostgreSQLRow(List<dynamic> row) {
    return WaterReading(
      readingId: row[0] as String,
      siteId: row[1] as String,
      userId: row[2] as String,
      timestamp: row[3] as DateTime,
      latitude: row[4] as double,
      longitude: row[5] as double,
      waterLevelValue: row[6] as double,
      photoFileName: row[7] as String,
      validationMethod: ValidationMethod.values.firstWhere(
        (e) => e.toString().split('.').last == (row[8] as String),
        orElse: () => ValidationMethod.gps,
      ),
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (row[9] as String),
        orElse: () => SyncStatus.pending,
      ),
      errorMessage: row[10] as String?,
    );
  }

  // Create a copy with updated sync status
  WaterReading copyWith({
    String? readingId,
    String? siteId,
    String? userId,
    DateTime? timestamp,
    double? latitude,
    double? longitude,
    double? waterLevelValue,
    String? photoFileName,
    ValidationMethod? validationMethod,
    SyncStatus? syncStatus,
    String? errorMessage,
  }) {
    return WaterReading(
      readingId: readingId ?? this.readingId,
      siteId: siteId ?? this.siteId,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      waterLevelValue: waterLevelValue ?? this.waterLevelValue,
      photoFileName: photoFileName ?? this.photoFileName,
      validationMethod: validationMethod ?? this.validationMethod,
      syncStatus: syncStatus ?? this.syncStatus,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  // Convert to server JSON format
  Map<String, dynamic> toServerJson() {
    return {
      'readingId': readingId,
      'siteId': siteId,
      'userId': userId,
      'timestamp': timestamp.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'waterLevelValue': waterLevelValue,
      'photoFileName': photoFileName,
      'validationMethod': validationMethod.toString().split('.').last,
    };
  }
}