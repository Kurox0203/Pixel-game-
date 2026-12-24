// BLOCK EXPRESS — Pic de basalte (Monde volcanique), voxel GeoMeshy.
// Layered basalt spire with side shards, glowing tip and magma cracks.
const TITLE = "BLOCK EXPRESS · Pic de basalte";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(3.6, 0.8, 3.2, 0x302C3A, 0.0, 0.4, 0.0),
        bx(2.8, 0.7, 2.4, 0x4A4452, 0.0, 1.15, 0.0),
        bx(2.0, 0.6, 1.8, 0x6C6270, 0.0, 1.8, 0.0),
        bx(1.8, 1.5, 1.8, 0x4A4452, 0.0, 2.8, 0.0),
        bx(1.5, 1.4, 1.5, 0x6C6270, 0.0, 4.2, 0.0),
        bx(1.2, 1.2, 1.2, 0x4A4452, 0.0, 5.4, 0.0),
        bx(0.8, 1.0, 0.8, 0x302C3A, 0.0, 6.4, 0.0),
        bx(0.5, 0.6, 0.5, 0xFFA046, 0.0, 7.1, 0.0),
        bx(1.2, 1.8, 1.2, 0x4A4452, -1.8, 1.8, 0.3),
        bx(0.7, 0.8, 0.7, 0x6C6270, -1.8, 3.1, 0.3),
        bx(1.0, 1.4, 1.0, 0x302C3A, 1.7, 1.4, -0.2),
        bx(0.6, 0.7, 0.6, 0x6C6270, 1.7, 2.5, -0.2),
        bx(0.28, 0.9, 0.16, 0xE84A2C, 0.35, 3.0, 0.93),
        bx(0.3, 0.5, 0.16, 0xFA7E30, -0.4, 4.35, 0.78),
    ]).named("volcan_pic_basalte")
}
