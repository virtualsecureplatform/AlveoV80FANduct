/*
 * Fan duct for an AMD/Xilinx Alveo V80.
 *
 * Coordinate system:
 *   X: airflow direction (card slot to fan)
 *   Y: horizontal
 *   Z: vertical
 *
 * The clear internal passage is 80 x 18 mm at the card end and
 * 120 x 120 mm at the fan end.  The first 40 mm stays rectangular
 * to clear cables; the remaining 35 mm is the transition.
 */

$fn = 48;

slot_width = 80;
slot_height = 18;
fan_width = 120;
fan_height = 120;

straight_length = 30;
taper_length = 45;
wall = 2.8;
max_fan_face_wall = 5;

assert(wall <= max_fan_face_wall,
       "Fan-face wall thickness must not exceed 5 mm");

// Position of the slot's lower-left corner relative to the fan opening.
slot_horizontal_offset = 75;
slot_vertical_offset = 30;

// Small overlap keeps the loft and straight portion a single solid.
join_overlap = 0.02;

module section(x, y, z, width, height, thickness = 0.02) {
    translate([x - thickness / 2, y, z])
        cube([thickness, width, height]);
}

module loft(x1, y1, z1, width1, height1,
            x2, y2, z2, width2, height2) {
    hull() {
        section(x1, y1, z1, width1, height1);
        section(x2, y2, z2, width2, height2);
    }
}

module outer_body() {
    // Straight cable-clearance section at the card end.
    translate([0, slot_horizontal_offset - wall,
               slot_vertical_offset - wall])
        cube([straight_length + join_overlap,
              slot_width + 2 * wall,
              slot_height + 2 * wall]);

    // Outside of the transition.
    loft(straight_length,
         slot_horizontal_offset - wall,
         slot_vertical_offset - wall,
         slot_width + 2 * wall,
         slot_height + 2 * wall,
         straight_length + taper_length,
         -wall,
         -wall,
         fan_width + 2 * wall,
         fan_height + 2 * wall);
}

module airflow_passage() {
    // Extend through the slot face so the card end remains fully open.
    translate([-join_overlap, slot_horizontal_offset, slot_vertical_offset])
        cube([straight_length + 2 * join_overlap,
              slot_width,
              slot_height]);

    loft(straight_length - join_overlap,
         slot_horizontal_offset,
         slot_vertical_offset,
         slot_width,
         slot_height,
         straight_length + taper_length,
         0,
         0,
         fan_width,
         fan_height);

    // Continue the full-size opening straight through the fan face.  Extending
    // the tapered loft itself would keep shifting its offset cross-section and
    // make the far-side wall too thin.
    translate([straight_length + taper_length - join_overlap, 0, 0])
        cube([2 * wall + join_overlap, fan_width, fan_height]);
}

difference() {
    outer_body();
    airflow_passage();
}
