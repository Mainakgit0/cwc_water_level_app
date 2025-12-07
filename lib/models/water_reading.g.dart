// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'water_reading.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WaterReading _$WaterReadingFromJson(Map<String, dynamic> json) => WaterReading(
      readingId: json['readingId'] as String,
      siteId: json['siteId'] as String,
      userId: json['userId'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      waterLevelValue: (json['waterLevelValue'] as num).toDouble(),
      photoFileName: json['photoFileName'] as String,
      validationMethod:
          $enumDecode(_$ValidationMethodEnumMap, json['validationMethod']),
      syncStatus:
          $enumDecodeNullable(_$SyncStatusEnumMap, json['syncStatus']) ??
              SyncStatus.pending,
      errorMessage: json['errorMessage'] as String?,
    );

Map<String, dynamic> _$WaterReadingToJson(WaterReading instance) =>
    <String, dynamic>{
      'readingId': instance.readingId,
      'siteId': instance.siteId,
      'userId': instance.userId,
      'timestamp': instance.timestamp.toIso8601String(),
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'waterLevelValue': instance.waterLevelValue,
      'photoFileName': instance.photoFileName,
      'validationMethod': _$ValidationMethodEnumMap[instance.validationMethod]!,
      'syncStatus': _$SyncStatusEnumMap[instance.syncStatus]!,
      'errorMessage': instance.errorMessage,
    };

const _$ValidationMethodEnumMap = {
  ValidationMethod.gps: 'gps',
  ValidationMethod.qr: 'qr',
};

const _$SyncStatusEnumMap = {
  SyncStatus.pending: 'pending',
  SyncStatus.synced: 'synced',
  SyncStatus.failed: 'failed',
};
