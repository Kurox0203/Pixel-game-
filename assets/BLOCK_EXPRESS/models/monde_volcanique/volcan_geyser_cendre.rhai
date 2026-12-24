// BLOCK EXPRESS — Geyser de cendres (Monde volcanique), voxel GeoMeshy.
// Stepped basalt cone with glowing vent, voxel ash plume and floating embers.
const TITLE = "BLOCK EXPRESS · Geyser de cendres";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(3.4, 0.6, 3.4, 0x302C3A, 0.0, 0.3, 0.0),
        bx(2.6, 0.7, 2.6, 0x4A4452, 0.0, 0.95, 0.0),
        bx(1.8, 0.7, 1.8, 0x6C6270, 0.0, 1.65, 0.0),
        bx(1.2, 0.5, 1.2, 0x302C3A, 0.0, 2.25, 0.0),
        bx(0.8, 0.18, 0.8, 0xFFA046, 0.0, 2.58, 0.0),
        bx(0.9, 0.8, 0.9, 0x806E7E, 0.0, 3.0, 0.0),
        bx(1.1, 0.7, 1.1, 0x806E7E, 0.0, 3.8, 0.0),
        bx(0.8, 0.7, 0.8, 0x6C6270, 0.0, 4.6, 0.0),
        bx(0.68, 0.6, 0.68, 0x806E7E, -0.8, 4.1, 0.3),
        bx(0.62, 0.55, 0.62, 0x806E7E, 0.85, 4.5, -0.2),
        bx(0.34, 0.34, 0.34, 0xFFBA48, -0.9, 3.2, 0.45),
        bx(0.32, 0.32, 0.32, 0xFA7E30, 0.95, 5.2, -0.25),
        bx(0.3, 0.7, 0.16, 0xE84A2C, 0.65, 0.95, 1.25),
        bx(0.28, 0.55, 0.16, 0xFA7E30, -0.7, 1.65, 0.82),
        bx(0.26, 0.4, 0.16, 0xE84A2C, 0.2, 0.55, 1.72),
    ]).named("volcan_geyser_cendre")
}
