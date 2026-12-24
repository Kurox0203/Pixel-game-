// BLOCK EXPRESS — Cascade de nuage (Îles célestes), voxel GeoMeshy.
// Floating cloud basin with a three-step sky waterfall, foam base and gold sparkles.
const TITLE = "BLOCK EXPRESS · Cascade de nuage";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(2.4, 0.8, 1.6, 0xDEE4F8, 0.5, 0.4, 1.5),
        bx(1.4, 0.55, 1.1, 0xFAE0EC, -0.4, 0.28, 2.0),
        bx(1.5, 1.2, 0.5, 0x9ED4FA, 0.5, 1.0, 1.45),
        bx(1.2, 1.2, 0.5, 0x68A6E4, 0.7, 1.9, 1.3),
        bx(1.7, 0.9, 0.6, 0x9ED4FA, 0.5, 2.7, 1.15),
        bx(4.6, 0.6, 3.0, 0xDEE4F8, 0.0, 2.8, 0.0),
        bx(5.4, 1.2, 3.6, 0xF6F2FC, 0.0, 3.5, 0.0),
        bx(1.9, 0.4, 1.3, 0x9ED4FA, 0.4, 4.25, 0.2),
        bx(0.8, 0.2, 0.5, 0xFFF6D6, 0.4, 4.5, 0.4),
        bx(2.1, 0.9, 1.6, 0xFAE0EC, 1.7, 3.95, 1.3),
        bx(1.8, 0.8, 1.5, 0xF6F2FC, -2.2, 3.9, 0.7),
        bx(1.8, 0.85, 1.4, 0xF6F2FC, 2.1, 3.85, -0.9),
        bx(2.0, 0.75, 1.4, 0xDEE4F8, -1.6, 3.8, -1.3),
        bx(0.4, 0.4, 0.4, 0xFAD878, -2.5, 4.55, 0.2),
        bx(0.32, 0.32, 0.32, 0xFFEEA8, 2.5, 4.5, -0.3),
    ]).named("celestes_cascade_nuage")
}
