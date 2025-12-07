import 'dart:io';

class DatabaseConfig {
  // Neon PostgreSQL Configuration
  static const String host = 'ep-falling-haze-a1gi7c0u-pooler.ap-southeast-1.aws.neon.tech';
  static const int port = 5432;
  static const String database = 'neondb';
  static const String username = 'neondb_owner';
  static const String password = 'npg_gn0HJmQbt3lT';
  
  // SSL Configuration for Neon
  static const bool useSSL = true;
  static const String sslMode = 'require';
  
  // Connection timeout settings (increased for mobile)
  static const Duration connectionTimeout = Duration(seconds: 60);
  static const Duration queryTimeout = Duration(seconds: 120);
  
  // Connection pool settings
  static const int maxConnections = 10;
  static const int minConnections = 2;
  
  // Table names - matching Neon PostgreSQL schema
  static const String usersTable = 'users';
  static const String sitesTable = 'sites';
  static const String readingsTable = 'readings';
  
  // Get connection URI
  static String get connectionUri {
    return 'postgresql://$username:$password@$host:$port/$database?sslmode=$sslMode';
  }
  
  // Get connection settings map
  static Map<String, dynamic> get connectionSettings {
    return {
      'host': host,
      'port': port,
      'database': database,
      'username': username,
      'password': password,
      'useSSL': useSSL,
      'sslMode': sslMode,
      'connectionTimeout': connectionTimeout,
      'queryTimeout': queryTimeout,
    };
  }
  
  // Environment-specific settings
  static bool get isDevelopment => !Platform.environment.containsKey('FLUTTER_APP_FLAVOR') || 
                                  Platform.environment['FLUTTER_APP_FLAVOR'] == 'development';
  
  // Retry configuration
  static const int maxRetryAttempts = 3;
  static const Duration retryDelay = Duration(seconds: 2);
}