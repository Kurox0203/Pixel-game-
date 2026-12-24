// Voxel bloc gelé — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Royaume glacé — Bloc gelé (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [3.8, 4.5] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(4.2, 0.5, 3.4, 0x4E608C, 0, 0.25, 0),
        b(3.8, 0.35, 3.0, 0xD0E2F2, 0, 0.675, 0),
        b(3.0, 1.3, 2.4, 0x84CEF4, 0, 1.5, 0),
        b(2.6, 1.0, 2.0, 0xCEEBFC, 0, 2.65, 0),
        b(1.9, 0.7, 1.5, 0x84CEF4, 0, 3.5, 0),
        b(1.4, 0.3, 1.1, 0xF2F8FE, 0, 4.0, 0),
        b(1.6, 1.0, 0.24, 0xCEEBFC, 0, 2.0, 1.2),
        b(0.24, 0.95, 1.4, 0x5692CC, 1.55, 1.85, 0),
        b(0.8, 0.24, 0.22, 0xF2F8FE, -0.3, 2.38, 1.08),
        b(0.9, 0.24, 0.22, 0x5692CC, 0.5, 1.25, 1.22),
        b(0.6, 0.5, 0.6, 0x5692CC, -1.65, 0.95, 1.2),
        b(0.55, 0.45, 0.55, 0x84CEF4, 1.65, 0.92, 1.15),
        b(0.3, 0.95, 0.3, 0xCEEBFC, -1.0, 1.75, -1.05),
        b(0.3, 0.75, 0.3, 0x84CEF4, 0.95, 1.65, -1.05),
        b(0.85, 0.3, 0.7, 0xF2F8FE, -0.7, 3.78, 0.35),
        b(0.36, 0.36, 0.3, 0xA0ECC6, 0.55, 2.85, 1.08),
    ];
    join(parts).named("glace_bloc_gele")
}
