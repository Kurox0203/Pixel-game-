// Voxel cristal d'aurore — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Royaume glacé — Cristal d'aurore (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [6.5, 7.3] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(4.0, 0.4, 3.6, 0xD0E2F2, 0, 0.2, 0),
        b(3.3, 0.5, 3.0, 0x5692CC, 0, 0.65, 0),
        b(1.6, 2.8, 1.6, 0xA0ECC6, 0, 2.3, 0),
        b(0.55, 2.2, 0.24, 0xCEEBFC, -0.3, 2.5, 0.82),
        b(1.2, 2.0, 1.2, 0xCEEBFC, 0, 4.7, 0),
        b(0.7, 1.25, 0.7, 0xBA9AF0, 0, 6.3, 0),
        b(0.9, 2.0, 0.9, 0xBA9AF0, -1.45, 1.95, 0.35),
        b(0.5, 1.0, 0.5, 0xCEEBFC, -1.45, 3.45, 0.35),
        b(1.0, 2.4, 1.0, 0x5692CC, 1.4, 2.15, -0.3),
        b(0.56, 1.2, 0.56, 0xA0ECC6, 1.4, 3.95, -0.3),
        b(0.72, 1.6, 0.72, 0xA0ECC6, 0.35, 1.75, -1.25),
        b(0.4, 0.85, 0.4, 0xBA9AF0, 0.35, 2.98, -1.25),
        b(0.36, 0.95, 0.36, 0xBA9AF0, -0.95, 1.35, 1.25),
        b(0.34, 0.8, 0.34, 0xCEEBFC, 1.05, 1.28, 1.1),
        b(0.32, 0.62, 0.32, 0xA0ECC6, 0.05, 1.2, 1.42),
        b(0.24, 1.15, 1.1, 0x5692CC, 0.86, 4.5, 0),
        b(1.1, 0.36, 0.85, 0xF2F8FE, -1.25, 1.08, -0.45),
    ];
    join(parts).named("glace_cristal_aurore")
}
