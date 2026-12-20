// Pattern coaster - model of the Pattern Coaster Generator (https://github.com/michaelhq/pattern-coaster-generator)
// License: MIT (see LICENSE). Geometry ported from the FreeCAD macro "Pattern Coaster Geometric" by MichaelQ.
//
// A round coaster: a continuous base, an outer border, nested pattern bands (one part per layer) and the fill between
// the bands and between the motifs. Band Width, Inner Fill Width and Between Fill Width are true perpendicular widths.
// Parts (part): base (base and border), fill, layer1 ... layer7 ("all" = everything).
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
// Motif shape, repeated in a regular grid
pattern = "hexagon"; // [hexagon:Hexagon, triangle:Equilateral triangle, square:Square, rhombus:Rhombus 60°, plus:Plus – Greek cross]
// Number of nested colour layers per motif
layer_count = 5; // [1:1:7]
// Physical width of every colour band in mm
band_width = 1.6; // [0.2:0.1:10]
// Distance (and fill width) between nested layers in mm; 0 = the layers touch
inner_fill_width = 1.6; // [0:0.1:20]
// Distance (and fill width) between neighbouring motifs in mm; 0 = the motifs touch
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
s = between_fill_width;
rot = pattern_rotation;

// Inradius (apothem) of the largest nested shape
motif_r = layer_count * bw + max(0, layer_count - 1) * ifw;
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

C = motif_r > eps ? centres() : [];

// Union of one ring per motif (outer / inner inradius), clipped to the coaster interior
module motif_rings(outer, inner) {
  b = bound(outer);
  intersection() {
    circle(r = clip_r, $fn = 360);
    union() for (c = C) if (norm([c[0], c[1]]) - b < clip_r) translate([c[0], c[1]]) band(outer, inner, c[2]);
  }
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
      for (c = C) if (norm([c[0], c[1]]) - bound(motif_r) < clip_r) translate([c[0], c[1]]) shape(motif_r, c[2]);
    }
  }
}

// ---------- Information for the generator page ----------
too_large = bound(motif_r) >= clip_r * 1.25;
echo(str("INFO={\"motif\":", 2 * motif_r, ",\"bound\":", 2 * bound(motif_r), ",\"motifs\":",
  len([for (c = C) if (norm([c[0], c[1]]) - bound(motif_r) < clip_r) 1]),
  ",\"too_large\":", too_large ? "true" : "false", "}"));

if (part == "base") base_part();
else if (part == "fill") fill_part();
else if (part == "all") {
  color("#1F1F1F") { base_part(); fill_part(); }
  for (i = [1 : layer_count]) color(["#2E47D1", "#B8598C", "#DBAB4A", "#ABC9D1", "#7A8C94", "#6BB37A", "#E6753D"][i - 1]) layer_part(i);
}
else for (i = [1 : 7]) if (part == str("layer", i)) layer_part(i);
