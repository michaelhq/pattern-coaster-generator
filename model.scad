// Pattern coaster - model of the Pattern Coaster Generator (https://github.com/michaelhq/pattern-coaster-generator)
// License: MIT (see LICENSE). Geometry ported from the FreeCAD macros "Pattern Coaster Geometric" and
// "Pattern Coaster Tessellation" by MichaelQ.
//
// A round coaster: a continuous base, an outer border, nested pattern bands (one part per layer) and the fill between
// the bands and between the motifs. Band Width, Inner Fill Width and Between Fill Width are true perpendicular widths.
// Geometric patterns repeat one nested motif. Tessellations tile two regular polygons with a common edge length:
// the larger one (pattern A) carries the nested layers, the smaller one (pattern B) is one solid part.
// Parts (part): base (base and border), fill, layer1 ... layer7, tile_b ("all" = everything).
// Coordinates: coaster centred at the origin, base from z = 0 to z = base_height.

/* [Coaster] */
// Overall diameter of the coaster in mm
diameter = 100; // [30:1:300]
// Thickness of the continuous base in mm
base_height = 2; // [0.4:0.2:20]
// Radial width of the outer border in mm
border_width = 2; // [0.4:0.2:20]
// Height of the border above the base in mm
border_height = 3; // [0.2:0.2:20]

/* [Pattern] */
// Geometric: one motif shape repeated in a regular grid. Tessellation: two regular polygons tiling the plane
pattern = "hexagon"; // [hexagon:Hexagon, triangle:Equilateral triangle, square:Square, rhombus:Rhombus 60°, plus:Plus – Greek cross, t488:Tessellation Octagon + Square 4.8.8, t3636:Tessellation Hexagon + Triangle 3.6.3.6, t31212:Tessellation Dodecagon + Triangle 3.12.12]
// Number of nested colour layers per motif
layer_count = 5; // [1:1:7]
// Physical width of every colour band in mm
band_width = 1.6; // [0.2:0.1:10]
// Distance (and fill width) between nested layers in mm; 0 = the layers touch
inner_fill_width = 1.6; // [0:0.1:20]
// Distance (and fill width) between neighbouring motifs in mm; 0 = the motifs touch. Tessellation: the same gap on every
// shared edge, limited so that pattern B stays at least Band Width wide
between_fill_width = 1.6; // [0:0.1:20]
// Rotation of the whole pattern around the centre in degrees
pattern_rotation = 0; // [-180:1:180]
// Height of the colour bands above the base in mm
pattern_height = 2; // [0.2:0.2:20]

/* [Fill] */
// Fill the gaps between the bands and the motifs (off: the gaps stay open down to the base)
fill = true;
// Height of the fill above the base in mm
fill_height = 2; // [0.2:0.2:20]

/* [Hidden] */
part = "all";

eps = 1e-6;
$fn = 32;
R = diameter / 2;
clip_r = R - border_width;
bw = band_width;
ifw = inner_fill_width;
rot = pattern_rotation;

// Inradius (apothem) of the largest nested shape
motif_r = layer_count * bw + max(0, layer_count - 1) * ifw;
// ---------- Tessellation: polygon sides, maximum gap, common edge length ----------
is_tess = pattern == "t488" || pattern == "t3636" || pattern == "t31212";
nA = pattern == "t488" ? 8 : pattern == "t3636" ? 6 : 12;
nB = pattern == "t488" ? 4 : 3;
function inr(edge, n) = edge / (2 * tan(180 / n));
function edge_of(r, n) = 2 * r * tan(180 / n);
// Largest gap that keeps the visible edge of pattern B at least Band Width long (as in the FreeCAD macro)
tk = tan(180 / nA) / tan(180 / nB);
max_gap = tk >= 1 - eps ? 1000 : max(0, 2 * (tk * motif_r - inr(bw, nB)) / (1 - tk));
s = is_tess ? min(between_fill_width, max_gap) : between_fill_width;
cellA = motif_r + s / 2;                       // inradius of the edge-to-edge pattern A cell
tile_edge = edge_of(cellA, nA);
cellB = inr(tile_edge, nB);
visB = cellB - s / 2;                          // visible inradius of pattern B

