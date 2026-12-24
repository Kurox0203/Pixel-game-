// BLOCK EXPRESS — Cristal de soufre (Monde volcanique), voxel GeoMeshy.
// Yellow sulfur crystal cluster on basalt, stepped shards and bright lava-light tips.
const TITLE = "BLOCK EXPRESS · Cristal de soufre";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(4.0, 0.7, 3.8, 0x302C3A, 0.0, 0.35, 0.0),
        bx(3.0, 0.55, 2.8, 0x4A4452, 0.0, 0.95, 0.0),
        bx(1.9, 1.4, 1.9, 0xE8D656, 0.0, 1.95, 0.0),
        bx(1.5, 1.3, 1.5, 0xE8D656, 0.0, 3.3, 0.0),
        bx(1.1, 1.2, 1.1, 0xFFBA48, 0.0, 4.55, 0.0),
        bx(0.65, 0.9, 0.65, 0xFFBA48, 0.0, 5.55, 0.0),
        bx(1.0, 0.9, 1.0, 0xE8D656, -1.75, 1.55, 0.55),
        bx(0.75, 0.9, 0.75, 0xFFBA48, -1.75, 2.45, 0.55),
        bx(0.5, 0.65, 0.5, 0xFFA046, -1.75, 3.2, 0.55),
        bx(0.9, 0.8, 0.9, 0xE8D656, 1.7, 1.5, -0.5),
        bx(0.65, 0.8, 0.65, 0xFFBA48, 1.7, 2.3, -0.5),
        bx(0.45, 0.55, 0.45, 0xFFA046, 1.7, 2.95, -0.5),
        bx(0.55, 0.8, 0.55, 0xE8D656, 0.9, 1.25, 1.35),
        bx(0.45, 0.65, 0.45, 0xFFBA48, -0.95, 1.2, -1.35),
        bx(0.3, 0.3, 0.3, 0xFFF0A0, -2.8, 1.55, 0.3),
        bx(0.3, 0.3, 0.3, 0xFA7E30, 2.6, 1.45, -0.4),
    ]).named("volcan_cristal_soufre")
}
