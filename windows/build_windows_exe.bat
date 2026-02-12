@echo off
setlocal

cd /d %~dp0

where py >nul 2>nul
if errorlevel 1 (
  echo Python launcher 'py' not found. Install Python 3 first.
  exit /b 1
)

py -m pip install --upgrade pip
py -m pip install pyinstaller

py -m PyInstaller --noconfirm --clean --onefile --windowed --name TraySTLGenerator tray_generator_windows.py

echo.
echo Build complete.
echo EXE: %~dp0dist\TraySTLGenerator.exe
