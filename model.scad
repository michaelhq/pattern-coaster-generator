// Pattern coaster - model of the Pattern Coaster Generator (https://github.com/michaelhq/pattern-coaster-generator)
// License: MIT (see LICENSE). Geometry ported from the FreeCAD macros "Pattern Coaster Geometric",
// "Pattern Coaster Tessellation" and "Pattern Coaster Curved" by MichaelQ.
//
// A round coaster: a continuous base, an outer border, nested pattern bands (one part per layer) and the fill between
// the bands and between the motifs. Band Width, Inner Fill Width and Between Fill Width are true perpendicular widths.
// Geometric patterns repeat one nested motif. Tessellations tile two regular polygons with a common edge length:
// the larger one (pattern A) carries the nested layers, the smaller one (pattern B) is one solid part.
// Curved patterns (FreeCAD macro "Pattern Coaster Curved") are interlocking waves: each band is Band Width wide and
// the gap between the bands is also Band Width (wave pitch = 2 x Band Width); the fill is everything else.
// The coaster holder (FreeCAD macro "Pattern Coaster Holder") is a separate model: a bottom and a cylindrical wall with
// side openings, optional circular-arc cutouts in the bottom and optional rounded rim edges.
// Parts (part): base (base and border), fill, layer1 ... layer7, tile_b, holder ("all" = everything of the model).
// Coordinates: coaster centred at the origin, base from z = 0 to z = base_height.

/* [Model] */
// Coaster or the matching holder
model = "coaster"; // [coaster:Coaster, holder:Holder]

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
pattern = "hexagon"; // [hexagon:Hexagon, triangle:Equilateral triangle, square:Square, rhombus:Rhombus 60°, plus:Plus – Greek cross, t488:Tessellation Octagon + Square 4.8.8, t3636:Tessellation Hexagon + Triangle 3.6.3.6, t31212:Tessellation Dodecagon + Triangle 3.12.12, seigaiha:Waves Seigaiha – fish scale, scallop:Waves Scallop – shell scale, scallop_dot:Waves Scallop with dot centre, rhombus_waves:Waves Rhombus – diamond, hexagon_waves:Waves Hexagon]
// Number of nested colour layers per motif
layer_count = 5; // [1:1:7]
// Physical width of every colour band in mm
band_width = 1.6; // [0.2:0.1:10]
// Distance (and fill width) between nested layers in mm; 0 = the layers touch (not for waves: there the gap is Band Width)
inner_fill_width = 1.6; // [0:0.1:20]
// Distance (and fill width) between neighbouring motifs in mm; 0 = the motifs touch. Tessellation: the same gap on every
// shared edge, limited so that pattern B stays at least Band Width wide
between_fill_width = 1.6; // [0:0.1:20]
// Rotation of the whole pattern around the centre in degrees
pattern_rotation = 0; // [-180:1:180]
// Rhombus waves: interior angle at the upper and lower tip in degrees
rhombus_angle = 120; // [30:1:120]
// Height of the colour bands above the base in mm
pattern_height = 2; // [0.2:0.2:20]

/* [Fill] */
// Fill the gaps between the bands and the motifs (off: the gaps stay open down to the base)
fill = true;
// Height of the fill above the base in mm
fill_height = 2; // [0.2:0.2:20]

/* [Holder] */
// Clearance: inner diameter of the holder = coaster diameter + clearance, in mm
holder_clearance = 1; // [0:0.1:10]
// Thickness of the bottom in mm
holder_base_height = 3; // [0.6:0.2:20]
// Usable inner height above the bottom in mm
holder_inner_height = 30; // [5:1:200]
// Radial thickness of the wall in mm
holder_wall = 3; // [0.8:0.2:20]
// Number of equally spaced side openings (the first faces the front)
holder_openings = 3; // [1:1:12]
// Chord width of each side opening at the inner wall in mm
holder_opening_width = 30; // [5:0.5:150]
// Radius of the rounded upper corners of the openings in mm (0 = sharp)
holder_top_radius = 10; // [0:0.5:100]
// Circular-arc cutouts in the bottom, aligned with the openings (to push the coasters out)
holder_cutouts = true;
// Depth of the bottom cutouts from the outer edge in mm
holder_cutout_depth = 15; // [1:0.5:150]
// Round the edges of the rim and the openings
holder_edge_round = true;
// Radius of the rounded rim edges in mm (less than half the wall)
holder_edge_radius = 1; // [0.2:0.1:5]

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
is_curved = pattern == "seigaiha" || pattern == "scallop" || pattern == "scallop_dot" || pattern == "rhombus_waves" || pattern == "hexagon_waves";
is_poly_wave = pattern == "rhombus_waves" || pattern == "hexagon_waves";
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

