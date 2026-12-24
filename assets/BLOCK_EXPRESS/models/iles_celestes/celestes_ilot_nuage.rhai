// BLOCK EXPRESS — Îlot de nuage (Îles célestes), voxel GeoMeshy.
// Repaint of the old 5-block gray-box islet: layered cloud, pink underside, floating tree and star.
const TITLE = "BLOCK EXPRESS · Îlot de nuage";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(5.8, 0.7, 4.6, 0xDEE4F8, 0.0, 0.35, 0.0),
        bx(6.2, 1.1, 5.0, 0xF6F2FC, 0.0, 1.2, 0.0),
        bx(2.2, 0.8, 2.0, 0xFAE0EC, 2.0, 0.85, 1.8),
        bx(1.6, 0.7, 1.6, 0xFAE0EC, -2.2, 0.8, -1.5),
        bx(2.4, 1.0, 1.6, 0xF6F2FC, 1.6, 1.85, 2.1),
        bx(2.0, 0.9, 2.0, 0xDEE4F8, -2.5, 1.8, 0.8),
        bx(1.8, 0.8, 1.8, 0xF6F2FC, 2.7, 1.75, -0.9),
        bx(2.4, 0.9, 1.6, 0xDEE4F8, -1.0, 1.8, -2.2),
        bx(3.4, 0.8, 2.6, 0xF6F2FC, -0.3, 2.35, 0.2),
        bx(2.0, 0.7, 2.0, 0xFAE0EC, 0.8, 2.75, 0.8),
        bx(1.4, 0.5, 1.2, 0xF6F2FC, -2.2, 2.55, -0.4),
        bx(0.5, 1.2, 0.5, 0x96785C, -0.6, 3.2, 0.0),
        bx(1.8, 0.7, 1.8, 0xA4DCBE, -0.6, 3.9, 0.0),
        bx(1.2, 0.6, 1.2, 0xCAF0D8, -0.6, 4.45, 0.0),
        bx(0.45, 0.45, 0.45, 0xFFEEA8, 1.1, 3.3, 0.6),
    ]).named("celestes_ilot_nuage")
}
