// BLOCK EXPRESS — Cloche de vent décorative (Îles célestes), voxel GeoMeshy.
// Six-box wind bell: wooden post and arm, gold bell with star lip and glowing clapper.
const TITLE = "BLOCK EXPRESS · Cloche de vent (décor)";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(0.42, 2.1, 0.42, 0x96785C, 0.0, 1.05, 0.0),
        bx(1.55, 0.32, 0.32, 0xFAD878, 0.45, 2.08, 0.0),
        bx(0.26, 0.32, 0.26, 0x96785C, 0.85, 1.82, 0.0),
        bx(0.78, 0.78, 0.78, 0xFAD878, 0.85, 1.28, 0.0),
        bx(0.98, 0.22, 0.98, 0xFFEEA8, 0.85, 0.82, 0.0),
        bx(0.34, 0.38, 0.34, 0xFFF6D6, 0.85, 0.52, 0.0),
    ]).named("celestes_cloche_decor")
}
