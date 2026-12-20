# Pattern Coaster Generator

Multi-colour 3D-printable coasters with nested patterns, tessellations and waves, and a matching holder, published as a static web app on GitHub Pages.
OpenSCAD runs as WebAssembly directly in the browser; no server, no installation.

**Live:** https://michaelhq.github.io/pattern-coaster-generator/

**Printables:** https://www.printables.com/app/XRVLqNd

Based on the FreeCAD macros *Pattern Coaster* by MichaelQ; the geometry is rebuilt in OpenSCAD.

## Features
- **Geometric patterns:** hexagon, equilateral triangle, square, 60° rhombus, plus (Greek cross), repeated in a regular grid
  and clipped to the coaster
- **Tessellations:** octagon + square (4.8.8), hexagon + triangle (3.6.3.6), dodecagon + triangle (3.12.12); the larger
  polygon (pattern A) carries the nested layers, the smaller one (pattern B) is a separate solid part. The common edge
  length follows from the motif size; the between fill width is the same on every shared edge and is limited so that
  pattern B stays at least one band width wide
- **Waves:** Seigaiha (fish scale), scallop (shell scale), scallop with dot centre, rhombus waves (tip angle 30° to 120°),
  hexagon waves; interlocking nested bands where band and gap are both one band width wide; the fill is everything
  between the bands
- **Nested colour layers** (1 to 7) per motif; band width, inner fill width (between the layers) and between fill width
  (between the motifs) are true perpendicular widths; 0 lets the layers or motifs touch
- **Fill** between the bands and the motifs, or open gaps down to the base
- **Holder** (model *Holder*): bottom and cylindrical wall with 1 to 12 side openings; the inner diameter follows the
  coaster diameter plus a clearance; rounded upper opening corners (limited to the largest valid radius), circular-arc
  cutouts in the bottom aligned with the openings, optional rounded rim and opening edges (built from thin steps of
  radius / 8); the information box shows how many coasters of the current settings fit
- **Coaster:** diameter, base height, border width and height, pattern rotation, pattern and fill height
- **Colours and printing:** base, fill, every layer and pattern B are separate parts; each part gets an extruder (1 to 8), several
  parts may share one. The colour of each extruder is used for the preview, EasyPrint and the PrusaSlicer template.
- **3MF** for PrusaSlicer and EasyPrint, STL (geometry only)
- **Open in EasyPrint** and **Open in PrusaSlicer**: upload the 3MF to Prusa's import service and open it
  (approach and endpoint taken from [Ghost Studio](https://github.com/gzeus/3D-Ghost-Generator), MIT; the endpoint is not publicly documented by Prusa)
- Shareable links; save and load all settings as a JSON file

## Colours in the slicers
All parts lie side by side at the same height, so every colour needs its own extruder; a colour change on one extruder
is not possible.

| | Colours |
|---|---|
| **EasyPrint** | parts on their extruders, colours from the generator |
| **PrusaSlicer** | parts on their extruders; colours of your loaded filaments |
| **PrusaSlicer with template** | as above, with the tool colours from the generator |

Open the 3MF in PrusaSlicer with *File → Open Project* (or *Open as project* when dropping it). The extruder of every
part can still be changed in the slicer.

- EasyPrint reads the colours from `Metadata/Prusa_Slicer_full_spectrum.json`; PrusaSlicer ignores this file.
- **PrusaSlicer template (optional):** save an empty project in PrusaSlicer with your printer and filaments
  (*File → Save Project As*) and load it in the generator. The 3MF then contains these settings with only the tool
  colours (`extruder_colour`) replaced. The template is stored in your browser only.

## Run locally
```powershell
.\scripts\update-vendor.ps1   # once: OpenSCAD, three.js, fflate and fonts into vendor\ and fonts\ (checked against SHA256SUMS)
.\scripts\test-local.ps1      # http://localhost:8000
```

## Files
| File | Purpose |
|---|---|
| `model.scad` | OpenSCAD model (Customizer parameters, one part per run) |
| `config.js` | generator settings: parts, extruders, colours, 3MF export, information |
| `app.js` | form, 3D preview, rendering, 3MF/STL export |
| `worker.js` | runs OpenSCAD (WebAssembly) in a web worker |
| `prusa.js` | Open in EasyPrint / PrusaSlicer |
| `vendor/`, `fonts/` | third-party files, see [vendor/README.md](vendor/README.md) |

## License
Generator and model: [MIT](LICENSE). OpenSCAD (WebAssembly): GPL-2.0-or-later, see [vendor/README.md](vendor/README.md).
