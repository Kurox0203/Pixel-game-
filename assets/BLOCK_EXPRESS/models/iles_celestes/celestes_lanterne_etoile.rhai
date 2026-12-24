// BLOCK EXPRESS — Lanterne étoilée (Îles célestes), voxel GeoMeshy.
// Six-box voxel lantern: stepped base, glowing star core, cloud roof and gold finial.
const TITLE = "BLOCK EXPRESS · Lanterne étoilée";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(0.85, 0.25, 0.85, 0x96785C, 0.0, 0.125, 0.0),
        bx(0.32, 1.35, 0.32, 0x96785C, 0.0, 0.9, 0.0),
        bx(0.86, 0.86, 0.86, 0xFFF6D6, 0.0, 1.95, 0.0),
        bx(1.05, 0.3, 1.05, 0xF6F2FC, 0.0, 2.53, 0.0),
        bx(0.55, 0.32, 0.55, 0xFAE0EC, 0.0, 2.84, 0.0),
        bx(0.36, 0.36, 0.36, 0xFFEEA8, 0.0, 3.18, 0.0),
    ]).named("celestes_lanterne_etoile")
}
