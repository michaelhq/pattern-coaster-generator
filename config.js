// Generator settings (independent of the OpenSCAD model)
const fmt = (x) => (Math.round(x * 100) / 100).toString();
const COLORLESS = "#808080";
const GROUP = "Colours and parts";
const MAX_LAYERS = 7;

// Colour of each extruder (1..8); defaults as in the FreeCAD macros
const EXTRUDER_COLOURS = ["#1F1F1F", "#2E47D1", "#B8598C", "#DBAB4A", "#ABC9D1", "#7A8C94", "#6BB37A", "#E6753D"];

// Tessellations (model.scad: is_tess): pattern A carries the layers, pattern B is one solid part
const TESS = { t488: [8, 4], t3636: [6, 3], t31212: [12, 3] };
const isTess = (v) => v.pattern in TESS;
// Waves (model.scad: is_curved): gap between the bands = Band Width, the fill is everything else
const CURVED = ["seigaiha", "scallop", "scallop_dot", "rhombus_waves", "hexagon_waves"];
const isCurved = (v) => CURVED.includes(v.pattern);
// Holder (model.scad: model = "holder"): a separate model with one part
const isHolder = (v) => v.model === "holder";
const notHolder = (v) => !isHolder(v);
const COASTER_PARAMS = ["base_height", "border_width", "border_height", "pattern", "layer_count", "band_width", "inner_fill_width",
  "between_fill_width", "pattern_rotation", "rhombus_angle", "pattern_height", "fill", "fill_height"];
const HOLDER_PARAMS = ["holder_clearance", "holder_base_height", "holder_inner_height", "holder_wall", "holder_openings",
  "holder_opening_width", "holder_top_radius", "holder_cutouts", "holder_cutout_depth", "holder_edge_round", "holder_edge_radius"];
// Holder limits, as in the FreeCAD macro and model.scad
const holderRadii = (v) => { const ri = v.diameter / 2 + v.holder_clearance / 2; return [ri, ri + v.holder_wall]; };
function holderMaxTopRadius(v) {
  const [ri, ro] = holderRadii(v), n = Math.max(1, v.holder_openings | 0);
  const lim = Math.min(Math.sqrt(ro * ro - ri * ri), v.holder_inner_height,
    n > 1 ? ri * Math.sin(Math.PI / n) - v.holder_opening_width / 2 : Infinity) - 0.01;
  return Math.max(0, Math.floor(lim * 100) / 100);
}
function holderDepthRange(v) {
  const [ri, ro] = holderRadii(v), alpha = Math.asin(Math.min(0.999, v.holder_opening_width / 2 / ri));
  return [Math.ceil((ro - ri * Math.cos(alpha) + 0.01) * 100) / 100, Math.floor((ro - 0.01) * 100) / 100];
}
const coasterHeight = (v) => v.base_height + Math.max(v.border_height, v.pattern_height, v.fill ? v.fill_height : 0);
const PATTERN_NAMES = { hexagon: "Hexagon", triangle: "Triangle", square: "Square", rhombus: "Rhombus", plus: "Plus",
  t488: "Octagon-Square", t3636: "Hexagon-Triangle", t31212: "Dodecagon-Triangle",
  seigaiha: "Seigaiha", scallop: "Scallop", scallop_dot: "Scallop-Dot", rhombus_waves: "Rhombus-Waves", hexagon_waves: "Hexagon-Waves" };
const motifR = (v) => v.layer_count * v.band_width + Math.max(0, v.layer_count - 1) * v.inner_fill_width;
const tanPi = (n) => Math.tan(Math.PI / n);
// Largest gap that keeps the visible edge of pattern B at least Band Width long (as in the FreeCAD macro and model.scad)
function maxGap(v) {
  const [a, b] = TESS[v.pattern] || [0, 0];
  if (!a) return Infinity;
  const k = tanPi(a) / tanPi(b);
  if (k >= 1 - 1e-7) return 1000;
  return Math.max(0, (2 * (k * motifR(v) - v.band_width / (2 * tanPi(b)))) / (1 - k));
}

