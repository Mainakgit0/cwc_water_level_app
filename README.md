# CWC Water Level Recording App

A modern, offline-first Android application for Central Water Commission (CWC) field personnel to record and monitor river water levels. Built with Flutter, this app ensures reliable data collection even in remote locations with poor or no internet connectivity.

## 🎯 Project Objective

Build a robust mobile application that empowers CWC field personnel to:
- Record water level readings with mandatory location verification
- Capture and analyze gauge photos with OCR technology
- Maintain full offline functionality for remote field work
- Automatically sync data when connectivity is available
- Allow public submissions for community engagement

## 📱 Key Features

### 🔒 Secure Authentication
- Field personnel login with CWC credentials
- Session management with automatic timeout
- Public submission access for community users

### 📍 Location Verification (Dual Method)
- **GPS Geofencing**: Validates user is within site radius
- **QR Code Scanning**: Scans site-specific QR codes
- At least one method required for each reading

### 📸 Advanced Photo Capture
- Direct camera integration (no gallery uploads)
- OCR text recognition for automatic reading detection
- Flash control for low-light conditions
- Local photo storage and management

### 🛜 Offline-First Architecture
- 100% functional without internet connection
- Local SQLite database for all data storage
- Background sync when connectivity returns
- Handles 60+ full reading records

### 🔄 Intelligent Sync System
- Automatic background synchronization
- Resilient upload with retry mechanisms
- Progress tracking and error handling
- Data integrity guarantees

## 🏗️ Architecture Overview

```
├── lib/
│   ├── main.dart                 # App entry point
│   ├── models/                   # Data models
│   │   ├── user.dart
│   │   ├── monitoring_site.dart
│   │   └── water_reading.dart
│   ├── screens/                  # UI screens
│   │   ├── login_screen.dart
│   │   ├── home_screen.dart
│   │   ├── new_reading_screen.dart
│   │   └── public_submission_screen.dart
│   ├── services/                 # Business logic
│   │   ├── auth_service.dart
│   │   ├── location_service.dart
│   │   ├── camera_service.dart
│   │   ├── qr_service.dart
│   │   └── sync_service.dart
│   ├── database/                 # Data persistence
│   │   └── database_helper.dart
│   └── widgets/                  # Reusable components
├── android/                      # Android-specific files
├── assets/                       # App assets
└── README.md
```

## 🛠️ Technical Stack

- **Framework**: Flutter 3.0+
- **Language**: Dart
- **Database**: SQLite (sqflite)
- **State Management**: Provider
- **Location**: Geolocator
- **Camera**: Flutter Camera Plugin
- **OCR**: Google ML Kit Text Recognition
- **QR Scanning**: QR Code Scanner
- **Background Tasks**: WorkManager
- **HTTP**: Dart HTTP Client

## 📋 Prerequisites

Before building and running the app, ensure you have:

1. **Flutter SDK** (3.0 or higher)
   ```bash
   flutter --version
   ```

2. **Android Studio** with Android SDK
3. **Physical Android device** or emulator
4. **Git** for version control

## ⚙️ Installation & Setup

### 1. Clone the Repository
```bash
git clone <repository-url>
cd cwc_water_level_app
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Generate Code (if needed)
```bash
flutter packages pub run build_runner build
```

### 4. Configure Android Permissions
The app requires several permissions defined in `android/app/src/main/AndroidManifest.xml`:
- Camera access
- Location services (Fine & Coarse)
- Internet connectivity
- External storage
- Background processing

### 5. Run the Application
```bash
# Check connected devices
flutter devices

# Run on connected device
flutter run

