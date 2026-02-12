JsOsaDAS1.001.00bplist00ÑVscript_$ObjC.import('stdlib');
ObjC.import('AppKit');
ObjC.import('Foundation');

function shellQuote(s) {
  return "'" + String(s).replace(/'/g, "'\\''") + "'";
}

function nsArrayToJs(nsArray) {
  var out = [];
  var n = nsArray.count;
  for (var i = 0; i < n; i++) {
    out.push(ObjC.unwrap(nsArray.objectAtIndex(i)));
  }
  return out;
}

function getSystemFontFamilies() {
  var families = nsArrayToJs($.NSFontManager.sharedFontManager.availableFontFamilies);
  families.sort();
  return families;
}

function isExecutable(path) {
  return $.NSFileManager.defaultManager.isExecutableFileAtPath(path);
}

function findOpenSCAD() {
  var candidates = [
    "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD",
    $.NSHomeDirectory().js + "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD",
    "/opt/homebrew/bin/openscad",
    "/usr/local/bin/openscad"
  ];

  for (var i = 0; i < candidates.length; i++) {
    if (isExecutable(candidates[i])) {
      return candidates[i];
    }
  }

  return null;
}

function sanitizeFilename(text) {
  var s = String(text).toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
  return s || "tray_letters";
}

function escapeScadString(s) {
  return String(s).replace(/\\/g, "\\\\").replace(/\"/g, '\\\"');
}

function showInputWindow(state, families) {
  function addLabel(parent, text, x, y, w, h) {
    var label = $.NSTextField.labelWithString(text);
    label.frame = $.NSMakeRect(x, y, w, h);
    parent.addSubview(label);
  }

  var alert = $.NSAlert.alloc.init;
  alert.messageText = "createLettertray";
  alert.informativeText = "Configure text, font, dimensions (mm), and output folder.";
  alert.addButtonWithTitle("Generate");
  alert.addButtonWithTitle("Choose Output Folder...");
  alert.addButtonWithTitle("Cancel");

  var width = 460;
  var height = 350;
  var accessory = $.NSView.alloc.initWithFrame($.NSMakeRect(0, 0, width, height));

  addLabel(accessory, "Text", 0, 316, width, 16);
  var textField = $.NSTextField.alloc.initWithFrame($.NSMakeRect(0, 290, width, 24));
  textField.stringValue = state.text;
  accessory.addSubview(textField);

  addLabel(accessory, "Font", 0, 266, width, 16);
  var popup = $.NSPopUpButton.alloc.initWithFramePullsDown($.NSMakeRect(0, 240, width, 26), false);
  for (var i = 0; i < families.length; i++) {
    popup.addItemWithTitle(families[i]);
  }
  popup.selectItemWithTitle(state.font);
  accessory.addSubview(popup);

  addLabel(accessory, "Letter Height (mm)", 0, 216, width, 16);
  var heightField = $.NSTextField.alloc.initWithFrame($.NSMakeRect(0, 190, width, 24));
  heightField.stringValue = state.heightMm;
  accessory.addSubview(heightField);

  addLabel(accessory, "Side Wall Height (mm)", 0, 166, width, 16);
  var sideWallField = $.NSTextField.alloc.initWithFrame($.NSMakeRect(0, 140, width, 24));
  sideWallField.stringValue = state.sideWallMm;
  accessory.addSubview(sideWallField);

  addLabel(accessory, "Wall Thickness (mm)", 0, 116, width, 16);
  var wallThicknessField = $.NSTextField.alloc.initWithFrame($.NSMakeRect(0, 90, width, 24));
  wallThicknessField.stringValue = state.wallMm;
  accessory.addSubview(wallThicknessField);

  addLabel(accessory, "Output Folder", 0, 66, width, 16);
  var outputDirField = $.NSTextField.alloc.initWithFrame($.NSMakeRect(0, 40, width, 24));
  outputDirField.stringValue = state.outputDir;
  outputDirField.editable = false;
  outputDirField.selectable = true;
  accessory.addSubview(outputDirField);

  alert.accessoryView = accessory;

  var app = Application.currentApplication();
  app.includeStandardAdditions = true;
  app.activate();

  var result = alert.runModal;
  var nextState = {
    text: ObjC.unwrap(textField.stringValue).trim(),
    font: ObjC.unwrap(popup.titleOfSelectedItem),
    heightMm: ObjC.unwrap(heightField.stringValue).trim(),
    sideWallMm: ObjC.unwrap(sideWallField.stringValue).trim(),
    wallMm: ObjC.unwrap(wallThicknessField.stringValue).trim(),
    outputDir: ObjC.unwrap(outputDirField.stringValue).trim()
  };

  if (result === $.NSAlertFirstButtonReturn) {
    nextState.action = "generate";
    return nextState;
  }
  if (result === $.NSAlertSecondButtonReturn) {
    nextState.action = "choose_folder";
    return nextState;
  }
  nextState.action = "cancel";
  return nextState;
}

var app = Application.currentApplication();
app.includeStandardAdditions = true;
app.activate();

var defaultOutputDir = $.NSHomeDirectory().js + "/Documents";

function chooseOutputFolder(defaultDir) {
  app.activate();
  var picked = app.chooseFolder({
    withPrompt: "Save STL to...",
    defaultLocation: Path(defaultDir)
  });
  if (!picked) {
    return null;
  }
  return picked.toString();
}

var SCAD_TEMPLATE = `$fn = 96;

// Tray lettering template
// Units: mm

font_name = "Verdana:style=Bold";
text_string = "KINGSTON SIGNS";
spacing_factor = 1.06;

// Default letter height (8 in = 203.2 mm)
max_letter_height_in = 8;
default_letter_h = max_letter_height_in * 25.4;
letter_h = is_undef(letter_h) ? default_letter_h : letter_h;

// Tray geometry
// Override via CLI: wall_mm, side_wall_h_mm
default_wall_mm = 8;
wall_mm = is_undef(wall_mm) ? default_wall_mm : wall_mm;

default_bottom_mm = 6;
bottom_mm = is_undef(bottom_mm) ? default_bottom_mm : bottom_mm;

default_side_wall_h_mm = 19;
side_wall_h_mm = is_undef(side_wall_h_mm) ? default_side_wall_h_mm : side_wall_h_mm;

tray_depth_mm = bottom_mm + side_wall_h_mm;

module all_letters_2d() {
    text(
        text = text_string,
        size = letter_h,
        font = font_name,
        halign = "center",
        valign = "center",
        spacing = spacing_factor
    );
}

module tray_letters() {
    difference() {
        linear_extrude(height = tray_depth_mm)
            all_letters_2d();

        translate([0, 0, bottom_mm])
            linear_extrude(height = tray_depth_mm + 0.2)
                offset(delta = -wall_mm)
                    all_letters_2d();
    }
}

tray_letters();
`;

try {
  var families = getSystemFontFamilies();
  if (!families.length) {
    throw new Error("No system fonts found.");
  }

  var openscadBin = findOpenSCAD();
  if (!openscadBin) {
    throw new Error("OpenSCAD not found. Install OpenSCAD in /Applications or via Homebrew.");
  }

  var defaultFont = families.indexOf("Verdana") >= 0 ? "Verdana" : families[0];
  var state = {
    text: "KINGSTON SIGNS",
    font: defaultFont,
    heightMm: "203.2",
    sideWallMm: "19",
    wallMm: "8",
    outputDir: defaultOutputDir
  };

  while (true) {
    var input = showInputWindow(state, families);
    state = {
      text: input.text,
      font: input.font,
      heightMm: input.heightMm,
      sideWallMm: input.sideWallMm,
      wallMm: input.wallMm,
      outputDir: input.outputDir
    };

    if (input.action === "cancel") {
      $.exit(0);
    }

    if (input.action === "choose_folder") {
      var chosen = chooseOutputFolder(state.outputDir || defaultOutputDir);
      if (chosen) {
        state.outputDir = chosen;
      }
      continue;
    }

    if (!input.text) {
      app.displayAlert("No text entered.");
      continue;
    }
    if (!/^[0-9]+([.][0-9]+)?$/.test(input.heightMm) || Number(input.heightMm) <= 0) {
      app.displayAlert("Letter height must be a positive number in millimeters.");
      continue;
    }
    if (!/^[0-9]+([.][0-9]+)?$/.test(input.sideWallMm) || Number(input.sideWallMm) <= 0) {
      app.displayAlert("Side wall height must be a positive number in millimeters.");
      continue;
    }
    if (!/^[0-9]+([.][0-9]+)?$/.test(input.wallMm) || Number(input.wallMm) <= 0) {
      app.displayAlert("Wall thickness must be a positive number in millimeters.");
      continue;
    }
    if (!input.outputDir) {
      app.displayAlert("Output folder cannot be empty.");
      continue;
    }

    var fm = $.NSFileManager.defaultManager;
    if (!fm.fileExistsAtPath(input.outputDir)) {
      app.displayAlert("Output folder does not exist.");
      continue;
    }

    var tmpScad = "/tmp/tray_letters_" + Date.now() + ".scad";
    var writeCmd = "/bin/cat > " + shellQuote(tmpScad) + " <<'SCAD'\n" + SCAD_TEMPLATE + "\nSCAD";
    app.doShellScript(writeCmd);

    var safeName = sanitizeFilename(input.text);
    var outFile = input.outputDir + "/" + safeName + "_tray.stl";

    var textDef = 'text_string="' + escapeScadString(input.text) + '"';
    var fontDef = 'font_name="' + escapeScadString(input.font) + '"';

    try {
      var renderCmd = shellQuote(openscadBin)
        + " -o " + shellQuote(outFile)
        + " -D " + shellQuote(textDef)
        + " -D " + shellQuote(fontDef)
        + " -D " + shellQuote("letter_h=" + input.heightMm)
        + " -D " + shellQuote("side_wall_h_mm=" + input.sideWallMm)
        + " -D " + shellQuote("wall_mm=" + input.wallMm)
        + " " + shellQuote(tmpScad);

      app.doShellScript(renderCmd);
      app.displayDialog("Done: " + outFile, {
        withTitle: "Success",
        buttons: ["OK"],
        defaultButton: "OK"
      });
      break;
    } finally {
      app.doShellScript("/bin/rm -f " + shellQuote(tmpScad));
    }
  }
} catch (e) {
  app.displayDialog("Generation failed:\n" + e, {
    withTitle: "Error",
    buttons: ["OK"],
    defaultButton: "OK"
  });
}
                              $5 jscr  úÞÞ­