C = is_tess || is_curved || motif_r <= eps ? [] : centres();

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


// ---------- Curved patterns (waves) ----------
wfn = 144;                                     // facets of all wave circles (the same everywhere, so neighbours match)
wp = 2 * bw;                                   // wave pitch: band + gap
FR = pattern == "scallop_dot" ? (2 * layer_count - 1) * bw : wp * layer_count;   // outer radius of a complete motif
wxc = FR / 2;
wyc = sqrt(FR * FR - wxc * wxc);
// Outer radius of wave layer i (scallop with dot: layer 1 is a solid dot of radius Band Width)
function wave_outer(i) = pattern == "scallop_dot" ? (i == 1 ? bw : (2 * i - 1) * bw) : wp * i;

module ring(ro) { difference() { circle(r = ro, $fn = wfn); if (ro - bw > eps) circle(r = ro - bw, $fn = wfn); } }

// Seigaiha: a ring cut by the three neighbouring complete motifs
module seigaiha_fragment(ro) {
  difference() {
    ring(ro);
    for (c = [[0, -FR], [wyc, -wxc], [-wyc, -wxc]]) translate(c) circle(r = FR, $fn = wfn);
  }
}

// Scallop: upper half of the ring, continued below into the pocket between the two shells of the next row
module scallop_fragment(ro) {
  m = max(1, FR * 0.05);
  intersection() { ring(ro); translate([-FR - m, 0]) square([2 * FR + 2 * m, FR + m]); }
  difference() {
    intersection() { ring(ro); translate([-FR - m, -FR - m]) square([2 * FR + 2 * m, FR + m]); }
    for (x = [-FR, FR]) translate([x, -FR]) circle(r = FR, $fn = wfn);
  }
}

// Polygon waves: Seigaiha construction with rhombi or hexagons instead of circles
wh = rhombus_angle / 2;
function wave_poly(r) = pattern == "rhombus_waves"
  ? [[r / cos(wh), 0], [0, r / sin(wh)], [-r / cos(wh), 0], [0, -r / sin(wh)]]
  : [for (k = [0 : 5]) let(a = 90 + 30 + 60 * k, cr = r / cos(30)) [cr * cos(a), cr * sin(a)]];
// Hexagon waves: one more Band Width per half-row, and an X scale that makes the outermost fronts meet exactly
w_vextra = pattern == "hexagon_waves" ? bw : 0;
w_xs = pattern == "rhombus_waves" ? 1 / (2 * cos(wh)) : pattern == "hexagon_waves" ? 1 + 1 / (3 * layer_count) : 1;
w_ys = pattern == "rhombus_waves" ? sqrt(3) / (2 * sin(wh)) : 1;
w_hx = wyc * w_xs;                             // half-row offsets of the two interleaved sub-lattices
w_hy = (wxc + w_vextra) * w_ys;
w_fy = (FR + 2 * w_vextra) * w_ys;             // full row
module poly_wave_fragment(ro) {
  difference() {
    difference() { polygon(wave_poly(ro)); if (ro - bw > eps) polygon(wave_poly(ro - bw)); }
    for (c = [[0, -w_fy], [w_hx, -w_hy], [-w_hx, -w_hy]]) translate(c) polygon(wave_poly(FR));
  }
}
function wave_bound(r) = is_poly_wave ? max([for (p = wave_poly(r)) norm(p)]) : r;

// Fragment centres: Seigaiha and polygon waves use two interleaved sub-lattices, Scallop a staggered brick lattice
w_reach = clip_r + wave_bound(FR) + 2 * FR;
function wave_centres() =
  pattern == "scallop" || pattern == "scallop_dot" ?
    let(nx = ceil(w_reach / (2 * FR)) + 3, ny = ceil(w_reach / FR) + 3)
    [for (row = [-ny : ny], col = [-nx : nx]) [col * 2 * FR + (abs(row) % 2 == 1 ? FR : 0), row * FR]] :
    let(hx = is_poly_wave ? w_hx : wyc, hy = is_poly_wave ? w_hy : wxc, fy = is_poly_wave ? w_fy : FR,
        nm = ceil(w_reach / (2 * hx)) + 3, nn = ceil(w_reach / fy) + 3)
    [for (n = [-nn : nn], mm = [-nm : nm], c = [[2 * mm * hx, -n * fy], [(2 * mm + 1) * hx, -(n * fy + hy)]]) c];
WC = is_curved && FR > eps ? wave_centres() : [];