// Parts that exist with the current settings (same rules as model.scad)
const hasFill = (v) => v.fill !== false && (isCurved(v) || (v.inner_fill_width > 0 && v.layer_count > 1) || v.between_fill_width > 0);
const LAYERS = Array.from({ length: MAX_LAYERS }, (_, i) => i + 1);
const PARTS = [
  { id: "base", label: "Base and border", extruder: 1, when: notHolder },
  { id: "fill", label: "Fill", extruder: 1, when: (v) => notHolder(v) && hasFill(v) },
  ...LAYERS.map((i) => ({ id: `layer${i}`, label: `Layer ${i}`, extruder: Math.min(i + 1, 8), when: (v) => notHolder(v) && i <= v.layer_count })),
  { id: "tile_b", label: "Pattern B", extruder: 2, when: (v) => notHolder(v) && isTess(v) },
  { id: "holder", label: "Holder", extruder: 1, when: isHolder },
];

const extruderOf = (id, v) => Math.min(Math.max(1, v[`extruder_${id}`] | 0), Math.max(1, Math.min(8, v.extruders | 0)));
const colourOf = (id, v) => v[`colour_${extruderOf(id, v)}`];

// Colour of each physical extruder (1..count)
const colours = (v) => Array.from({ length: Math.max(1, Math.min(8, v.extruders | 0)) }, (_, i) => v[`colour_${i + 1}`] || COLORLESS);

// EasyPrint reads the extruder colours from this file (the format of PrusaSlicer's colour mixing);
// PrusaSlicer itself ignores the colours in it
const spectrumJson = (list) => JSON.stringify({
  version: 1,
  physical_extruders: list.map((c, i) => ({ id: i + 1, color: c.toUpperCase() })),
  virtual_extruders: [],
}, null, 2);

// Information read from a PrusaSlicer project (Metadata/Slic3r_PE.config)
export const template = {
  value: (text, key) => text.match(new RegExp(`^; ${key} = (.*)$`, "m"))?.[1]?.trim() ?? "",
  tools: (text) => template.value(text, "nozzle_diameter").split(",").filter((s) => s.trim() !== "").length,
  describe(text) {
    const gen = text.match(/^; generated by (PrusaSlicer \S+)(?: on (\d{4}-\d{2}-\d{2}))?/m);
    return {
      fff: template.value(text, "printer_technology") === "FFF",
      printer: template.value(text, "printer_settings_id").replace(/^"|"$/g, "") || template.value(text, "printer_model") || "unknown printer",
      tools: template.tools(text),
      version: gen ? gen[1].replace(/\+.*$/, "") : "",
      date: gen?.[2] ?? "",
    };
  },
};

// PrusaSlicer template: replace only extruder_colour (the colour of each tool) in the user's own project settings
export function templateWithColours(text, list) {
  const m = text.match(/^; extruder_colour = (.*)$/m);
  const old = m ? m[1].split(";") : [];
  const n = template.tools(text);
  const line = `; extruder_colour = ${Array.from({ length: n }, (_, i) => list[i] ? list[i].toUpperCase() : (old[i] || "\"\"")).join(";")}`;
  return m ? text.replace(/^; extruder_colour = .*$/m, line) : text.replace(/\s*$/, `\n${line}\n`);
}

const extruderOptions = Array.from({ length: 8 }, (_, i) => ({ name: String(i + 1), value: i + 1 }));

