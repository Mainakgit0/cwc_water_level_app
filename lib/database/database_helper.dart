import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/monitoring_site.dart';
import '../models/water_reading.dart';

class DatabaseHelper {
  static const _databaseName = 'cwc_water_level.db';
  static const int _databaseVersion = 2;

  // Table names
  static const String usersTable = 'users';
  static const String sitesTable = 'monitoring_sites';
  static const String readingsTable = 'water_readings';

  // Singleton pattern
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  
  // Web platform mock storage
  static List<Map<String, dynamic>> _webUsers = [];
  static List<Map<String, dynamic>> _webSites = [];
  static List<Map<String, dynamic>> _webReadings = [];
  static bool _webDataInitialized = false;
  
  Future<Database> get database async {
    if (kIsWeb) {
      // For web platform, initialize mock data and throw error
      if (!_webDataInitialized) {
        await _initWebData();
      }
      throw UnsupportedError('Database operations not supported on web. Use web-specific methods.');
    }
    
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create users table
    await db.execute('''
      CREATE TABLE $usersTable(
        userId TEXT PRIMARY KEY,
        username TEXT NOT NULL,
        password TEXT NOT NULL,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'field_officer',
        phoneNumber TEXT,
        designation TEXT,
        organization TEXT,
        profileImagePath TEXT,
        assignedSiteIds TEXT,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        lastLoginAt TEXT
      )
    ''');

    // Create monitoring sites table
    await db.execute('''
      CREATE TABLE $sitesTable(
        siteId TEXT PRIMARY KEY,
        siteName TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        geofenceRadius REAL NOT NULL,
        qrCode TEXT NOT NULL,
        riverName TEXT NOT NULL,
        state TEXT NOT NULL,
        district TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Create water readings table
    await db.execute('''
      CREATE TABLE $readingsTable(
        readingId TEXT PRIMARY KEY,
        siteId TEXT NOT NULL,
        userId TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        waterLevelValue REAL NOT NULL,
        photoFileName TEXT NOT NULL,
        validationMethod TEXT NOT NULL,
        syncStatus TEXT NOT NULL DEFAULT 'pending',
        errorMessage TEXT,
        FOREIGN KEY (siteId) REFERENCES $sitesTable (siteId),
        FOREIGN KEY (userId) REFERENCES $usersTable (userId)
      )
    ''');

    // Insert default test data
    await _insertTestData(db);
  }
  
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add new columns to users table
      await db.execute('ALTER TABLE $usersTable ADD COLUMN username TEXT DEFAULT ""');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN email TEXT DEFAULT ""');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN role TEXT DEFAULT "field_officer"');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN phoneNumber TEXT');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN designation TEXT');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN organization TEXT');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN profileImagePath TEXT');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN createdAt TEXT DEFAULT ""');
      await db.execute('ALTER TABLE $usersTable ADD COLUMN lastLoginAt TEXT');
      
      // Update existing users with new fields
      await db.execute('''
        UPDATE $usersTable 
        SET username = userId, 
            email = userId || '@cwc.gov.in',
            createdAt = datetime('now'),
            lastLoginAt = datetime('now')
        WHERE username = '' OR email = '' OR createdAt = ''
      ''');
      
      // Add more monitoring sites
      await _insertAdditionalSites(db);
    }
  }

  Future<void> _initWebData() async {
    // Initialize mock data for web platform
    _webUsers = [
      {
        'userId': 'CWC001',
        'password': 'password123',
        'name': 'John Doe',
        'department': 'Field Operations',
        'isActive': 1,
        'assignedSiteIds': 'SITE001,SITE002'
      },
      {
        'userId': 'CWC002',
        'password': 'password456',
        'name': 'Jane Smith',
        'department': 'River Monitoring',
        'isActive': 1,
        'assignedSiteIds': 'SITE003'
      }
    ];

    _webSites = [
      {
        'siteId': 'SITE001',
        'siteName': 'Yamuna Bridge Station',
        'latitude': 28.6139,
        'longitude': 77.2090,
        'geofenceRadius': 500.0,
        'qrCode': 'CWC_SITE001_YAMUNA',
        'riverName': 'Yamuna',
        'state': 'Delhi',
        'district': 'New Delhi',
        'isActive': 1
      },
      {
        'siteId': 'SITE002',
        'siteName': 'Ganga Ghat Station',
        'latitude': 25.3176,
        'longitude': 82.9739,
        'geofenceRadius': 300.0,
        'qrCode': 'CWC_SITE002_GANGA',
        'riverName': 'Ganga',
        'state': 'Uttar Pradesh',
        'district': 'Varanasi',
        'isActive': 1
      },
      {
        'siteId': 'SITE003',
        'siteName': 'Narmada Dam Station',
        'latitude': 22.7196,
        'longitude': 75.8577,
        'geofenceRadius': 1000.0,
        'qrCode': 'CWC_SITE003_NARMADA',
        'riverName': 'Narmada',
        'state': 'Madhya Pradesh',
        'district': 'Indore',
        'isActive': 1
      }
    ];

    _webReadings = [];
    _webDataInitialized = true;
  }

  Future<void> _insertTestData(Database db) async {
    String now = DateTime.now().toIso8601String();
    
    // Insert test users
    await db.insert(usersTable, {
      'userId': 'CWC001',
      'username': 'CWC001',
      'password': 'password123',
      'name': 'John Doe',
      'email': 'john.doe@cwc.gov.in',
      'role': 'field_officer',
      'phoneNumber': '+91-9876543210',
      'designation': 'Field Officer',
      'organization': 'Central Water Commission',
      'assignedSiteIds': 'SITE001,SITE002,SITE004',
      'isActive': 1,
      'createdAt': now,
      'lastLoginAt': now
    });

    await db.insert(usersTable, {
      'userId': 'CWC002',
      'username': 'CWC002',
      'password': 'password456',
      'name': 'Jane Smith',
      'email': 'jane.smith@cwc.gov.in',
      'role': 'supervisor',
      'phoneNumber': '+91-9876543211',
      'designation': 'Senior Officer',
      'organization': 'Central Water Commission',
      'assignedSiteIds': 'SITE003,SITE005',
      'isActive': 1,
      'createdAt': now,
      'lastLoginAt': now
    });

    // Insert test monitoring sites
    await db.insert(sitesTable, {
      'siteId': 'SITE001',
      'siteName': 'Yamuna Bridge Station',
      'latitude': 28.6139,
      'longitude': 77.2090,
      'geofenceRadius': 500.0,
      'qrCode': 'CWC_SITE001_YAMUNA',
      'riverName': 'Yamuna',
      'state': 'Delhi',
      'district': 'New Delhi',
      'isActive': 1
    });

    await db.insert(sitesTable, {
      'siteId': 'SITE002',
      'siteName': 'Ganga Ghat Station',
      'latitude': 25.3176,
      'longitude': 82.9739,
      'geofenceRadius': 300.0,
      'qrCode': 'CWC_SITE002_GANGA',
      'riverName': 'Ganga',
      'state': 'Uttar Pradesh',
      'district': 'Varanasi',
      'isActive': 1
    });

    await db.insert(sitesTable, {
      'siteId': 'SITE003',
      'siteName': 'Narmada Dam Station',
      'latitude': 22.7196,
      'longitude': 75.8577,
      'geofenceRadius': 1000.0,
      'qrCode': 'CWC_SITE003_NARMADA',
      'riverName': 'Narmada',
      'state': 'Madhya Pradesh',
      'district': 'Indore',
      'isActive': 1
    });
    
    // Insert additional sites
    await _insertAdditionalSites(db);
  }
  
  Future<void> _insertAdditionalSites(Database db) async {
    // Additional monitoring sites
    await db.insert(sitesTable, {
      'siteId': 'SITE004',
      'siteName': 'Krishna River Station',
      'latitude': 16.5062,
      'longitude': 80.6480,
      'geofenceRadius': 400.0,
      'qrCode': 'CWC_SITE004_KRISHNA',
      'riverName': 'Krishna',
      'state': 'Andhra Pradesh',
      'district': 'Vijayawada',
      'isActive': 1
    });
    
    await db.insert(sitesTable, {
      'siteId': 'SITE005',
      'siteName': 'Godavari Bridge Station',
      'latitude': 16.7107,
      'longitude': 81.1077,
      'geofenceRadius': 600.0,
      'qrCode': 'CWC_SITE005_GODAVARI',
      'riverName': 'Godavari',
      'state': 'Andhra Pradesh',
      'district': 'Rajahmundry',
      'isActive': 1
    });
    
    await db.insert(sitesTable, {
      'siteId': 'SITE006',
      'siteName': 'Cauvery Delta Station',
      'latitude': 11.4916,
      'longitude': 79.7197,
      'geofenceRadius': 350.0,
      'qrCode': 'CWC_SITE006_CAUVERY',
      'riverName': 'Cauvery',
      'state': 'Tamil Nadu',
      'district': 'Thanjavur',
      'isActive': 1
    });
    
    await db.insert(sitesTable, {
      'siteId': 'SITE007',
      'siteName': 'Brahmaputra Station',
      'latitude': 26.1445,
      'longitude': 91.7362,
      'geofenceRadius': 800.0,
      'qrCode': 'CWC_SITE007_BRAHMAPUTRA',
      'riverName': 'Brahmaputra',
      'state': 'Assam',
      'district': 'Guwahati',
      'isActive': 1
    });
    
    await db.insert(sitesTable, {
      'siteId': 'SITE008',
      'siteName': 'Mahanadi Barrage Station',
      'latitude': 20.5937,
      'longitude': 78.9629,
      'geofenceRadius': 500.0,
      'qrCode': 'CWC_SITE008_MAHANADI',
      'riverName': 'Mahanadi',
      'state': 'Chhattisgarh',
      'district': 'Bilaspur',
      'isActive': 1
    });
  }

  // User operations
  Future<User?> authenticateUser(String userId, String password) async {
    if (kIsWeb) {
      // Use web mock data
      final maps = _webUsers.where((user) => 
        user['userId'] == userId && 
        user['password'] == password && 
        user['isActive'] == 1
      ).toList();
      
      if (maps.isEmpty) return null;
      return User.fromMap(maps.first);
    }
    
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      usersTable,
      where: 'userId = ? AND password = ? AND isActive = 1',
      whereArgs: [userId, password],
    );
    
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  Future<List<User>> getAllUsers() async {
    if (kIsWeb) {
      return List.generate(_webUsers.length, (i) => User.fromMap(_webUsers[i]));
    }
    
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(usersTable);
    return List.generate(maps.length, (i) => User.fromMap(maps[i]));
  }

  // Site operations
  Future<List<MonitoringSite>> getSitesForUser(String userId) async {
    if (kIsWeb) {
      final user = await getUserById(userId);
      if (user == null) return [];

      final List<String> siteIds = user.assignedSiteIds;
      if (siteIds.isEmpty) return [];

      final maps = _webSites.where((site) => 
        siteIds.contains(site['siteId']) && site['isActive'] == 1
      ).toList();
      
      return List.generate(maps.length, (i) => MonitoringSite.fromMap(maps[i]));
    }
    
    final db = await database;
    final user = await getUserById(userId);
    if (user == null) return [];

    final List<String> siteIds = user.assignedSiteIds;
    if (siteIds.isEmpty) return [];

    final placeholders = siteIds.map((_) => '?').join(',');
    final List<Map<String, dynamic>> maps = await db.query(
      sitesTable,
      where: 'siteId IN ($placeholders) AND isActive = 1',
      whereArgs: siteIds,
    );
    
    return List.generate(maps.length, (i) => MonitoringSite.fromMap(maps[i]));
  }

  Future<MonitoringSite?> getSiteById(String siteId) async {
    if (kIsWeb) {
      final maps = _webSites.where((site) => site['siteId'] == siteId).toList();
      if (maps.isEmpty) return null;
      return MonitoringSite.fromMap(maps.first);
    }
    
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      sitesTable,
      where: 'siteId = ?',
      whereArgs: [siteId],
    );
    
    if (maps.isEmpty) return null;
    return MonitoringSite.fromMap(maps.first);
  }

  Future<MonitoringSite?> getSiteByQrCode(String qrCode) async {
    if (kIsWeb) {
      final maps = _webSites.where((site) => 
        site['qrCode'] == qrCode && site['isActive'] == 1
      ).toList();
      if (maps.isEmpty) return null;
      return MonitoringSite.fromMap(maps.first);
    }
    
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      sitesTable,
      where: 'qrCode = ? AND isActive = 1',
      whereArgs: [qrCode],
    );
    
    if (maps.isEmpty) return null;
    return MonitoringSite.fromMap(maps.first);
  }

  Future<List<MonitoringSite>> getAllSites() async {
    if (kIsWeb) {
      return List.generate(_webSites.length, (i) => MonitoringSite.fromMap(_webSites[i]));
    }
    
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      sitesTable,
      where: 'isActive = 1',
      orderBy: 'siteName ASC',
    );
    return List.generate(maps.length, (i) => MonitoringSite.fromMap(maps[i]));
  }
  
  Future<User?> getUserById(String userId) async {
    if (kIsWeb) {
      final maps = _webUsers.where((user) => user['userId'] == userId).toList();
      if (maps.isEmpty) return null;
      return User.fromMap(maps.first);
    }
    
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      usersTable,
      where: 'userId = ?',
      whereArgs: [userId],
    );
    
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }
  
  Future<int> updateUserProfile(User user) async {
    if (kIsWeb) {
      int index = _webUsers.indexWhere((u) => u['userId'] == user.userId);
      if (index != -1) {
        _webUsers[index] = user.toMap();
        return 1;
      }
      return 0;
    }
    
    final db = await database;
    return await db.update(
      usersTable,
      user.toMap(),
      where: 'userId = ?',
      whereArgs: [user.userId],
    );
  }

  // Reading operations
  Future<int> insertReading(WaterReading reading) async {
    final db = await database;
    return await db.insert(readingsTable, reading.toMap());
  }

  Future<List<WaterReading>> getAllReadings() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      readingsTable,
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => WaterReading.fromMap(maps[i]));
  }

  Future<List<WaterReading>> getPendingSyncReadings() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      readingsTable,
      where: 'syncStatus = ?',
      whereArgs: ['pending'],
      orderBy: 'timestamp ASC',
    );
    return List.generate(maps.length, (i) => WaterReading.fromMap(maps[i]));
  }

  Future<List<WaterReading>> getReadingsForSite(String siteId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      readingsTable,
      where: 'siteId = ?',
      whereArgs: [siteId],
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => WaterReading.fromMap(maps[i]));
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $readingsTable WHERE syncStatus = ?',
      ['pending']
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getPendingSyncCountForSite(String siteId) async {
    if (kIsWeb) {
      return _webReadings.where((reading) => 
        reading['siteId'] == siteId && reading['syncStatus'] == 'pending'
      ).length;
    }
    
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $readingsTable WHERE siteId = ? AND syncStatus = ?',
      [siteId, 'pending']
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> updateReadingSyncStatus(String readingId, SyncStatus status, [String? errorMessage]) async {
    final db = await database;
    return await db.update(
      readingsTable,
      {
        'syncStatus': status.toString().split('.').last,
        'errorMessage': errorMessage,
      },
      where: 'readingId = ?',
      whereArgs: [readingId],
    );
  }

  // Cleanup and maintenance
  Future<void> deleteOldSyncedReadings({int daysToKeep = 30}) async {
    final db = await database;
    final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
    await db.delete(
      readingsTable,
      where: 'syncStatus = ? AND timestamp < ?',
      whereArgs: ['synced', cutoffDate.toIso8601String()],
    );
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }
}