module wave_fragment(i) {
  ro = wave_outer(i);
  if (pattern == "seigaiha") seigaiha_fragment(ro);
  else if (pattern == "scallop_dot" && i == 1) circle(r = ro, $fn = wfn);
  else if (pattern == "scallop" || pattern == "scallop_dot") scallop_fragment(ro);
  else poly_wave_fragment(ro);
}
// Wave layer i without the areas of the lower layers (the polygon fronts can touch or overlap slightly;
// lower layers win, as in the FreeCAD macro)
module wave_layer_clean_2d(i) {
  difference() { wave_layer_2d(i); if (i > 1) offset(delta = 0.001) for (k = [1 : i - 1]) wave_layer_2d(k); }
}
// Wave layer i, rotated and clipped to the coaster interior
module wave_layer_2d(i) {
  b = wave_bound(wave_outer(i));
  intersection() {
    circle(r = clip_r, $fn = 360);
    rotate(rot) union() for (c = WC) if (norm(c) - b < clip_r) translate(c) wave_fragment(i);
  }
}


// ---------- Holder ----------
h_ri = diameter / 2 + holder_clearance / 2;      // inner radius
h_ro = h_ri + holder_wall;                       // outer radius
h_top = holder_base_height + holder_inner_height;
h_n = max(1, round(holder_openings));
h_alpha = asin(min(0.999, holder_opening_width / 2 / h_ri));   // half angle of an opening (chord at the inner wall)
// Largest top radius (as in the FreeCAD macro): wall curvature, inner height, spacing between the openings
h_rmax = max(0, min(sqrt(h_ro * h_ro - h_ri * h_ri), holder_inner_height,
  h_n > 1 ? h_ri * sin(180 / h_n) - holder_opening_width / 2 : 1e9) - 0.01);
h_R = max(0, min(holder_top_radius, h_rmax));
h_rf = holder_edge_round ? max(0, min(holder_edge_radius, holder_wall / 2 - 0.01)) : 0;
h_dmin = h_ro - h_ri * cos(h_alpha);             // the deepest point must lie inside the endpoint chord
h_depth = min(max(holder_cutout_depth, h_dmin + 0.01), h_ro - 0.01);
h_angles = [for (i = [0 : h_n - 1]) -90 + i * 360 / h_n];
h_L = 2 * h_ro + 10;                           // cutter length (well beyond the outer wall)

// Opening (centred on +X), its sides moved outwards by u (u > 0: rounded edge slices)
module h_opening_2d(u) {
  s = sin(h_alpha); c = cos(h_alpha);
  polygon([[-u / s, 0], [h_L * c - u * s, h_L * s + u * c], [h_L * c - u * s, -(h_L * s + u * c)]]);
}
// Rounded upper corner of one opening side (side = 1 upper, -1 lower = mirrored), for a slice inset by u
module h_corner_cutter(side, u) {
  if (side < 0) mirror([0, 1, 0]) h_corner_cutter(1, u);
  else h_corner_cutter_upper(u);
}
module h_corner_cutter_upper(u) {
  rho = max(h_R, u);
  if (rho - u > 1e-4 || h_R > 0) {
    e = [cos(h_alpha), sin(h_alpha)];
    n = [-sin(h_alpha), cos(h_alpha)];
    multmatrix([[n[0], 0, e[0], 0], [n[1], 0, e[1], 0], [0, 1, 0, 0]])
      linear_extrude(h_L) difference() {
        translate([u - 0.01, h_top - rho]) square([rho - u + 0.01, rho + 1]);
        if (rho - u > 1e-4) translate([rho, h_top - rho]) circle(r = rho - u, $fn = 96);
      }
  }
}
// Wall between radii r0 and r1, with the rim and the opening edges inset by u
module h_wall_slice(r0, r1, u) {
  difference() {
    translate([0, 0, holder_base_height]) linear_extrude(holder_inner_height - u)
      difference() { circle(r = r1, $fn = 240); circle(r = r0, $fn = 240); }
    for (a = h_angles) rotate(a) {
      translate([0, 0, holder_base_height - 1]) linear_extrude(holder_inner_height + 2) h_opening_2d(u);
      h_corner_cutter(1, u);
      h_corner_cutter(-1, u);
    }
  }
}
// Rounded rim: the wall is built from thin radial slices; near the inner and outer face each slice is inset by the
// depth of a quarter circle of radius h_rf (steps of h_rf / 8)
h_k = 8;
function h_inset(d) = h_rf - sqrt(max(0, h_rf * h_rf - (h_rf - d) * (h_rf - d)));
module h_wall() {
  if (h_rf <= 0) h_wall_slice(h_ri, h_ro, 0);
  else {
    for (i = [0 : h_k - 1]) let(d0 = h_rf * i / h_k, d1 = h_rf * (i + 1) / h_k, u = h_inset((d0 + d1) / 2)) {
      h_wall_slice(h_ri + d0, h_ri + d1 + 0.001, u);
      h_wall_slice(h_ro - d1 - 0.001, h_ro - d0, u);
    }
    h_wall_slice(h_ri + h_rf, h_ro - h_rf, 0);
  }
}
// Bottom cutout: one circular arc through the inner opening corners and the deepest point; closed outside the holder
module h_cutout_2d() {
  ic = h_ri * cos(h_alpha); is = h_ri * sin(h_alpha); mx = h_ro - h_depth;
  x0 = (ic * ic + is * is - mx * mx) / (2 * (ic - mx));   // centre of the arc on the X axis
  rc = x0 - mx;
  a1 = atan2(is, ic - x0);                                  // angle of the upper endpoint seen from the centre
  pts = [for (k = [0 : 64]) let(t = a1 + (360 - 2 * a1) * k / 64) [x0 + rc * cos(t), rc * sin(t)]];
  ro = h_ro + 4;
  polygon(concat(pts, [[ro * cos(h_alpha), -ro * sin(h_alpha)], [ro, 0], [ro * cos(h_alpha), ro * sin(h_alpha)]]));
}
module h_bottom() {
  difference() {
    cylinder(r = h_ro, h = holder_base_height, $fn = 240);
    if (holder_cutouts) for (a = h_angles) rotate(a) translate([0, 0, -1]) {
      linear_extrude(holder_base_height + 2) h_cutout_2d();
      // The opening sides continue through the bottom (radial sides of the cutout): round their outer edges down to
      // the table, in the same steps as the wall
      if (h_rf > 0) for (i = [0 : h_k - 1]) let(d1 = h_rf * (i + 1) / h_k, u = h_inset(h_rf * (i + 0.5) / h_k))
        linear_extrude(holder_base_height + 1.001) intersection() {
          h_opening_2d(u);
          difference() { circle(r = h_ro + 1, $fn = 240); circle(r = h_ro - d1, $fn = 240); }
        }
    }
  }
}
module holder_part() { h_bottom(); h_wall(); }