// Outer / inner inradius of layer i (1 = innermost)
function layer_outer(i) = i * bw + (i - 1) * ifw;
function layer_inner(i) = max(0, layer_outer(i) - bw);

// ---------- Shapes (inradius r, local rotation lr) ----------
// Plus: outer contour is a five-square Greek cross (half span = 3 x half arm); inner contours are parallel offsets.
// Layer 1 has an arm width of exactly Band Width.
plus_ha0 = motif_r - bw / 2;
function plus_dims(c) = [plus_ha0 - (motif_r - c), 3 * plus_ha0 - (motif_r - c)];

function rotp(p, a) = [p[0] * cos(a) - p[1] * sin(a), p[0] * sin(a) + p[1] * cos(a)];
function regular(n, r, a0) = [for (k = [0 : n - 1]) let(cr = r / cos(180 / n), a = a0 + 360 * k / n) [cr * cos(a), cr * sin(a)]];

function shape_pts(r, lr = 0) =
  let(a = rot + lr)
  pattern == "hexagon" ? regular(6, r, a) :
  pattern == "square" ? regular(4, r, a + 45) :
  pattern == "triangle" ? [for (p = [[0, 2 * r], [-sqrt(3) * r, -r], [sqrt(3) * r, -r]]) rotp(p, a)] :
  pattern == "rhombus" ? [for (p = [[2 * r, 0], [0, 2 * r / sqrt(3)], [-2 * r, 0], [0, -2 * r / sqrt(3)]]) rotp(p, a)] :
  let(d = plus_dims(r), ha = d[0], hs = d[1])
  ha <= eps ? [] :
  [for (p = [[ha, hs], [-ha, hs], [-ha, ha], [-hs, ha], [-hs, -ha], [-ha, -ha], [-ha, -hs], [ha, -hs], [ha, -ha], [hs, -ha], [hs, ha], [ha, ha]]) rotp(p, a)];

// Centre-to-vertex bound (for skipping motifs outside the coaster)
function bound(r) =
  is_tess ? r / cos(180 / nA) :
  pattern == "hexagon" ? r / cos(30) :
  pattern == "square" ? r / cos(45) :
  pattern == "plus" ? let(d = plus_dims(r)) norm(d) :
  2 * r;   // triangle (circumradius) and 60° rhombus (long half diagonal)

module shape(r, lr = 0) { if (r > eps) { pts = shape_pts(r, lr); if (len(pts) >= 3) polygon(pts); } }
module band(outer, inner, lr = 0) {
  difference() { shape(outer, lr); if (inner > eps) shape(inner, lr); }
}

// ---------- Motif centres [x, y, local rotation] ----------
// Between Fill Width is the perpendicular gap between the outermost contours of neighbouring motifs.
reach = clip_r + bound(motif_r) + s;
function keep(list) = [for (c = list) let(p = rotp([c[0], c[1]], rot)) if (norm(p) <= reach) [p[0], p[1], c[2]]];
function span(step, extra) = ceil(reach / max(step, eps)) + extra;

