// BLOCK EXPRESS — Borne de vent (Îles célestes), voxel GeoMeshy.
// Six-box voxel wind marker: stone foot, wooden post, sky-blue windsock and gold finial.
const TITLE = "BLOCK EXPRESS · Borne de vent";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(0.95, 0.25, 0.95, 0xDEE4F8, 0.0, 0.125, 0.0),
        bx(0.45, 0.8, 0.45, 0x96785C, 0.0, 0.65, 0.0),
        bx(0.34, 1.15, 0.34, 0x9ED4FA, 0.0, 1.62, 0.0),
        bx(0.95, 0.36, 0.36, 0x9ED4FA, 0.55, 2.05, 0.0),
        bx(0.7, 0.3, 0.3, 0x68A6E4, 1.1, 2.05, 0.0),
        bx(0.38, 0.38, 0.38, 0xFFEEA8, 0.0, 2.38, 0.0),
    ]).named("celestes_borne_vent")
}
