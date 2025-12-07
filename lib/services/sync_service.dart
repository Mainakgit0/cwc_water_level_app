import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:workmanager/workmanager.dart';
import '../database/database_helper.dart';
import '../models/water_reading.dart';
import '../services/camera_service.dart';
import 'dart:io';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  static const String _baseUrl = 'https://api.cwc.gov.in'; // Placeholder URL
  static const String _syncTaskName = 'background_sync_task';

  bool _isInitialized = false;
  bool _isSyncing = false;

  bool get isInitialized => _isInitialized;
  bool get isSyncing => _isSyncing;

  /// Initialize the sync service and background workers
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: false,
      );

      // Register periodic sync task
      await Workmanager().registerPeriodicTask(
        _syncTaskName,
        _syncTaskName,
        frequency: Duration(hours: 1), // Sync every hour
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
        ),
      );

      _isInitialized = true;
    } catch (e) {
      print('Error initializing sync service: $e');
    }
  }

  /// Check if device has internet connectivity
  Future<bool> hasConnectivity() async {
    try {
      var connectivityResults = await (Connectivity().checkConnectivity());
      // Handle the case where checkConnectivity returns a List<ConnectivityResult>
      if (connectivityResults is List<ConnectivityResult>) {
        return !connectivityResults.contains(ConnectivityResult.none) && connectivityResults.isNotEmpty;
      }
      // This shouldn't happen with current versions but kept for safety
      return false;
    } catch (e) {
      print('Error checking connectivity: $e');
      return false;
    }
  }

  /// Manually trigger sync process
  Future<SyncResult> syncPendingReadings() async {
    if (_isSyncing) {
      return SyncResult(
        success: false,
        message: 'Sync already in progress',
        syncedCount: 0,
        failedCount: 0,
      );
    }

    _isSyncing = true;

    try {
      // Check connectivity
      bool hasConnection = await hasConnectivity();
      if (!hasConnection) {
        return SyncResult(
          success: false,
          message: 'No internet connection',
          syncedCount: 0,
          failedCount: 0,
        );
      }

      final dbHelper = DatabaseHelper.instance;
      List<WaterReading> pendingReadings = await dbHelper.getPendingSyncReadings();

      if (pendingReadings.isEmpty) {
        return SyncResult(
          success: true,
          message: 'No readings to sync',
          syncedCount: 0,
          failedCount: 0,
        );
      }

      int syncedCount = 0;
      int failedCount = 0;

      for (WaterReading reading in pendingReadings) {
        try {
          bool synced = await _syncSingleReading(reading);
          if (synced) {
            await dbHelper.updateReadingSyncStatus(
              reading.readingId,
              SyncStatus.synced,
            );
            syncedCount++;
          } else {

            
            await dbHelper.updateReadingSyncStatus(
              reading.readingId,
              SyncStatus.failed,
              'Failed to upload to server',
            );
            failedCount++;
          }
        } catch (e) {
          await dbHelper.updateReadingSyncStatus(
            reading.readingId,
            SyncStatus.failed,
            'Sync error: $e',
          );
          failedCount++;
        }

        // Small delay between requests to avoid overwhelming server
        await Future.delayed(Duration(milliseconds: 500));
      }

      return SyncResult(
        success: syncedCount > 0,
        message: 'Synced $syncedCount readings, $failedCount failed',
        syncedCount: syncedCount,
        failedCount: failedCount,
      );

    } catch (e) {
      return SyncResult(
        success: false,
        message: 'Sync failed: $e',
        syncedCount: 0,
        failedCount: 0,
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync a single reading to the server
  Future<bool> _syncSingleReading(WaterReading reading) async {
    try {
      // Upload photo first
      String? photoUrl = await _uploadPhoto(reading.photoFileName);
      if (photoUrl == null) {
        print('Failed to upload photo for reading ${reading.readingId}');
        return false;
      }

      // Prepare reading data
      Map<String, dynamic> readingData = reading.toServerJson();
      readingData['photoUrl'] = photoUrl;

      // Send reading data to server
      final response = await http.post(
        Uri.parse('$_baseUrl/api/water-readings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer <API_TOKEN>', // In production, manage API tokens securely
        },
        body: json.encode(readingData),
      ).timeout(Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Successfully synced reading ${reading.readingId}');
        return true;
      } else {
        print('Failed to sync reading ${reading.readingId}: ${response.statusCode}');
        return false;
      }

    } catch (e) {
      print('Error syncing reading ${reading.readingId}: $e');
      return false;
    }
  }

  /// Upload photo to server and return URL
  Future<String?> _uploadPhoto(String photoFileName) async {
    try {
      final cameraService = CameraService();
      File? photoFile = await cameraService.getPhotoFile(photoFileName);
      
      if (photoFile == null || !await photoFile.exists()) {
        print('Photo file not found: $photoFileName');
        return null;
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/api/upload-photo'),
      );

      request.headers.addAll({
        'Authorization': 'Bearer <API_TOKEN>',
      });

      request.files.add(
        await http.MultipartFile.fromPath(
          'photo',
          photoFile.path,
          filename: photoFileName,
        ),
      );

      var response = await request.send().timeout(Duration(seconds: 60));
      
      if (response.statusCode == 200) {
        var responseBody = await response.stream.bytesToString();
        var data = json.decode(responseBody);
        return data['photoUrl'];
      } else {
        print('Failed to upload photo: ${response.statusCode}');
        return null;
      }

    } catch (e) {
      print('Error uploading photo $photoFileName: $e');
      return null;
    }
  }

  /// Get sync status summary
  Future<SyncStatusInfo> getSyncStatus() async {
    try {
      final dbHelper = DatabaseHelper.instance;
      int pendingCount = await dbHelper.getPendingSyncCount();
      
      return SyncStatusInfo(
        hasPendingReadings: pendingCount > 0,
        pendingCount: pendingCount,
        lastSyncTime: null, // Could implement last sync tracking
        isConnected: await hasConnectivity(),
      );
    } catch (e) {
      return SyncStatusInfo(
        hasPendingReadings: false,
        pendingCount: 0,
        lastSyncTime: null,
        isConnected: false,
      );
    }
  }

  /// Cancel background sync tasks
  Future<void> cancelBackgroundSync() async {
    try {
      await Workmanager().cancelByUniqueName(_syncTaskName);
    } catch (e) {
      print('Error canceling background sync: $e');
    }
  }

  /// Clean up old synced data
  Future<void> cleanupOldData({int daysToKeep = 30}) async {
    try {
      final dbHelper = DatabaseHelper.instance;
      await dbHelper.deleteOldSyncedReadings(daysToKeep: daysToKeep);
    } catch (e) {
      print('Error cleaning up old data: $e');
    }
  }
}

/// Background callback for Workmanager
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      print('Background sync task started: $task');
      
      SyncService syncService = SyncService();
      SyncResult result = await syncService.syncPendingReadings();
      
      print('Background sync completed: ${result.message}');
      return result.success;
    } catch (e) {
      print('Background sync error: $e');
      return false;
    }
  });
}

class SyncResult {
  final bool success;
  final String message;
  final int syncedCount;
  final int failedCount;

  SyncResult({
    required this.success,
    required this.message,
    required this.syncedCount,
    required this.failedCount,
  });

  Map<String, dynamic> toMap() {
    return {
      'success': success,
      'message': message,
      'syncedCount': syncedCount,
      'failedCount': failedCount,
    };
  }
}

class SyncStatusInfo {
  final bool hasPendingReadings;
  final int pendingCount;
  final DateTime? lastSyncTime;
  final bool isConnected;

  SyncStatusInfo({
    required this.hasPendingReadings,
    required this.pendingCount,
    this.lastSyncTime,
    required this.isConnected,
  });

  Map<String, dynamic> toMap() {
    return {
      'hasPendingReadings': hasPendingReadings,
      'pendingCount': pendingCount,
      'lastSyncTime': lastSyncTime?.toIso8601String(),
      'isConnected': isConnected,
    };
  }
}
