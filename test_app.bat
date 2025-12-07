@echo off
echo ========================================
echo CWC Water Level App - Testing
echo ========================================
echo.

echo Step 1: Installing dependencies...
flutter pub get
if %errorlevel% neq 0 (
    echo ERROR: Failed to install dependencies
    pause
    exit /b 1
)

echo.
echo Step 2: Running Flutter analyze...
flutter analyze
if %errorlevel% neq 0 (
    echo WARNING: Code analysis found issues
    echo The app may still run, but consider fixing these issues.
    echo.
)

echo.
echo Step 3: Checking available devices...
flutter devices

echo.
echo ========================================
echo Demo Credentials for Testing:
echo ========================================
echo User 1:
echo   User ID: CWC001
echo   Password: password123
echo   Sites: Yamuna Bridge, Ganga Ghat
echo.
echo User 2:
echo   User ID: CWC002  
echo   Password: password456
echo   Sites: Narmada Dam
echo ========================================
echo.

echo Ready to launch the app!
echo Make sure you have an Android device connected or emulator running.
echo.
set /p choice="Launch the app now? (y/n): "
if /i "%choice%"=="y" (
    echo.
    echo Launching CWC Water Level App...
    flutter run
) else (
    echo.
    echo To launch later, run: flutter run
    echo.
)

pause