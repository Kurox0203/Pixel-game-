// Voxel stèle runique — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Royaume glacé — Stèle runique (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [3.0, 3.6] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(1.9, 0.4, 1.25, 0x4E608C, 0, 0.2, 0),
        b(1.55, 0.26, 1.0, 0xD0E2F2, 0, 0.53, 0),
        b(1.12, 2.2, 0.58, 0x768CB8, 0, 1.76, 0),
        b(1.28, 0.3, 0.68, 0xCEEBFC, 0, 3.0, 0),
        b(0.36, 0.95, 0.16, 0xBA9AF0, -0.18, 2.2, 0.37),
        b(0.72, 0.28, 0.16, 0xA0ECC6, 0.12, 1.65, 0.37),
    ];
    join(parts).named("glace_stelle_runique")
}
