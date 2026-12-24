// BLOCK EXPRESS — Arche d'obsidienne (Monde volcanique), voxel GeoMeshy.
// Dark obsidian arch on a stepped basalt plinth, lava inlays and glowing keystone.
const TITLE = "BLOCK EXPRESS · Arche d'obsidienne";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(5.6, 0.5, 2.4, 0x302C3A, 0.0, 0.25, 0.0),
        bx(4.6, 0.45, 2.0, 0x4A4452, 0.0, 0.72, 0.0),
        bx(1.35, 1.2, 1.6, 0x2E2840, -1.95, 1.55, 0.0),
        bx(1.2, 1.1, 1.5, 0x302C3A, -1.95, 2.7, 0.0),
        bx(1.1, 1.0, 1.4, 0x2E2840, -1.95, 3.75, 0.0),
        bx(1.0, 0.9, 1.3, 0x4A4452, -1.95, 4.7, 0.0),
        bx(1.35, 1.2, 1.6, 0x2E2840, 1.95, 1.55, 0.0),
        bx(1.2, 1.1, 1.5, 0x302C3A, 1.95, 2.7, 0.0),
        bx(1.1, 1.0, 1.4, 0x2E2840, 1.95, 3.75, 0.0),
        bx(1.0, 0.9, 1.3, 0x4A4452, 1.95, 4.7, 0.0),
        bx(4.8, 0.9, 1.6, 0x2E2840, 0.0, 5.45, 0.0),
        bx(3.6, 0.65, 1.45, 0x302C3A, 0.0, 6.2, 0.0),
        bx(2.2, 0.5, 1.3, 0x2E2840, 0.0, 6.78, 0.0),
        bx(0.7, 0.7, 0.4, 0xFFA046, 0.0, 5.45, 0.82),
        bx(0.22, 0.75, 0.14, 0xE84A2C, -1.95, 2.8, 0.74),
        bx(0.22, 0.55, 0.14, 0xFA7E30, 1.95, 3.8, 0.68),
    ]).named("volcan_arche_obsidienne")
}
