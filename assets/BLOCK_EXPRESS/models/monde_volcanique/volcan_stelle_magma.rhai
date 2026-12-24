// BLOCK EXPRESS — Stèle de magma (Monde volcanique), voxel GeoMeshy.
// Six-box basalt stele on a plinth with two glowing magma runes.
const TITLE = "BLOCK EXPRESS · Stèle de magma";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(1.15, 0.3, 0.85, 0x302C3A, 0.0, 0.15, 0.0),
        bx(0.95, 0.3, 0.72, 0x4A4452, 0.0, 0.45, 0.0),
        bx(0.72, 1.8, 0.36, 0x302C3A, 0.0, 1.5, 0.0),
        bx(0.95, 0.32, 0.48, 0x6C6270, 0.0, 2.56, 0.0),
        bx(0.3, 0.62, 0.08, 0xE84A2C, 0.0, 1.92, 0.2),
        bx(0.24, 0.24, 0.08, 0xFA7E30, 0.0, 1.3, 0.2),
    ]).named("volcan_stelle_magma")
}
