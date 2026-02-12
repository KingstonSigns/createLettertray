# createLettertray

`createLettertray` is a Kingston Signs / Kingston Automation tool for generating CNC-ready tray letter STL files from text.

The app workflow supports text entry, system font selection, letter height (mm), side wall height (mm), wall thickness (mm), output-folder selection, and one-click STL generation through OpenSCAD.

## Product

`createLettertray` is a Kingston Signs / Kingston Automation product for fast, repeatable tray-letter STL generation in signage workflows.

## Repository Structure

This public repository is source-only. The key files are:

- `app/tray_generator_jxa.js` (macOS app source, JXA)
- `kingston_signs_tray_letters.scad` (OpenSCAD tray-letter template)
- `windows/tray_generator_windows.py` (Windows GUI source)
- `windows/build_windows_exe.bat` (Windows EXE build script)
- `windows/README-Windows.txt` (Windows build/use notes)

## Requirements

OpenSCAD must be installed on the target machine. Python 3 is only required when building the Windows EXE from source.

## macOS Build And Run (From Source)

Build the app bundle from source:

```bash
cd app
osacompile -l JavaScript -o "Tray STL Generator.app" "tray_generator_jxa.js"
```

Run the app:

```bash
open "app/Tray STL Generator.app"
```

The generated STL is saved as `<input_text>_tray.stl` in the folder selected in the app.

## macOS DMG Packaging (Optional)

After building the `.app`, create a distributable DMG:

```bash
mkdir -p /tmp/createlettertray_pkg
rm -rf /tmp/createlettertray_pkg/*
cp -R "app/Tray STL Generator.app" /tmp/createlettertray_pkg/
hdiutil create -volname "Tray STL Generator" -srcfolder /tmp/createlettertray_pkg -ov -format UDZO "app/Tray-STL-Generator-Standalone.dmg"
```

## Windows EXE Build (From Source)

On a Windows machine, run:

- `windows/build_windows_exe.bat`

This builds:

- `windows\\dist\\TraySTLGenerator.exe`

## Geometry Defaults

Default generation values are:

- Letter height: `203.2 mm` (8 inches)
- Side wall height: `19 mm`
- Wall thickness: `8 mm`
- Bottom thickness: `6 mm`

## Notes

Lettering aspect ratio is preserved by uniform text sizing. Font selection uses system-installed fonts. STL generation uses OpenSCAD in headless mode.

## License / Internal Use

Unless otherwise specified, this tool is intended for Kingston Signs / Kingston Automation internal and client-production workflows.
