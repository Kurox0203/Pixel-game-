// BLOCK EXPRESS — Bloc de lave (Monde volcanique), voxel GeoMeshy.
// Chunky cooled basalt boulder with stepped chunks, glowing cracks, top vent and embers.
const TITLE = "BLOCK EXPRESS · Bloc de lave";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(3.2, 1.0, 2.8, 0x302C3A, 0.0, 0.5, 0.0),
        bx(2.8, 1.2, 2.4, 0x4A4452, 0.0, 1.45, 0.0),
        bx(2.0, 0.8, 1.8, 0x6C6270, 0.0, 2.4, 0.0),
        bx(1.2, 1.4, 1.4, 0x4A4452, -1.8, 0.9, 0.4),
        bx(1.0, 1.2, 1.2, 0x302C3A, 1.8, 0.8, -0.3),
        bx(1.4, 0.9, 0.85, 0x6C6270, 0.3, 0.55, 1.6),
        bx(0.3, 1.0, 0.16, 0xE84A2C, 0.2, 1.5, 1.28),
        bx(0.9, 0.16, 0.16, 0xFA7E30, -0.6, 1.05, 1.3),
        bx(0.22, 0.8, 0.16, 0xFA7E30, 1.0, 0.95, 1.22),
        bx(0.7, 0.16, 0.7, 0xFFA046, 0.0, 2.86, 0.0),
        bx(0.25, 0.7, 0.14, 0xE84A2C, -1.85, 1.05, 1.12),
        bx(0.35, 0.35, 0.35, 0xFA7E30, -0.8, 3.05, 0.5),
        bx(0.28, 0.28, 0.28, 0xFFBA48, 0.9, 3.25, -0.4),
        bx(0.5, 0.6, 0.5, 0x302C3A, -2.4, 0.3, -1.0),
        bx(0.4, 0.45, 0.4, 0x4A4452, 2.2, 0.25, 1.0),
    ]).named("volcan_bloc_lave")
}
