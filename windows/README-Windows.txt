Tray STL Generator for Windows (.exe build)

Files:
- tray_generator_windows.py
- build_windows_exe.bat

Build on a Windows machine:
1. Install Python 3 (from python.org).
2. Double-click build_windows_exe.bat
3. The executable will be created at:
   windows\dist\TraySTLGenerator.exe

Runtime requirements for end users:
- OpenSCAD installed (default paths are auto-detected), or set OPENSCAD_BIN env var.

Notes:
- This app is self-contained except OpenSCAD itself.
- Features match the Mac app: text, system font, letter height, side wall height,
  wall thickness, output folder picker.
