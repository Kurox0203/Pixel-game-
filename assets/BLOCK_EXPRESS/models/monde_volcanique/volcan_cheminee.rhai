// BLOCK EXPRESS — Cheminée de lave (Monde volcanique), voxel GeoMeshy.
// Stepped basalt chimney with obsidian rim, glowing magma throat, lava seams and ash puffs.
const TITLE = "BLOCK EXPRESS · Cheminée de lave";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(3.0, 0.8, 3.0, 0x302C3A, 0.0, 0.4, 0.0),
        bx(2.4, 0.7, 2.4, 0x4A4452, 0.0, 1.15, 0.0),
        bx(1.8, 1.8, 1.8, 0x6C6270, 0.0, 2.4, 0.0),
        bx(1.5, 1.2, 1.5, 0x4A4452, 0.0, 3.6, 0.0),
        bx(1.2, 0.9, 1.2, 0x302C3A, 0.0, 4.6, 0.0),
        bx(1.55, 0.35, 1.55, 0x2E2840, 0.0, 5.2, 0.0),
        bx(0.9, 0.25, 0.9, 0xE84A2C, 0.0, 5.48, 0.0),
        bx(0.5, 0.3, 0.5, 0xFFA046, 0.0, 5.75, 0.0),
        bx(0.4, 1.0, 0.14, 0xE84A2C, 0.25, 2.45, 0.92),
        bx(0.3, 0.7, 0.14, 0xFA7E30, -0.3, 3.65, 0.78),
        bx(0.25, 0.55, 0.14, 0xFA7E30, 0.75, 1.15, 1.22),
        bx(0.6, 0.5, 0.6, 0x806E7E, 0.3, 6.4, 0.0),
        bx(0.4, 0.4, 0.4, 0x806E7E, -0.25, 7.05, 0.2),
        bx(0.28, 0.28, 0.28, 0xFFBA48, 0.75, 6.05, 0.4),
        bx(0.26, 0.26, 0.26, 0xFA7E30, -0.65, 5.95, -0.35),
    ]).named("volcan_cheminee")
}