# Build APK for distribution
flutter build apk --release
```

## 🔑 Demo Credentials

For testing purposes, use these pre-configured accounts:

**User 1:**
- User ID: `CWC001`
- Password: `password123`
- Assigned Sites: Yamuna Bridge, Ganga Ghat

**User 2:**
- User ID: `CWC002`
- Password: `password456`
- Assigned Sites: Narmada Dam

## 📱 App Screens & Flow

### 1. Authentication Screen
- **Login Form**: CWC personnel authentication
- **Public Access**: One-tap public submission
- **Demo Info**: Test credentials display

### 2. Home Screen (Site List)
- **Assigned Sites**: List of user's monitoring locations
- **Distance Display**: Real-time distance calculation
- **Sync Status**: Pending upload indicators
- **Quick Actions**: Start new reading, refresh data

### 3. New Reading Capture (Multi-Step)
- **Step 1**: Location validation (GPS or QR)
- **Step 2**: Photo capture with OCR processing
- **Step 3**: Water level confirmation and save

### 4. Public Submission
- **Camera Interface**: Direct photo capture
- **Location Tracking**: Automatic GPS coordinates
- **Thank You**: Confirmation and auto-return

## 🗃️ Database Schema

### Users Table
- `userId` (Primary Key)
- `password`, `name`, `department`
- `assignedSiteIds` (comma-separated)

### Monitoring Sites Table
- `siteId` (Primary Key)
- `siteName`, `riverName`, `state`, `district`
- `latitude`, `longitude`, `geofenceRadius`
- `qrCode` (site-specific identifier)

### Water Readings Table
- `readingId` (UUID Primary Key)
- `siteId`, `userId`, `timestamp`
- `latitude`, `longitude`, `waterLevelValue`
- `photoFileName`, `validationMethod`
- `syncStatus` (pending/synced/failed)

## 🔄 Data Synchronization

### Offline-First Design
1. **Local Storage**: All data saved to SQLite first
2. **Queue Management**: Failed uploads queued for retry
3. **Background Sync**: Automatic hourly synchronization
4. **Conflict Resolution**: Timestamp-based conflict handling

### Sync Process
1. Check internet connectivity
2. Upload photos to server storage
3. Submit reading data with photo URLs
4. Update local sync status
5. Clean up old synced records

## 🔒 Security Features

- **Session Management**: 24-hour automatic timeout
- **Data Validation**: Input sanitization and validation
- **Permission Handling**: Runtime permission requests
- **Secure Storage**: Local database encryption options

## 🧪 Testing Guidelines

### Unit Testing
```bash
flutter test
```

### Integration Testing
```bash
flutter drive --target=test_driver/app.dart
```

### Manual Testing Scenarios
1. **Offline Mode**: Disable internet, test full workflow
2. **Permission Denied**: Test graceful permission handling  
3. **Low Storage**: Test with limited device storage
4. **Connectivity Changes**: Test sync during network transitions

## 🚀 Deployment

### Building Release APK
```bash
flutter build apk --release --target-platform android-arm64
```

### Building App Bundle (for Play Store)
```bash
flutter build appbundle --release
```

### Key Signing
Configure proper signing keys in `android/app/build.gradle` for production builds.

## 📊 Performance Considerations

- **Database Optimization**: Indexed queries for fast site lookup
- **Image Management**: Compressed JPEG storage
- **Memory Usage**: Efficient camera preview handling
- **Battery Optimization**: Background task constraints
- **Storage Management**: Automatic cleanup of old data

## 🐛 Known Limitations & Future Enhancements

### Current Limitations
- Basic OCR implementation (production needs advanced ML models)
- Placeholder server endpoints (need real CWC API integration)
- Limited error recovery options
- Basic QR code format validation

### Planned Enhancements
- **Advanced OCR**: Custom ML model for gauge recognition
- **Offline Maps**: Site location visualization
- **Data Analytics**: Local reading trend analysis  
- **Multi-language Support**: Regional language options
- **Voice Commands**: Hands-free operation capability

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 📞 Support

For technical support or questions:
- **Email**: support@cwc.gov.in
- **Phone**: +91-11-XXXXXXXX
- **Documentation**: Internal CWC Development Portal

## 🙏 Acknowledgments

- Central Water Commission for project requirements
- Flutter team for the excellent framework
- Google ML Kit for OCR capabilities
- All field personnel who provided invaluable feedback

---

**Built with ❤️ for Central Water Commission Field Operations**