function centres() =
  pattern == "hexagon" ?
    // Flat-top honeycomb; centres across a shared side are 2 x apothem + gap apart
    let(cr = motif_r / cos(30), k = (2 * motif_r + s) / (2 * motif_r), dx = 1.5 * cr * k, dy = sqrt(3) * cr * k,
        nq = span(dx, 3), nr = span(dy, 3) + nq)
    keep([for (q = [-nq : nq], r = [-nr : nr]) [dx * q, dy * (r + 0.5 * q), 0]]) :
  pattern == "square" ?
    let(st = 2 * motif_r + s, n = span(st, 3))
    keep([for (i = [-n : n], j = [-n : n]) [i * st, j * st, 0]]) :
  pattern == "triangle" ?
    // Cell triangles (motif enlarged by half the gap) tile edge to edge; pairs of up and down triangles per cell
    let(cr = motif_r + s / 2, lx = 2 * sqrt(3) * cr, ly = 3 * cr, nx = span(lx, 4), ny = span(ly, 4))
    keep([for (row = [-ny : ny], col = [-nx : nx], t = [[cr, 0], [-cr, 180]])
      [col * lx + 0.5 * lx * row, ly * row + t[0], t[1]]]) :
  pattern == "rhombus" ?
    let(cr = motif_r + s / 2, ux = 2 * cr, uy = 2 * cr / sqrt(3), nx = span(ux, 5), ny = span(uy, 5))
    keep([for (i = [-nx : nx], j = [-ny : ny]) [ux * (i + j), uy * (i - j), 0]]) :
  // plus: plus-pentomino lattice; the gap is added to both contact components, so all neighbours have the same clearance
  let(c = 2 * plus_ha0, u = [2 * c + s, c + s], v = [-(c + s), 2 * c + s], n = span(c, 6))
  keep([for (i = [-n : n], j = [-n : n]) [u[0] * i + v[0] * j, u[1] * i + v[1] * j, 0]]);

C = is_tess || motif_r <= eps ? [] : centres();

// Regular polygon from its inradius and the outward normal of the side between vertex 0 and 1
function npoly(n, r, normal) = [for (k = [0 : n - 1]) let(a = normal - 180 / n + 360 * k / n, cr = r / cos(180 / n)) [cr * cos(a), cr * sin(a)]];
module tile(n, r, normal) { if (r > eps) polygon(npoly(n, r, normal)); }
module tile_band(n, outer, inner, normal) { difference() { tile(n, outer, normal); if (inner > eps) tile(n, inner, normal); } }

// Tiles [x, y, side normal] of pattern A (TA) and pattern B (TB), rotated, only those that can reach the coaster
function dirv(a) = [cos(a), sin(a)];
function keep_t(list, n, r) = [for (t = list) let(p = rotp([t[0], t[1]], rot)) if (norm(p) - r / cos(180 / n) <= clip_r + eps) [p[0], p[1], t[2] + rot]];
tn = !is_tess ? 0 : ceil((clip_r + 4 * tile_edge) / max(2 * inr(tile_edge, nA), eps)) + 4;
function tiles_a() =
  pattern == "t488" ? let(d = 2 * inr(tile_edge, 8)) [for (i = [-tn : tn], j = [-tn : tn]) [i * d, j * d, 0]] :
  pattern == "t3636" ? let(a = tile_edge) [for (i = [-tn : tn], j = [-tn : tn]) [2 * a * i + a * j, sqrt(3) * a * j, 30]] :
  let(d = 2 * inr(tile_edge, 12)) [for (i = [-tn : tn], j = [-tn : tn]) [d * i + d / 2 * j, sqrt(3) * d / 2 * j, 0]];
function tiles_b() =
  pattern == "t488" ? let(d = 2 * inr(tile_edge, 8)) [for (i = [-tn : tn], j = [-tn : tn]) [(i + 0.5) * d, (j + 0.5) * d, 45]] :
  pattern == "t3636" ?
    // every triangle lies in direction 30° (pointing down) or 90° (pointing up) of exactly one hexagon
    let(a = tile_edge, dc = inr(a, 6) + inr(a, 3))
    [for (h = tiles_a(), k = [0, 1]) let(nrm = 30 + 60 * k, c = [h[0], h[1]] + dc * dirv(nrm)) [c[0], c[1], nrm + 180]] :
  // 3.12.12: the two triangular faces of each lattice parallelogram
  let(d = 2 * inr(tile_edge, 12), u = [d, 0], v = [d / 2, sqrt(3) * d / 2])
  [for (i = [-tn : tn], j = [-tn : tn], f = [0, 1]) let(p = u * i + v * j, c = p + (f + 1) * (u + v) / 3,
     target = f == 0 ? p : p + u + v, nrm = atan2(target[1] - c[1], target[0] - c[0])) [c[0], c[1], nrm]];