export default {
  title: "Pattern Coaster Generator",
  subtitle: "Multi-colour coasters with nested geometric patterns, tessellations and waves, and a matching holder. Every colour layer is its own part with its own extruder; the 3MF is ready for PrusaSlicer and EasyPrint.",
  fileName: "pattern-coaster",
  listParam: null,
  listGap: 10,
  itemName: (v) => (isHolder(v) ? `Holder ${fmt(v.diameter)} mm` : `${PATTERN_NAMES[v.pattern] || v.pattern} ${v.layer_count} layers`),
  partParam: "part",
  parts: PARTS.map((p) => ({ ...p, colorOf: (v) => colourOf(p.id, v) })),
  maxExtruders: 8,
  // Generator settings that are not OpenSCAD parameters (not passed to model.scad)
  internalParams: [
    { name: "extruders", group: GROUP, type: "number", initial: 6, min: 1, max: 8, step: 1,
      caption: "Number of extruders or tools of your printer. Several parts may share an extruder." },
    ...EXTRUDER_COLOURS.map((c, i) => ({ name: `colour_${i + 1}`, group: GROUP, type: "string", initial: c, mini: "colours",
      caption: `Extruder ${i + 1}` })),
    ...PARTS.map((p) => ({ name: `extruder_${p.id}`, group: GROUP, type: "number", initial: p.extruder, options: extruderOptions,
      mini: "extruders", caption: `Extruder for ${p.label.toLowerCase()}` })),
  ],
  labels: {
    model: "Model", diameter: "Coaster diameter (mm)",
    holder_clearance: "Clearance (mm)", holder_base_height: "Bottom thickness (mm)", holder_inner_height: "Inner height (mm)",
    holder_wall: "Wall thickness (mm)", holder_openings: "Openings", holder_opening_width: "Opening width (mm)",
    holder_top_radius: "Opening top radius (mm)", holder_cutouts: "Bottom cutouts", holder_cutout_depth: "Cutout depth (mm)",
    holder_edge_round: "Rounded edges", holder_edge_radius: "Edge radius (mm)", base_height: "Base height (mm)", border_width: "Border width (mm)", border_height: "Border height (mm)",
    pattern: "Pattern", rhombus_angle: "Rhombus angle (°)", layer_count: "Layer count", band_width: "Band width (mm)", inner_fill_width: "Inner fill width (mm)",
    between_fill_width: "Between fill width (mm)", pattern_rotation: "Pattern rotation (°)", pattern_height: "Pattern height (mm)",
    fill: "Fill", fill_height: "Fill height (mm)",
    extruders: "Number of extruders",
    ...Object.fromEntries(EXTRUDER_COLOURS.map((_, i) => [`colour_${i + 1}`, String(i + 1)])),
    ...Object.fromEntries(PARTS.map((p) => [`extruder_${p.id}`, { base: "Base", fill: "Fill", tile_b: "Pattern B", holder: "Holder" }[p.id] ?? p.label])),
  },
  // Titles of the compact grids
  miniTitles: {
    colours: { title: "Extruder colours", help: "Colour of the filament in each extruder: preview, EasyPrint and the PrusaSlicer template." },
    extruders: { title: "Extruder per part", help: "Extruder (tool) that prints each part. Several parts may share one; it can still be changed in the slicer." },
  },
  // A new layer count sets a matching number of extruders (base + one per layer); can be changed afterwards
  presets: {
    param: "layer_count",
    values: Object.fromEntries(LAYERS.map((n) => [n, { extruders: Math.min(8, n + 1) }])),
  },
  dependencies: {
    // Coaster or holder parameters
    ...Object.fromEntries(COASTER_PARAMS.map((k) => [k, { enabled: notHolder }])),
    ...Object.fromEntries(HOLDER_PARAMS.map((k) => [k, { enabled: isHolder }])),
    holder_opening_width: { enabled: isHolder,
      max: (v) => { const ri = holderRadii(v)[0], n = Math.max(1, v.holder_openings | 0);
        return Math.floor((n > 1 ? 2 * ri * Math.sin(Math.PI / n) : 2 * ri) * 100 - 1) / 100; } },
    holder_top_radius: { enabled: isHolder, max: holderMaxTopRadius },
    holder_cutout_depth: { enabled: (v) => isHolder(v) && v.holder_cutouts, min: (v) => holderDepthRange(v)[0], max: (v) => holderDepthRange(v)[1] },
    holder_edge_radius: { enabled: (v) => isHolder(v) && v.holder_edge_round, max: (v) => Math.floor((v.holder_wall / 2 - 0.01) * 100) / 100 },
    fill_height: { enabled: (v) => notHolder(v) && v.fill },
    // Tessellation: the gap is limited so that pattern B stays at least Band Width wide (rounded down to 0.001 mm)
    between_fill_width: { enabled: (v) => notHolder(v) && !isCurved(v), max: (v) => (isTess(v) ? Math.floor(maxGap(v) * 1000) / 1000 : Infinity) },
    // Waves: the gap between the bands is always Band Width
    inner_fill_width: { enabled: (v) => notHolder(v) && !isCurved(v) },
    rhombus_angle: { enabled: (v) => notHolder(v) && v.pattern === "rhombus_waves" },
    // Colours only for existing extruders; extruders only for existing parts
    ...Object.fromEntries(EXTRUDER_COLOURS.map((_, i) => [`colour_${i + 1}`, { enabled: (v) => i < v.extruders }])),
    ...Object.fromEntries(PARTS.map((p) => [`extruder_${p.id}`, {
      enabled: (v) => p.when(v),
      options: (v) => Array.from({ length: Math.max(1, Math.min(8, v.extruders | 0)) }, (_, i) => i + 1),
      // Fewer extruders: a part on a removed extruder moves to the last one
      mapTo: (current, v) => Math.max(1, Math.min(current, v.extruders | 0)),
    }])),
  },
  // PrusaSlicer template (own project) for the tool colours, in its own group
  templateSupport: true,
  templateGroup: "PrusaSlicer template",
  templateLabel: "Printer and filaments",

  // 3MF: extruder per part and the colours for EasyPrint / the PrusaSlicer template
  export3mf: ({ target, vals: v, template: tpl }) => {
    const extruders = Object.fromEntries(PARTS.map((p) => [p.id, extruderOf(p.id, v)]));
    const list = colours(v);
    const extra = { "Metadata/Prusa_Slicer_full_spectrum.json": spectrumJson(list) };
    if (tpl && target !== "easyprint" && template.tools(tpl.text) >= list.length) {
      extra["Metadata/Slic3r_PE.config"] = templateWithColours(tpl.text, list);
    }
    return { extruders, extra };
  },

  // Information below the buttons (HTML)
  info: (v, _qr, echo) => {
    if (isHolder(v)) {
      const [ri, ro] = holderRadii(v), h = v.holder_base_height + v.holder_inner_height;
      const fits = Math.floor(v.holder_inner_height / coasterHeight(v) + 1e-6);
      const rows = [["Holder", `inner Ø ${fmt(2 * ri)} mm, outer Ø ${fmt(2 * ro)} mm, ${fmt(h)} mm high`],
        ["Coasters", `about ${fits} coaster${fits === 1 ? "" : "s"} of ${fmt(coasterHeight(v))} mm (current coaster settings)`],
        ["Max. top radius", `${fmt(holderMaxTopRadius(v))} mm`]];
      if (v.holder_cutouts) { const [a, b] = holderDepthRange(v); rows.push(["Cutout depth", `${fmt(a)} to ${fmt(b)} mm`]); }
      return `<h2>Holder</h2>
<table class="levels"><tbody>${rows.map(([a, b]) => `<tr><td>${a}</td><td>${b}</td></tr>`).join("")}</tbody></table>
<p class="hint small">The inner diameter follows the coaster diameter plus the clearance. Rounded edges are built from thin steps (radius / 8), which disappear in the print.</p>`;
    }
    const rows = [["Coaster", `Ø ${fmt(v.diameter)} mm, ${fmt(v.base_height + Math.max(v.border_height, v.pattern_height, v.fill ? v.fill_height : 0))} mm high`]];
    if (echo?.curved) {
      rows.push(["Wave motif", `Ø ${fmt(echo.wave)} mm, gap between the bands = band width`]);
    } else if (echo) {
      rows.push(["Motif", `${fmt(echo.bound)} mm across the corners, ${echo.motifs} motif${echo.motifs === 1 ? "" : "s"} on the coaster`]);
    }
    const used = [...new Set(PARTS.filter((p) => p.when(v)).map((p) => extruderOf(p.id, v)))].sort((a, b) => a - b);
    rows.push(["Extruders used", used.join(", ")]);
    if (echo?.tess) {
      rows.push(["Tile edge length", `${fmt(echo.edge)} mm (pattern A and B)`]);
      rows.push(["Pattern B edge", `${fmt(echo.edge_b)} mm visible`]);
      rows.push(["Max. between fill", `${fmt(Math.floor(echo.max_gap * 1000) / 1000)} mm`]);
    }
    const notes = [];
    if (isTess(v) && maxGap(v) <= 1e-7) notes.push(`<p class="error small">Pattern A is too small to keep pattern B at least Band Width wide: increase the layer count or the inner fill width.</p>`);
    if (echo?.too_large) notes.push(`<p class="error small">The motif is too large for the coaster: reduce the layer count, the band width or the inner fill width.</p>`);
    notes.push(`<p class="hint small">All parts lie side by side at the same height, so every colour needs its own extruder (no colour change on one extruder).</p>`);
    notes.push(`<p class="hint small">EasyPrint shows the colours chosen here; PrusaSlicer shows the colours of your loaded filaments, or the colours chosen here with a PrusaSlicer template.</p>`);
    return `<h2>Coaster</h2>
<table class="levels"><tbody>${rows.map(([a, b]) => `<tr><td>${a}</td><td>${b}</td></tr>`).join("")}</tbody></table>
${notes.join("\n")}`;
  },
};
