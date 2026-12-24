// BLOCK EXPRESS — Arbre flottant (Îles célestes), voxel GeoMeshy.
// Ten-box voxel tree on a floating cloud plug, with layered canopy, pink blossom and gold fruit.
const TITLE = "BLOCK EXPRESS · Arbre flottant";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(2.2, 0.5, 2.2, 0xDEE4F8, 0.0, 0.25, 0.0),
        bx(1.9, 0.3, 1.9, 0xA4DCBE, 0.0, 0.65, 0.0),
        bx(0.62, 2.0, 0.62, 0x96785C, 0.0, 1.8, 0.0),
        bx(0.42, 1.0, 0.42, 0xC6A882, 0.0, 2.85, 0.0),
        bx(1.3, 0.35, 0.42, 0x96785C, 0.55, 2.95, 0.0),
        bx(2.5, 0.9, 2.5, 0xA4DCBE, 0.0, 3.65, 0.0),
        bx(1.8, 0.8, 1.8, 0xCAF0D8, 0.0, 4.35, 0.0),
        bx(1.2, 0.6, 1.2, 0xA4DCBE, 0.0, 4.9, 0.0),
        bx(0.42, 0.8, 0.42, 0xCAF0D8, -1.25, 3.25, 0.65),
        bx(0.5, 0.42, 0.5, 0xFAE0EC, 0.95, 4.25, 0.8),
    ]).named("celestes_arbre_flottant")
}
