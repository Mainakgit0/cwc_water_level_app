// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'monitoring_site.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MonitoringSite _$MonitoringSiteFromJson(Map<String, dynamic> json) =>
    MonitoringSite(
      siteId: json['siteId'] as String,
      siteName: json['siteName'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      geofenceRadius: (json['geofenceRadius'] as num).toDouble(),
      qrCode: json['qrCode'] as String,
      riverName: json['riverName'] as String,
      state: json['state'] as String,
      district: json['district'] as String,
      isActive: json['isActive'] as bool? ?? true,
    );

Map<String, dynamic> _$MonitoringSiteToJson(MonitoringSite instance) =>
    <String, dynamic>{
      'siteId': instance.siteId,
      'siteName': instance.siteName,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'geofenceRadius': instance.geofenceRadius,
      'qrCode': instance.qrCode,
      'riverName': instance.riverName,
      'state': instance.state,
      'district': instance.district,
      'isActive': instance.isActive,
    };
