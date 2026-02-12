$fn = 96;

// KINGSTON SIGNS - CNC foam tray letters (no lid)
// OpenSCAD compatibility build (no textmetrics/substr)
// Units: mm

font_name = "Verdana:style=Bold";
text_string = "KINGSTON SIGNS";
spacing_factor = 1.06;

// Requirement: max letter height = 8 in
max_letter_height_in = 8;
default_letter_h = max_letter_height_in * 25.4; // 203.2 mm
letter_h = is_undef(letter_h) ? default_letter_h : letter_h;

// Tray geometry
default_wall_mm = 8;
wall_mm = is_undef(wall_mm) ? default_wall_mm : wall_mm; // wall thickness

default_bottom_mm = 6; // closed bottom thickness (top is open)
bottom_mm = is_undef(bottom_mm) ? default_bottom_mm : bottom_mm;

default_side_wall_h_mm = 19;
side_wall_h_mm = is_undef(side_wall_h_mm) ? default_side_wall_h_mm : side_wall_h_mm;

tray_depth_mm = bottom_mm + side_wall_h_mm; // overall letter thickness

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
        // Outer letter solids
        linear_extrude(height = tray_depth_mm)
            all_letters_2d();

        // Inner cavity: leaves walls + bottom (open-top tray)
        translate([0, 0, bottom_mm])
            linear_extrude(height = tray_depth_mm + 0.2)
                offset(delta = -wall_mm)
                    all_letters_2d();
    }
}

tray_letters();
