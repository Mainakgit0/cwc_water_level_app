# 🧪 CWC Water Level App - Testing Guide

## 📋 Prerequisites

Before testing the app, ensure you have:

1. **Flutter SDK installed** (3.0+)
2. **Android Studio** with Android SDK
3. **Android device** connected via USB OR **Android emulator** running
4. **USB Debugging enabled** on your Android device

## 🚀 Quick Start Testing

### Method 1: Using Test Scripts (Recommended)

1. **Run the verification script:**
   ```bash
   verify_flutter.bat
   ```
   This will check if Flutter is properly installed.

2. **Run the testing script:**
   ```bash
   test_app.bat
   ```
   This will install dependencies and launch the app.

### Method 2: Manual Commands

```bash
# Install dependencies
flutter pub get

# Check for issues
flutter analyze

# Run the app
flutter run
```

## 📱 App Testing Scenarios

### 🔐 Scenario 1: Login Testing

**Test Cases:**
1. **Valid Login:**
   - User ID: `CWC001`
   - Password: `password123`
   - Expected: Navigate to Home screen with 2 assigned sites

2. **Invalid Credentials:**
   - Try wrong User ID or Password
   - Expected: Show error message

3. **Empty Fields:**
   - Leave fields blank and tap Login
   - Expected: Show validation errors

4. **Public Submission:**
   - Tap "Public Submission" button
   - Expected: Navigate to camera screen

### 🏠 Scenario 2: Home Screen Testing

**What you should see:**
- Header showing "Monitoring Sites"
- User menu with logout option
- Summary card showing assigned sites count
- List of monitoring sites with:
  - Site name and location
  - Distance from current location (if location enabled)
  - Sync status (pending/synced)
- Floating action button (+) to start new reading

**Test Cases:**
1. **Refresh Data:**
   - Pull down to refresh or tap refresh icon
   - Expected: Data reloads

2. **Site Selection:**
   - Tap on a site from the list
   - Expected: Navigate to New Reading screen

3. **Floating Action Button:**
   - Tap the (+) button
   - Expected: Show site selection dialog

### 📊 Scenario 3: New Reading Screen Testing

**What you should see:**
- Site information card at top
- Three-step process:
  1. Location verification (GPS + QR options)
  2. Photo capture
  3. Water level input

**Test Cases:**
1. **Location Validation:**
   - Tap "Verify with Geofence" → Show placeholder dialog
   - Tap "Scan QR Code" → Show placeholder dialog
   - One method must be successful to proceed

2. **Photo Capture:**
   - Available only after location validation
   - Tap "Take Live Photo" → Show placeholder dialog
   - Should show photo preview after capture

3. **Water Level Entry:**
   - Available only after photo capture
   - Enter numeric value (e.g., 2.45)
   - Tap "Save Reading" when all steps complete

### 📷 Scenario 4: Public Submission Testing

**What you should see:**
- Black camera interface
- Instructions overlay at top
- Capture button at bottom center
- Cancel and flash toggle buttons

**Test Cases:**
1. **Camera Interface:**
   - Camera preview should be visible (if permissions granted)
   - Flash toggle should work

2. **Photo Capture:**
   - Tap large capture button
   - Expected: Show success screen, auto-return after 3 seconds

3. **Permission Handling:**
   - If camera/location denied, should show error with retry option

## 🔧 Troubleshooting

### Common Issues & Solutions

1. **"Flutter not recognized" Error:**
   - Install Flutter SDK
   - Add Flutter to system PATH
   - Restart terminal/command prompt

2. **"No devices found" Error:**
   - Connect Android device via USB
   - Enable USB debugging
   - Or start Android emulator in Android Studio

3. **"Permission denied" Errors:**
   - Grant camera and location permissions when prompted
   - Check app permissions in device settings

4. **App crashes on startup:**
   - Check Flutter doctor: `flutter doctor`
   - Ensure minimum SDK requirements are met
   - Try on different device/emulator

### Performance Testing

1. **Offline Mode:**
   - Turn off WiFi and mobile data
   - App should still function completely
   - All reading data should save locally

2. **Background Sync:**
   - Create readings while offline
   - Turn internet back on
   - Check if data syncs automatically

3. **Storage Testing:**
   - Take multiple photos
   - Check local storage usage
   - Verify photos are saved correctly

## 📊 Expected Test Results

### ✅ Success Indicators
- App launches without crashes
- All screens navigate properly
- Demo credentials work correctly
- Offline functionality preserved
- Error messages are user-friendly
- UI is responsive and professional

### ❌ Potential Issues (Known Limitations)
- OCR might show placeholder results
- Camera might need real device (not emulator)
- Some features are placeholders for demo purposes
- Server sync uses placeholder endpoints

## 📱 Testing on Different Devices

### Recommended Test Devices:
1. **Android 8.0+ (API 26+)** - Minimum requirement
2. **Android 10.0+ (API 29+)** - Recommended
3. **Various screen sizes** - Test responsiveness

### Emulator Setup:
```bash
# Create and start emulator (if using Android Studio)
# Or use existing emulator from Android Studio
```

## 📋 Test Checklist

- [ ] App installs successfully
- [ ] Login screen appears correctly
- [ ] Valid credentials work
- [ ] Invalid credentials show errors
- [ ] Public submission opens camera
- [ ] Home screen shows assigned sites
- [ ] Site details are accurate
- [ ] New reading flow works
- [ ] All navigation functions
- [ ] App works offline
- [ ] Permissions are requested properly
- [ ] No crashes during normal use

## 🐛 Reporting Issues

If you encounter any issues during testing:

1. **Note the exact steps** to reproduce
2. **Screenshot the error** if possible
3. **Check device/OS version** compatibility
4. **Verify Flutter installation** with `flutter doctor`
5. **Check console output** for error messages

## 🎯 Production Readiness

For production deployment, ensure:
- [ ] Real server endpoints configured
- [ ] Production database setup
- [ ] App signing configured
- [ ] Real CWC branding assets added
- [ ] Advanced OCR model integrated
- [ ] Comprehensive testing completed

---

**Happy Testing! 🚀**

The CWC Water Level App is designed to work seamlessly in field conditions. This testing guide will help you verify all core functionality before deployment.