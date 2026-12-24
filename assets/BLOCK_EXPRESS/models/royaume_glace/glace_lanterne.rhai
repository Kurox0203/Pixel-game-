// Voxel lanterne des Cimes — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Royaume glacé — Lanterne des Cimes (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [3.8, 4.3] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(1.2, 0.35, 1.2, 0x4E608C, 0, 0.175, 0),
        b(0.42, 2.3, 0.42, 0x584844, 0, 1.5, 0),
        b(0.64, 0.26, 0.64, 0xF0D684, 0, 2.25, 0),
        b(0.86, 0.8, 0.86, 0xDCF6FF, 0, 3.0, 0),
        b(1.12, 0.3, 1.12, 0xCEEBFC, 0, 3.55, 0),
        b(0.34, 0.36, 0.34, 0xF2F8FE, 0, 3.88, 0),
    ];
    join(parts).named("glace_lanterne")
}
