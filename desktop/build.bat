@echo off
echo ========================================
echo  Building Remote Screenshot Sync .exe
echo ========================================
echo.

:: Install dependencies
echo Installing dependencies...
pip install -r requirements.txt
pip install pyinstaller

echo.
echo Building executable...
pyinstaller screenshot_sync.spec --clean

echo.
echo ========================================
if exist "dist\ScreenshotSync.exe" (
    echo  Build successful!
    echo  Output: dist\ScreenshotSync.exe
) else (
    echo  Build failed! Check the output above.
)
echo ========================================
pause
