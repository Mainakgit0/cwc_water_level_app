# Neon PostgreSQL Database Integration

This Flutter app has been successfully integrated with your Neon PostgreSQL database. The integration provides robust data synchronization between local SQLite storage and your remote PostgreSQL database.

## 🏗️ Architecture Overview

```
Flutter App
     │
     ├── DatabaseConnectionManager (Main Interface)
     │   ├── Local SQLite Database (Always Available)
     │   ├── Remote PostgreSQL Database (Neon)
     │   └── Data Sync Service (Bidirectional Sync)
     │
     └── Automatic Fallback & Error Handling
```

## 📁 Files Added/Modified

### Core Files
- `lib/config/database_config.dart` - Database configuration
- `lib/services/postgresql_service.dart` - PostgreSQL connection service
- `lib/services/data_sync_service.dart` - Data synchronization service
- `lib/services/database_connection_manager.dart` - Main database interface
- `lib/utils/database_test_util.dart` - Connection testing utilities

### Model Updates
- `lib/models/user.dart` - Added PostgreSQL row conversion
- `lib/models/monitoring_site.dart` - Added PostgreSQL row conversion  
- `lib/models/water_reading.dart` - Added PostgreSQL row conversion

### Examples & Documentation
- `lib/examples/database_usage_example.dart` - Usage examples
- `DATABASE_SETUP.md` - This documentation file

### Dependencies Added
- `postgres: ^2.6.2` - PostgreSQL client
- `crypto: ^3.0.3` - Cryptographic utilities

## 🔌 Connection Details

Your app is configured to connect to:
- **Host**: `ep-falling-haze-a1gi7c0u-pooler.ap-southeast-1.aws.neon.tech`
- **Database**: `neondb`
- **User**: `neondb_owner`
- **SSL**: Required (secure connection)
- **Region**: Asia Pacific Southeast (Singapore)

## 🚀 How It Works

### 1. Initialization
The database connection manager is initialized when the app starts:

```dart
// In main.dart
final dbManager = DatabaseConnectionManager.instance;
await dbManager.initialize();
```

### 2. Automatic Fallback
- **Primary**: Attempts PostgreSQL connection first
- **Fallback**: Uses local SQLite if remote fails
- **Transparent**: Your code doesn't need to handle fallback logic

### 3. Data Synchronization
- **Real-time**: Attempts immediate sync when inserting data
- **Background**: Auto-syncs every 30 minutes
- **Manual**: Trigger sync anytime via `syncNow()`
- **Bidirectional**: Local ↔ Remote synchronization

## 💡 Usage Examples

### Basic Database Operations

```dart
final dbManager = DatabaseConnectionManager.instance;

// User authentication (tries remote first, falls back to local)
final user = await dbManager.authenticateUser('CWC001', 'password123');

// Get monitoring sites for user
final sites = await dbManager.getSitesForUser('CWC001');

// Insert water reading (local first, sync to remote)
final reading = WaterReading(/* ... */);
await dbManager.insertReading(reading);

// Get readings for a site
final readings = await dbManager.getReadingsForSite('SITE001');
```

### Sync Management

```dart
// Check sync status
final stats = await dbManager.getSyncStats();
print('Pending readings: ${stats['pendingReadings']}');

// Manual sync
final success = await dbManager.syncNow();

// Set up sync callbacks
dbManager.setSyncStatusCallback((status, message) {
  print('Sync: $status - $message');
});
```

### Connection Testing

```dart
// Quick connection test
final isWorking = await DatabaseTestUtil.quickConnectionTest();

// Detailed connection test
await DatabaseTestUtil.printConnectionTestResults();

// Check connection status
final status = await dbManager.getConnectionStatus();
```

## 🔄 Data Flow

### Insert Operation
1. Data inserted to local SQLite immediately
2. Attempt immediate sync to PostgreSQL if connected
3. If sync fails, data marked as "pending"
4. Background sync retries pending data automatically

### Read Operation  
1. Try PostgreSQL first (if connected and `useRemoteFirst` is true)
2. Fall back to local SQLite if remote fails
3. Cache remote data locally for offline access

### Sync Process
1. Check internet connectivity
2. Connect to PostgreSQL
3. Upload pending local changes
4. Download remote updates (if configured)
5. Update sync status and timestamps

