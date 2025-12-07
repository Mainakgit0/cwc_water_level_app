@echo off
echo ========================================
echo CWC Water Level App - Flutter Setup
echo ========================================
echo.

echo Checking Flutter installation...
flutter --version
if %errorlevel% neq 0 (
    echo.
    echo ERROR: Flutter is not installed or not in PATH
    echo.
    echo Please install Flutter from: https://docs.flutter.dev/get-started/install/windows
    echo Then add Flutter to your system PATH and run this script again.
    pause
    exit /b 1
)

echo.
echo Checking Flutter doctor...
flutter doctor
echo.

echo Checking connected devices...
flutter devices
echo.

echo ========================================
echo Setup verification complete!
echo ========================================
echo.
echo If you see any issues above, please resolve them before running the app.
echo Otherwise, you can now run: flutter run
echo.
pause