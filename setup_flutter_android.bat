@echo off
echo ========================================
echo Flutter + Android SDK Setup Script
echo ========================================
echo.

:: Check if Flutter is already installed
flutter --version >nul 2>&1
if %errorlevel%==0 (
    echo ✓ Flutter is already installed
    flutter --version
    echo.
) else (
    echo ✗ Flutter is not installed or not in PATH
    echo.
    echo Please follow these steps to install Flutter:
    echo 1. Download Flutter SDK from: https://docs.flutter.dev/get-started/install/windows
    echo 2. Extract to C:\flutter (recommended)
    echo 3. Add C:\flutter\bin to your system PATH
    echo 4. Restart this script
    echo.
    pause
    exit /b 1
)

:: Set Android SDK path to E:\Android\sdk (we'll create this)
set ANDROID_SDK_ROOT=E:\Android\sdk
echo Setting ANDROID_SDK_ROOT to: %ANDROID_SDK_ROOT%

:: Create Android SDK directory if it doesn't exist
if not exist "E:\Android" mkdir "E:\Android"
if not exist "%ANDROID_SDK_ROOT%" mkdir "%ANDROID_SDK_ROOT%"

:: Configure Flutter to use our Android SDK location
echo.
echo Configuring Flutter to use Android SDK at: %ANDROID_SDK_ROOT%
flutter config --android-sdk "%ANDROID_SDK_ROOT%"

:: Set environment variables for current session
setx ANDROID_SDK_ROOT "%ANDROID_SDK_ROOT%" >nul
setx ANDROID_HOME "%ANDROID_SDK_ROOT%" >nul

echo.
echo ========================================
echo Android SDK Setup Instructions
echo ========================================
echo.
echo Since Android SDK is not found, you have two options:
echo.
echo OPTION 1 - Download SDK via Android Studio:
echo 1. Open Android Studio
echo 2. Go to File → Settings → Appearance & Behavior → System Settings → Android SDK
echo 3. Set SDK location to: E:\Android\sdk
echo 4. Download at least one Android API (API 33 recommended)
echo 5. Download Android SDK Command-line Tools
echo.
echo OPTION 2 - Download SDK directly:
echo 1. Download command line tools from: https://developer.android.com/studio#command-tools
echo 2. Extract to: E:\Android\sdk\cmdline-tools\latest
echo 3. Run: sdkmanager "platform-tools" "platforms;android-33" "build-tools;33.0.0"
echo.

:: Check if cmdline-tools exist
if exist "%ANDROID_SDK_ROOT%\cmdline-tools\latest\bin\sdkmanager.bat" (
    echo ✓ Android SDK command-line tools found
    echo.
    echo Installing essential Android SDK components...
    "%ANDROID_SDK_ROOT%\cmdline-tools\latest\bin\sdkmanager.bat" "platform-tools" "platforms;android-33" "build-tools;33.0.0" "emulator"
) else (
    echo ✗ Android SDK command-line tools not found
    echo Please install them using one of the options above
)

echo.
echo ========================================
echo Environment Configuration
echo ========================================

:: Create flutter configuration script
echo Creating Flutter environment configuration...
echo.

(
echo @echo off
echo :: Flutter and Android SDK Environment Configuration
echo set ANDROID_SDK_ROOT=E:\Android\sdk
echo set ANDROID_HOME=E:\Android\sdk
echo set PATH=%%PATH%%;%%ANDROID_SDK_ROOT%%\platform-tools
echo set PATH=%%PATH%%;%%ANDROID_SDK_ROOT%%\cmdline-tools\latest\bin
echo set PATH=%%PATH%%;%%ANDROID_SDK_ROOT%%\emulator
echo.
echo :: Verify configuration
echo echo Android SDK Root: %%ANDROID_SDK_ROOT%%
echo echo Platform Tools: %%ANDROID_SDK_ROOT%%\platform-tools
echo echo.
echo flutter doctor
) > flutter_env.bat

echo ✓ Created flutter_env.bat for environment setup
echo.

echo ========================================
echo Next Steps
echo ========================================
echo.
echo 1. Install Android SDK using one of the options above
echo 2. Run: flutter_env.bat (to set environment variables)
echo 3. Run: flutter doctor (to verify setup)
echo 4. Run: flutter doctor --android-licenses (accept licenses)
echo 5. Run: test_app.bat (to test the CWC Water Level App)
echo.

:: Run flutter doctor to show current status
echo Current Flutter Doctor Status:
echo ========================================
flutter doctor
echo.

echo Setup script completed!
echo Run flutter_env.bat after installing Android SDK
pause