/*
 * Fan duct for an AMD/Xilinx Alveo V80.
 *
 * Coordinate system:
 *   X: airflow direction (card slot to fan)
 *   Y: horizontal
 *   Z: vertical
 *
 * The clear internal passage is 80 x 15 mm at the card end and
 * 114.4 x 114.4 mm at the fan end. The upper face stays flat for 31 mm.
 */

$fn = 48;

slot_width = 80;
slot_height = 15;
fan_width = 120;
fan_height = 120;

duct_length = 81;

upper_clearance_length = 31;
wall = 2.8;
// Inset the opening by the wall thickness so the outer rim matches the fan.
fan_edge_inset = wall;
max_fan_face_wall = 5;

// External corner gussets resist the taper pulling the fan rim inward.
corner_gusset_length = 20;
corner_gusset_size = 5;
corner_gusset_tip_size = 1;

assert(wall <= max_fan_face_wall,
       "Fan-face wall thickness must not exceed 5 mm");

// Position of the slot's lower-left corner relative to the nominal fan.
slot_horizontal_offset = 65;
slot_vertical_offset = 32;

// Small overlap keeps the loft and straight portion a single solid.
join_overlap = 0.02;

module section(x, y, z, width, height, thickness = 0.02) {
    translate([x - thickness / 2, y, z])
        cube([thickness, width, height]);
}

function lerp(a, b, amount) = a + (b - a) * amount;
function duct_y_min(x) = lerp(slot_horizontal_offset, fan_edge_inset, x / duct_length);
function duct_y_max(x) = lerp(slot_horizontal_offset + slot_width, fan_width - fan_edge_inset, x / duct_length);
function duct_z_min(x) = lerp(slot_vertical_offset, fan_edge_inset, x / duct_length);
function duct_z_max(x) = lerp(slot_vertical_offset + slot_height, fan_height - fan_edge_inset,
    max(0, x - upper_clearance_length) / (duct_length - upper_clearance_length));

module duct_section(x, padding = 0) {
    section(x, duct_y_min(x) - padding, duct_z_min(x) - padding,
            duct_y_max(x) - duct_y_min(x) + 2 * padding,
            duct_z_max(x) - duct_z_min(x) + 2 * padding);
}

module duct_shape(padding = 0) {
    hull() { duct_section(0, padding); duct_section(upper_clearance_length, padding); }
    hull() { duct_section(upper_clearance_length, padding); duct_section(duct_length, padding); }
}

module corner_gusset(high_y, high_z) {
    fan_x = duct_length;
    tip_x = fan_x - corner_gusset_length;
    // Keep the gusset bases within the nominal fan footprint.
    base_offset = min(corner_gusset_size / 2, fan_edge_inset - wall);
    fan_y = high_y ? duct_y_max(fan_x) + wall + base_offset - corner_gusset_size / 2
                   : duct_y_min(fan_x) - wall - base_offset + corner_gusset_size / 2;
    fan_z = high_z ? duct_z_max(fan_x) + wall + base_offset - corner_gusset_size / 2
                   : duct_z_min(fan_x) - wall - base_offset + corner_gusset_size / 2;
    tip_y = high_y ? duct_y_max(tip_x) + wall : duct_y_min(tip_x) - wall;
    tip_z = high_z ? duct_z_max(tip_x) + wall : duct_z_min(tip_x) - wall;

    hull() {
        translate([fan_x - join_overlap,
                   fan_y - corner_gusset_size / 2,
                   fan_z - corner_gusset_size / 2])
            cube([2 * join_overlap,
                  corner_gusset_size,
                  corner_gusset_size]);
        translate([tip_x - join_overlap,
                   tip_y - corner_gusset_tip_size / 2,
                   tip_z - corner_gusset_tip_size / 2])
            cube([2 * join_overlap,
                  corner_gusset_tip_size,
                  corner_gusset_tip_size]);
    }
}

module outer_body() {
    duct_shape(wall);

    // Reinforce all four transition corners at the fan face.
    corner_gusset(false, false);
    corner_gusset(false, true);
    corner_gusset(true, false);
    corner_gusset(true, true);
}

module airflow_passage() {
    duct_shape();
    translate([-2 * wall, slot_horizontal_offset, slot_vertical_offset])
        cube([2 * wall + join_overlap, slot_width, slot_height]);

    // Continue the full-size opening straight through the fan face.  Extending
    // the tapered loft itself would keep shifting its offset cross-section and
    // make the far-side wall too thin.
    translate([duct_length - join_overlap, fan_edge_inset, fan_edge_inset])
        cube([2 * wall + join_overlap,
              fan_width - 2 * fan_edge_inset, fan_height - 2 * fan_edge_inset]);
}

difference() {
    outer_body();
    airflow_passage();
}
