// Voxel pic de glacier — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Royaume glacé — Pic de glacier (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [8.8, 9.8] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(4.3, 0.45, 4.3, 0xD0E2F2, 0, 0.225, 0),
        b(3.5, 0.5, 3.5, 0x768CB8, 0, 0.7, 0),
        b(3.0, 0.6, 3.0, 0x5692CC, 0, 1.25, 0),
        b(2.2, 2.8, 2.2, 0x84CEF4, 0, 2.95, 0),
        b(1.7, 2.2, 1.7, 0xCEEBFC, 0, 5.45, 0),
        b(1.5, 0.35, 1.5, 0x84CEF4, 0, 6.68, 0),
        b(1.2, 1.6, 1.2, 0x84CEF4, 0, 7.5, 0),
        b(0.7, 1.1, 0.7, 0xF2F8FE, 0, 8.82, 0),
        b(1.15, 2.5, 1.15, 0xCEEBFC, -1.65, 2.8, 0.25),
        b(0.55, 1.35, 0.55, 0xF2F8FE, -1.9, 4.55, 0.25),
        b(1.05, 2.1, 1.05, 0x84CEF4, 1.6, 2.6, -0.25),
        b(0.52, 1.2, 0.52, 0xCEEBFC, 1.8, 4.1, -0.25),
        b(0.85, 1.7, 0.85, 0x5692CC, 0.2, 2.2, -1.6),
        b(0.6, 2.0, 0.22, 0x5692CC, 0, 3.1, 1.12),
        b(0.34, 1.5, 0.24, 0xCEEBFC, -0.55, 3.2, 1.0),
        b(1.0, 0.34, 0.86, 0xF2F8FE, -1.6, 4.12, 0.25),
        b(0.95, 0.32, 0.82, 0xF2F8FE, 1.55, 3.78, -0.25),
    ];
    join(parts).named("glace_pic_glacier")
}
