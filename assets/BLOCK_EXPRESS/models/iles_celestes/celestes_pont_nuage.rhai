// BLOCK EXPRESS — Pont de nuage (Îles célestes), voxel GeoMeshy.
// Floating cloud bridge: stepped deck, gold rails, cloud puffs and a hanging star.
const TITLE = "BLOCK EXPRESS · Pont de nuage";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(2.0, 0.8, 2.4, 0xDEE4F8, -3.4, 0.4, 0.0),
        bx(2.0, 0.8, 2.4, 0xDEE4F8, 3.4, 0.4, 0.0),
        bx(1.6, 0.7, 1.6, 0xFAE0EC, -3.8, 1.05, 0.9),
        bx(1.6, 0.7, 1.6, 0xF6F2FC, 3.8, 1.05, -0.9),
        bx(1.4, 0.5, 2.2, 0xF6F2FC, -3.1, 0.95, 0.0),
        bx(1.4, 0.5, 2.2, 0xFAE0EC, 3.1, 0.95, 0.0),
        bx(5.0, 0.6, 2.0, 0xF6F2FC, 0.0, 1.5, 0.0),
        bx(3.6, 0.16, 0.8, 0x9ED4FA, 0.0, 1.88, 0.0),
        bx(0.3, 0.9, 0.3, 0xFAD878, -2.1, 2.2, 0.85),
        bx(0.3, 0.9, 0.3, 0xFAD878, -2.1, 2.2, -0.85),
        bx(0.3, 0.9, 0.3, 0xFAD878, 2.1, 2.2, 0.85),
        bx(0.3, 0.9, 0.3, 0xFAD878, 2.1, 2.2, -0.85),
        bx(4.8, 0.2, 0.2, 0xFFEEA8, 0.0, 2.55, 0.85),
        bx(4.8, 0.2, 0.2, 0xFFEEA8, 0.0, 2.55, -0.85),
        bx(0.5, 0.5, 0.5, 0xFFF6D6, 0.0, 0.65, 0.0),
    ]).named("celestes_pont_nuage")
}
