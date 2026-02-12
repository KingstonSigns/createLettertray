import os
import re
import subprocess
import tempfile
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
from tkinter import font as tkfont

SCAD_TEMPLATE = r'''$fn = 96;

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
'''


def sanitize_filename(text: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "_", text.strip().lower())
    s = s.strip("_")
    return s or "tray_letters"


def validate_positive_number(value: str, label: str) -> float:
    try:
        num = float(value)
    except ValueError as exc:
        raise ValueError(f"{label} must be a number.") from exc
    if num <= 0:
        raise ValueError(f"{label} must be greater than 0.")
    return num


def find_openscad() -> str | None:
    env = os.environ.get("OPENSCAD_BIN")
    candidates = [
        env,
        r"C:\\Program Files\\OpenSCAD\\openscad.exe",
        r"C:\\Program Files (x86)\\OpenSCAD\\openscad.exe",
        "openscad.exe",
    ]

    for c in candidates:
        if not c:
            continue
        if os.path.isabs(c) and os.path.isfile(c):
            return c
        if not os.path.isabs(c):
            try:
                subprocess.run([c, "--version"], check=False, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                return c
            except Exception:
                pass
    return None


class App:
    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        root.title("Tray STL Generator (Windows)")
        root.geometry("640x360")
        root.minsize(640, 360)

        self.text_var = tk.StringVar(value="KINGSTON SIGNS")
        self.font_var = tk.StringVar(value="Verdana")
        self.letter_h_var = tk.StringVar(value="203.2")
        self.side_wall_var = tk.StringVar(value="19")
        self.wall_var = tk.StringVar(value="8")
        self.output_var = tk.StringVar(value=os.path.join(os.path.expanduser("~"), "Desktop"))

        self._build_ui()

    def _build_ui(self) -> None:
        pad = {"padx": 12, "pady": 6}
        frame = ttk.Frame(self.root)
        frame.pack(fill="both", expand=True, padx=12, pady=12)

        ttk.Label(frame, text="Tray Letter STL Generator", font=("Segoe UI", 14, "bold")).grid(
            row=0, column=0, columnspan=3, sticky="w", pady=(0, 10)
        )

        ttk.Label(frame, text="Text").grid(row=1, column=0, sticky="w", **pad)
        ttk.Entry(frame, textvariable=self.text_var).grid(row=1, column=1, columnspan=2, sticky="ew", **pad)

        ttk.Label(frame, text="Font").grid(row=2, column=0, sticky="w", **pad)
        fonts = sorted(set(tkfont.families()))
        font_combo = ttk.Combobox(frame, textvariable=self.font_var, values=fonts, state="normal")
        font_combo.grid(row=2, column=1, columnspan=2, sticky="ew", **pad)

        ttk.Label(frame, text="Letter Height (mm)").grid(row=3, column=0, sticky="w", **pad)
        ttk.Entry(frame, textvariable=self.letter_h_var).grid(row=3, column=1, columnspan=2, sticky="ew", **pad)

        ttk.Label(frame, text="Side Wall Height (mm)").grid(row=4, column=0, sticky="w", **pad)
        ttk.Entry(frame, textvariable=self.side_wall_var).grid(row=4, column=1, columnspan=2, sticky="ew", **pad)

        ttk.Label(frame, text="Wall Thickness (mm)").grid(row=5, column=0, sticky="w", **pad)
        ttk.Entry(frame, textvariable=self.wall_var).grid(row=5, column=1, columnspan=2, sticky="ew", **pad)

        ttk.Label(frame, text="Output Folder").grid(row=6, column=0, sticky="w", **pad)
        ttk.Entry(frame, textvariable=self.output_var).grid(row=6, column=1, sticky="ew", **pad)
        ttk.Button(frame, text="Choose...", command=self.choose_folder).grid(row=6, column=2, sticky="ew", **pad)

        ttk.Button(frame, text="Generate STL", command=self.generate).grid(row=7, column=0, columnspan=3, sticky="ew", pady=(16, 0))

        frame.columnconfigure(1, weight=1)

    def choose_folder(self) -> None:
        d = filedialog.askdirectory(initialdir=self.output_var.get() or os.path.expanduser("~"))
        if d:
            self.output_var.set(d)

    def generate(self) -> None:
        try:
            text = self.text_var.get().strip()
            if not text:
                raise ValueError("Text cannot be empty.")

            font_name = self.font_var.get().strip() or "Verdana"
            letter_h = validate_positive_number(self.letter_h_var.get().strip(), "Letter height")
            side_wall = validate_positive_number(self.side_wall_var.get().strip(), "Side wall height")
            wall = validate_positive_number(self.wall_var.get().strip(), "Wall thickness")
            output_dir = self.output_var.get().strip()

            if not os.path.isdir(output_dir):
                raise ValueError("Output folder does not exist.")

            openscad = find_openscad()
            if not openscad:
                raise RuntimeError("OpenSCAD not found. Install OpenSCAD or set OPENSCAD_BIN.")

            safe = sanitize_filename(text)
            out_file = os.path.join(output_dir, f"{safe}_tray.stl")

            with tempfile.NamedTemporaryFile("w", suffix=".scad", delete=False, encoding="utf-8") as tmp:
                tmp.write(SCAD_TEMPLATE)
                tmp_scad = tmp.name

            cmd = [
                openscad,
                "-o",
                out_file,
                "-D",
                f'text_string="{text.replace("\\", "\\\\").replace("\"", "\\\"")}"',
                "-D",
                f'font_name="{font_name.replace("\\", "\\\\").replace("\"", "\\\"")}"',
                "-D",
                f"letter_h={letter_h}",
                "-D",
                f"side_wall_h_mm={side_wall}",
                "-D",
                f"wall_mm={wall}",
                tmp_scad,
            ]

            proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            os.unlink(tmp_scad)

            if proc.returncode != 0:
                raise RuntimeError(proc.stdout.strip() or "OpenSCAD failed")

            messagebox.showinfo("Success", f"Saved:\n{out_file}")
        except Exception as exc:
            messagebox.showerror("Error", str(exc))


if __name__ == "__main__":
    root = tk.Tk()
    App(root)
    root.mainloop()