TA = is_tess ? keep_t(tiles_a(), nA, cellA) : [];
TB = is_tess ? keep_t(tiles_b(), nB, cellB) : [];

// Union of one ring per motif (outer / inner inradius), clipped to the coaster interior
module motif_rings(outer, inner) {
  b = bound(outer);
  intersection() {
    circle(r = clip_r, $fn = 360);
    if (is_tess) {
      union() for (t = TA) if (norm([t[0], t[1]]) - b < clip_r) translate([t[0], t[1]]) tile_band(nA, outer, inner, t[2]);
    } else {
      union() for (c = C) if (norm([c[0], c[1]]) - b < clip_r) translate([c[0], c[1]]) band(outer, inner, c[2]);
    }
  }
}

// Visible footprint of all motifs (the between fill is the rest)
module footprints() {
  if (is_tess) {
    for (t = TA) translate([t[0], t[1]]) tile(nA, motif_r, t[2]);
    for (t = TB) translate([t[0], t[1]]) tile(nB, visB, t[2]);
  } else for (c = C) if (norm([c[0], c[1]]) - bound(motif_r) < clip_r) translate([c[0], c[1]]) shape(motif_r, c[2]);
}

// ---------- Parts ----------
module base_part() {
  cylinder(r = R, h = base_height, $fn = 360);
  translate([0, 0, base_height]) linear_extrude(border_height)
    difference() { circle(r = R, $fn = 360); circle(r = clip_r, $fn = 360); }
}

module layer_part(i) {
  if (i <= layer_count)
    translate([0, 0, base_height]) linear_extrude(pattern_height) motif_rings(layer_outer(i), layer_inner(i));
}

has_inner_fill = fill && ifw > eps && layer_count > 1;
has_between_fill = fill && s > eps;
module fill_part() {
  translate([0, 0, base_height]) linear_extrude(fill_height) {
    // between nested layers
    if (has_inner_fill) for (i = [1 : layer_count - 1]) motif_rings(layer_outer(i) + ifw, layer_outer(i));
    // between the motifs
    if (has_between_fill) difference() {
      circle(r = clip_r, $fn = 360);
      footprints();
    }
  }
}

module tile_b_part() {
  if (is_tess && visB > eps)
    translate([0, 0, base_height]) linear_extrude(pattern_height) intersection() {
      circle(r = clip_r, $fn = 360);
      union() for (t = TB) translate([t[0], t[1]]) tile(nB, visB, t[2]);
    }
}

// ---------- Information for the generator page ----------
too_large = !is_tess && bound(motif_r) >= clip_r * 1.25;
echo(str("INFO={\"motif\":", 2 * motif_r, ",\"bound\":", 2 * bound(motif_r), ",\"motifs\":",
  is_tess ? len([for (t = TA) if (norm([t[0], t[1]]) - bound(motif_r) < clip_r) 1]) : len([for (c = C) if (norm([c[0], c[1]]) - bound(motif_r) < clip_r) 1]),
  ",\"too_large\":", too_large ? "true" : "false", ",\"tess\":", is_tess ? "true" : "false",
  ",\"edge\":", is_tess ? tile_edge : 0, ",\"max_gap\":", is_tess ? max_gap : 0, ",\"edge_b\":", is_tess ? edge_of(visB, nB) : 0,
  ",\"gap\":", s, "}"));

if (part == "base") base_part();
else if (part == "fill") fill_part();
else if (part == "tile_b") tile_b_part();
else if (part == "all") {
  color("#1F1F1F") { base_part(); fill_part(); }
  color("#2E47D1") tile_b_part();
  for (i = [1 : layer_count]) color(["#2E47D1", "#B8598C", "#DBAB4A", "#ABC9D1", "#7A8C94", "#6BB37A", "#E6753D"][i - 1]) layer_part(i);
}
else for (i = [1 : 7]) if (part == str("layer", i)) layer_part(i);
