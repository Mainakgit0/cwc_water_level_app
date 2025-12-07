# 🚀 Flutter Setup Guide for E:\Android Studio

## 📍 Current Situation
- Android Studio is installed at: `E:\Android Studio`
- Need to configure Flutter to use Android SDK on E: drive
- Need to set up proper paths and environment variables

## ⚡ Quick Setup Steps

### Step 1: Install Flutter SDK

1. **Download Flutter:**
   ```
   https://docs.flutter.dev/get-started/install/windows
   ```

2. **Extract to recommended location:**
   ```
   C:\flutter\
   ```
   (Or if you prefer E: drive: `E:\flutter\`)

3. **Add to System PATH:**
   ```
   C:\flutter\bin
   ```

### Step 2: Create Android SDK Directory

1. **Create SDK folder on E: drive:**
   ```
   E:\Android\sdk\
   ```

2. **This will be separate from Android Studio installation**

### Step 3: Configure Android SDK via Android Studio

1. **Open Android Studio** (from `E:\Android Studio\bin\studio64.exe`)

2. **Configure SDK Location:**
   - Go to: `File → Settings`
   - Navigate to: `Appearance & Behavior → System Settings → Android SDK`
   - Set SDK Location to: `E:\Android\sdk`

3. **Download Required Components:**
   - ✅ Android SDK Platform-Tools
   - ✅ Android SDK Command-line Tools
   - ✅ Android API 33 (or latest)
   - ✅ Android SDK Build-Tools

### Step 4: Set Environment Variables

```batch
# Set these environment variables:
ANDROID_SDK_ROOT=E:\Android\sdk
ANDROID_HOME=E:\Android\sdk

# Add to PATH:
E:\Android\sdk\platform-tools
E:\Android\sdk\cmdline-tools\latest\bin
```

### Step 5: Configure Flutter

```batch
# Run this command to configure Flutter:
flutter config --android-sdk E:\Android\sdk
```

## 🛠️ Automated Setup

**Option 1: Use our setup script**
```batch
# Double-click this file:
setup_flutter_android.bat
```

**Option 2: Manual commands**
```batch
# After Flutter is installed:
flutter config --android-sdk E:\Android\sdk
flutter doctor --android-licenses
flutter doctor
```

## ✅ Verification Steps

1. **Check Flutter configuration:**
   ```batch
   flutter doctor
   ```

2. **Expected output:**
   ```
   ✓ Flutter (Channel stable)
   ✓ Android toolchain - develop for Android devices
   ✓ Chrome - develop for the web
   ✓ Android Studio (version 2023.x)
   ✓ Connected device (1 available)
   ```

3. **Check SDK location:**
   ```batch
   flutter config
   ```
   Should show: `android-sdk = E:\Android\sdk`

## 🎯 Directory Structure After Setup

```
E:\
├── Android Studio\          (Android Studio installation)
├── Android\
│   └── sdk\                 (Android SDK)
│       ├── platform-tools\
│       ├── cmdline-tools\
│       ├── platforms\
│       ├── build-tools\
│       └── emulator\
└── water level proj\
    └── cwc_water_level_app\ (Your Flutter app)
```

## 🔧 Troubleshooting

### "Flutter not recognized"
```batch
# Add Flutter to PATH:
C:\flutter\bin
# Then restart command prompt
```

### "Android SDK not found"
```batch
# Set environment variables:
set ANDROID_SDK_ROOT=E:\Android\sdk
set ANDROID_HOME=E:\Android\sdk

# Or run:
flutter config --android-sdk E:\Android\sdk
```

### "License not accepted"
```batch
flutter doctor --android-licenses
# Press 'y' for all licenses
```

### "No connected devices"
```batch
# Connect Android phone via USB with USB debugging enabled
# Or start Android emulator from Android Studio
```

## 🚀 Test Your Setup

After completing setup:

```batch
# Navigate to your app directory:
cd "E:\water level proj\cwc_water_level_app"

# Run the setup verification:
flutter doctor

# Test the app:
flutter run
```

## 📱 Quick Test Commands

```batch
# Check Flutter installation
flutter --version

# Check Android SDK configuration
flutter config

# Check overall setup
flutter doctor -v

# Accept Android licenses
flutter doctor --android-licenses

# Run your CWC app
flutter run
```

## 💡 Pro Tips

1. **Use Android Studio for SDK management** - it's the easiest way
2. **Keep SDK on same drive as projects** - faster builds
3. **Accept all Android licenses** - prevents build issues
4. **Use USB debugging** - more reliable than emulator for testing

---

**Next Steps:** Run `setup_flutter_android.bat` to automate this process!