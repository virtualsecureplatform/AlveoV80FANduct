// Prototype using a board-end section 1 mm into the reference STL.
// https://shashankov.github.io/uploads/projects/v80_shroud/v80_side_golden_usb_fixed.STL
// Coordinates are in mm. The two accessory holes are omitted.
outer_profile = [
    [0,24.75], [5,24.75], [5,29.65], [18.5,29.65], [18.5,36.25],
    [24.7,36.25], [24.7,38.75], [32.3,38.75], [32.3,36.25],
    [38.5,36.25], [38.5,24.75], [76.39,24.75], [76.39,36.25],
    [82.59,36.25], [82.59,38.75], [90.19,38.75], [90.19,36.25],
    [96.75,36.25], [96.75,60.25], [0,60.25]
];
inner_profile = [
    [2,40.25], [11,40.25], [11,31.65], [16.5,31.65], [16.5,38.25],
    [22.7,38.25], [22.7,40.75], [34.3,40.75], [34.3,38.25],
    [40.5,38.25], [40.5,26.75], [68.11,26.75], [68.11,38.25],
    [80.59,38.25], [80.59,40.75], [92.19,40.75], [92.19,38.25],
    [94.75,38.25], [94.75,58.25], [2,58.25]
];

duct_length = 81;
straight_length = 31;
fan_size = 120;
fan_wall = 2.8;
slot_center_y = 105;
slot_bottom_z = 32;
overlap = 0.02;
// Begin the outer taper first so it covers the inner loft at the steps.
roof_blend = 1;

// Mirror the board shape across its centerline. Keep roof vertices ordered
// from low Y to high Y so the loft still connects to the same fan edges.
function mirrored_profile(outline) =
    [for (i = [len(outline) - 3 : -1 : -2])
        let(p = outline[(i + len(outline)) % len(outline)])
        [96.75 - p[0], p[1]]];

function profile_point(p, x, inset, keep_connector_width = false) =
    let(
        y = slot_center_y + p[0] - 48.375,
        z = slot_bottom_z + 58.25 - p[1],
        left = slot_center_y - 48.375 + (inset > 0 ? 2 : 0),
        right = slot_center_y + 48.375 - (inset > 0 ? 2 : 0),
        bottom = slot_bottom_z - (inset > 0 ? 0 : 2),
        fraction = max(0, x) / duct_length,
        shift_y = fraction * (inset - left),
        shift_z = fraction * (inset - bottom)
    )
    [x, y + (keep_connector_width && y > left + overlap && y < right - overlap
             ? 0 : shift_y * (right - y) / (right - left)),
        z + shift_z * max(0, 1 - (z - bottom) / 15)];

module profile_loft(first, last) {
    count = len(first);
    polyhedron(points = concat(first, last), faces = concat(
        [[for (i = [count - 1 : -1 : 0]) i]],
        [[for (i = [0 : count - 1]) count + i]],
        [for (i = [0 : count - 1], j = [(i + 1) % count])
            each [[i, j, count + j], [i, count + j, count + i]]]
    ));
}

module board_profile(start, length, outline, inset = 0) {
    profile = mirrored_profile(outline);
    profile_loft([for (p = profile) profile_point(p, start, inset, true)],
                 [for (p = profile) profile_point(p, start + length, inset, true)]);
}

module transition(outline, inset, start) {
    inlet = [for (p = mirrored_profile(outline))
        profile_point(p, start, inset, true)];
    profile_loft(inlet, fan_profile(len(outline), inset, duct_length));
}

module outer_shell() {
    board_profile(0, straight_length - roof_blend + overlap, outer_profile);
    transition(outer_profile, 0, straight_length - roof_blend);
}

function fan_profile(count, inset, x) =
    [for (i = [0 : count - 1])
        [x,
         inset + (fan_size - 2 * inset) *
             (i >= count - 2 ? count - 1 - i : i / (count - 3)),
         i >= count - 2 ? inset : fan_size - inset]];

module inner_transition() {
    // Loft corresponding points, preserving the stepped inlet instead of
    // convexifying it and leaving a shelf at the end of the straight duct.
    inlet = [for (p = mirrored_profile(inner_profile))
        profile_point(p, straight_length, fan_wall, true)];
    // Space the roof vertices along the fan edge so each step opens gradually.
    outlet = fan_profile(len(inner_profile), fan_wall, duct_length + overlap);
    profile_loft(inlet, outlet);
}

module duct_shell() {
    difference() {
        outer_shell();
        board_profile(-overlap, straight_length + overlap, inner_profile, fan_wall);
        inner_transition();
    }
}

// Tapered pads widen the first layers at the four inside corners.
pillar_depth = 5;
pillar_width = 9;

module fan_corner_pillar() {
    hull() {
        translate([duct_length - overlap, 0, 0])
            cube([overlap, pillar_width, pillar_width]);
        translate([duct_length - pillar_depth, 0, 0])
            cube([overlap, fan_wall, fan_wall]);
    }
}

duct_shell();
// Clip the pillars to the taper's envelope so they join the angled walls.
intersection() {
    outer_shell();
    union() {
        for (y = [0, 1], z = [0, 1])
            translate([0, y * fan_size, z * fan_size])
                scale([1, 1 - 2 * y, 1 - 2 * z])
                    fan_corner_pillar();
    }
}
