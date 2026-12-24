// BLOCK EXPRESS — Lanterne de forge (Monde volcanique), voxel GeoMeshy.
// Six-box stacked forge lantern: iron foot and stem, dark cage, glowing lava core, cap and finial.
const TITLE = "BLOCK EXPRESS · Lanterne de forge";
const STYLE = "studio";

fn bx(w, h, d, color, x, y, z) { box(w, h, d, hx(color)).move(x, y, z) }

fn build() {
    join([
        bx(0.78, 0.25, 0.78, 0x5C5258, 0.0, 0.125, 0.0),
        bx(0.3, 0.9, 0.3, 0x5C5258, 0.0, 0.7, 0.0),
        bx(0.88, 0.26, 0.88, 0x302C3A, 0.0, 1.28, 0.0),
        bx(0.66, 0.78, 0.66, 0xFA7E30, 0.0, 1.76, 0.0),
        bx(0.98, 0.3, 0.98, 0x302C3A, 0.0, 2.26, 0.0),
        bx(0.38, 0.42, 0.38, 0x5C5258, 0.0, 2.62, 0.0),
    ]).named("volcan_lanterne_forge")
}