// ---------- Parts ----------
module base_part() {
  cylinder(r = R, h = base_height, $fn = 360);
  translate([0, 0, base_height]) linear_extrude(border_height)
    difference() { circle(r = R, $fn = 360); circle(r = clip_r, $fn = 360); }
}

module layer_part(i) {
  if (i <= layer_count) translate([0, 0, base_height]) linear_extrude(pattern_height) {
    if (is_curved) wave_layer_clean_2d(i);
    else motif_rings(layer_outer(i), layer_inner(i));
  }
}

has_inner_fill = !is_curved && fill && ifw > eps && layer_count > 1;
has_between_fill = !is_curved && fill && s > eps;
module fill_part() {
  // Waves: the fill is everything between the bands
  if (is_curved && fill) translate([0, 0, base_height]) linear_extrude(fill_height) difference() {
    circle(r = clip_r, $fn = 360);
    // 1 µm offset: robust difference where wave fronts touch in single points
    offset(delta = 0.001) for (i = [1 : layer_count]) wave_layer_2d(i);
  }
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
too_large = !is_tess && !is_curved && bound(motif_r) >= clip_r * 1.25;
echo(str("INFO={\"motif\":", 2 * motif_r, ",\"bound\":", 2 * bound(motif_r), ",\"motifs\":",
  is_tess ? len([for (t = TA) if (norm([t[0], t[1]]) - bound(motif_r) < clip_r) 1]) : len([for (c = C) if (norm([c[0], c[1]]) - bound(motif_r) < clip_r) 1]),
  ",\"too_large\":", too_large ? "true" : "false", ",\"tess\":", is_tess ? "true" : "false",
  ",\"edge\":", is_tess ? tile_edge : 0, ",\"max_gap\":", is_tess ? max_gap : 0, ",\"edge_b\":", is_tess ? edge_of(visB, nB) : 0,
  ",\"gap\":", s, ",\"curved\":", is_curved ? "true" : "false", ",\"wave\":", is_curved ? 2 * FR : 0,
  ",\"holder\":[", 2 * h_ri, ",", 2 * h_ro, ",", h_top, ",", h_R, ",", h_rmax, ",", h_depth, ",", h_rf, "]}"));

if (part == "holder") { if (model == "holder") holder_part(); }
else if (model == "holder") { if (part == "all") holder_part(); }
else if (part == "base") base_part();
else if (part == "fill") fill_part();
else if (part == "tile_b") tile_b_part();
else if (part == "all") {
  color("#1F1F1F") { base_part(); fill_part(); }
  color("#2E47D1") tile_b_part();
  for (i = [1 : layer_count]) color(["#2E47D1", "#B8598C", "#DBAB4A", "#ABC9D1", "#7A8C94", "#6BB37A", "#E6753D"][i - 1]) layer_part(i);
}
else for (i = [1 : 7]) if (part == str("layer", i)) layer_part(i);
