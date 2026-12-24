// BLOCK EXPRESS — Arche du ciel (Îles célestes), voxel GeoMeshy.
// Layered cloud arch with gold star, stepped base and hanging golden ribbons.
const TITLE = "BLOCK EXPRESS · Arche du ciel";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(6.0, 0.6, 3.0, 0xDEE4F8, 0.0, 0.3, 0.0),
        bx(5.0, 0.6, 2.6, 0xF6F2FC, 0.0, 0.9, 0.0),
        bx(1.4, 1.5, 1.8, 0xF6F2FC, -2.1, 1.95, 0.0),
        bx(1.2, 1.2, 1.6, 0xFAE0EC, -2.1, 3.25, 0.0),
        bx(1.2, 1.0, 1.6, 0xF6F2FC, -2.1, 4.3, 0.0),
        bx(1.4, 1.5, 1.8, 0xF6F2FC, 2.1, 1.95, 0.0),
        bx(1.2, 1.2, 1.6, 0xFAE0EC, 2.1, 3.25, 0.0),
        bx(1.2, 1.0, 1.6, 0xF6F2FC, 2.1, 4.3, 0.0),
        bx(4.6, 0.9, 1.8, 0xF6F2FC, 0.0, 5.15, 0.0),
        bx(3.4, 0.7, 1.6, 0xFAE0EC, 0.0, 5.85, 0.0),
        bx(2.0, 0.6, 1.4, 0xF6F2FC, 0.0, 6.4, 0.0),
        bx(1.5, 0.38, 0.42, 0xFFEEA8, 0.0, 7.05, 0.0),
        bx(0.38, 1.5, 0.42, 0xFFEEA8, 0.0, 7.05, 0.0),
        bx(0.65, 0.65, 0.55, 0xFFF6D6, 0.0, 7.05, 0.0),
        bx(0.25, 0.9, 0.25, 0xFAD878, -1.0, 4.2, 1.0),
        bx(0.25, 0.7, 0.25, 0xFAD878, 1.0, 4.3, 1.0),
    ]).named("celestes_arche_ciel")
}