## 🛠️ Configuration

### Environment Variables
The connection details are currently hardcoded in `database_config.dart`. For production, consider using environment variables:

```dart
// Example environment-based configuration
static String get host => Platform.environment['NEON_HOST'] ?? 'your-default-host';
static String get password => Platform.environment['NEON_PASSWORD'] ?? 'your-password';
```

### Sync Settings
Adjust sync behavior in your app initialization:

```dart
// Custom sync interval (default: 30 minutes)
dbManager.startAutoSync(interval: Duration(minutes: 15));

// Manual sync only
dbManager.stopAutoSync();
```

## 📊 Database Schema

The PostgreSQL database mirrors your SQLite schema:

### Users Table
```sql
CREATE TABLE users (
  userId VARCHAR(50) PRIMARY KEY,
  username VARCHAR(100) NOT NULL,
  password VARCHAR(255) NOT NULL,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(100) NOT NULL,
  role VARCHAR(50) DEFAULT 'field_officer',
  -- ... other fields
);
```

### Monitoring Sites Table
```sql
CREATE TABLE monitoring_sites (
  siteId VARCHAR(50) PRIMARY KEY,
  siteName VARCHAR(200) NOT NULL,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  -- ... other fields
);
```

### Water Readings Table
```sql
CREATE TABLE water_readings (
  readingId VARCHAR(50) PRIMARY KEY,
  siteId VARCHAR(50) NOT NULL,
  userId VARCHAR(50) NOT NULL,
  timestamp TIMESTAMP NOT NULL,
  waterLevelValue DOUBLE PRECISION NOT NULL,
  -- ... other fields
);
```

## 🔧 Troubleshooting

### Connection Issues
```dart
// Test specific connection
final testResults = await DatabaseTestUtil.testAllConnections();

// Force reconnection
final reconnected = await dbManager.reconnectRemote();
```

### Sync Problems
```dart
// Check pending items
final pendingCount = await dbManager.getPendingSyncCount();

// Get detailed sync stats
final stats = await dbManager.getSyncStats();
print('Error: ${stats['error']}');

// Force full sync
final success = await dbManager.performFullSync();
```

### Debug Information
Enable debug mode to see detailed logs:

```dart
// In main.dart
if (kDebugMode) {
  await DatabaseTestUtil.printConnectionTestResults();
}
```

## 🎯 Best Practices

1. **Always initialize early**: Call `dbManager.initialize()` in `main()`
2. **Handle offline gracefully**: The fallback system handles this automatically
3. **Monitor sync status**: Set up callbacks to track sync progress
4. **Test connections regularly**: Use the provided test utilities
5. **Clean up resources**: Call `dbManager.dispose()` when appropriate

## 🔒 Security Considerations

1. **SSL Encryption**: All connections use SSL/TLS encryption
2. **Connection Pooling**: Limited concurrent connections to prevent abuse
3. **Timeout Handling**: Connections timeout after 30 seconds to prevent hanging
4. **Credential Management**: Consider using secure storage for production

## 📱 Platform Support

- ✅ **Android**: Full support
- ✅ **iOS**: Full support  
- ✅ **Web**: Local fallback only (PostgreSQL connections may have CORS limitations)
- ✅ **Windows/macOS/Linux**: Full support

## 🔄 Migration from SQLite-only

Your existing code should work with minimal changes:

```dart
// Before (direct SQLite access)
final user = await DatabaseHelper.instance.authenticateUser(userId, password);

// After (with PostgreSQL integration)
final user = await DatabaseConnectionManager.instance.authenticateUser(userId, password);
```

## 🆘 Support & Resources

- **Neon Documentation**: https://neon.tech/docs
- **PostgreSQL Dart Package**: https://pub.dev/packages/postgres
- **Connection String Format**: `postgresql://user:password@host:port/database`

## 🎉 Next Steps

1. **Test the connection**: Run the example screen to verify everything works
2. **Update existing screens**: Replace direct `DatabaseHelper` calls with `DatabaseConnectionManager`
3. **Monitor sync performance**: Set up callbacks and monitoring
4. **Deploy with confidence**: Your app now has robust offline/online data management!

---

Your Flutter app is now ready to work seamlessly with both local SQLite and remote Neon PostgreSQL databases! 🚀