@echo off
echo ========================================
echo Configure Flutter for E:\Android\sdk
echo ========================================
echo.

:: Check if Flutter is installed
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Flutter is not installed or not in PATH
    echo.
    echo Please install Flutter first:
    echo 1. Download from: https://docs.flutter.dev/get-started/install/windows
    echo 2. Extract to C:\flutter
    echo 3. Add C:\flutter\bin to PATH
    echo 4. Restart this script
    echo.
    pause
    exit /b 1
)

echo ✅ Flutter is installed:
flutter --version
echo.

:: Set Android SDK location
echo Setting Android SDK location to E:\Android\sdk...
flutter config --android-sdk "E:\Android\sdk"

:: Set environment variables
echo Setting environment variables...
setx ANDROID_SDK_ROOT "E:\Android\sdk" >nul 2>&1
setx ANDROID_HOME "E:\Android\sdk" >nul 2>&1

echo.
echo Current Flutter configuration:
flutter config

echo.
echo ========================================
echo Flutter Doctor Status
echo ========================================
flutter doctor

echo.
echo ========================================
echo Configuration Summary
echo ========================================
echo.
echo ✅ Flutter SDK location configured
echo ✅ Android SDK path set to: E:\Android\sdk
echo ✅ Environment variables set
echo.

if exist "E:\Android\sdk\platform-tools\adb.exe" (
    echo ✅ Android SDK platform-tools found
) else (
    echo ❌ Android SDK platform-tools not found
    echo    Please download Android SDK components via Android Studio
)

if exist "E:\Android\sdk\cmdline-tools\latest\bin\sdkmanager.bat" (
    echo ✅ Android SDK command-line tools found
) else (
    echo ❌ Android SDK command-line tools not found
    echo    Please install via Android Studio SDK Manager
)

echo.
echo ========================================
echo Next Steps
echo ========================================
echo.

if not exist "E:\Android\sdk\platform-tools\adb.exe" (
    echo 1. Run: launch_android_studio.bat
    echo 2. In Android Studio: File → Settings → Android SDK
    echo 3. Set SDK location to: E:\Android\sdk
    echo 4. Download required SDK components
    echo 5. Run this script again to verify
) else (
    echo 1. Run: flutter doctor --android-licenses
    echo 2. Connect Android device or start emulator
    echo 3. Run: flutter devices
    echo 4. Run: test_app.bat to test your CWC Water Level App
)

echo.
pause