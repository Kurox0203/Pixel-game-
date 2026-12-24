// Voxel arche de givre — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Royaume glacé — Arche de givre (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.8, 6.8] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(5.8, 0.4, 2.2, 0xF2F8FE, 0, 0.2, 0),
        b(1.8, 0.5, 1.8, 0x5692CC, -2.1, 0.65, 0),
        b(1.8, 0.5, 1.8, 0x5692CC, 2.1, 0.65, 0),
        b(1.15, 3.6, 1.3, 0x84CEF4, -2.1, 2.7, 0),
        b(1.15, 3.6, 1.3, 0x84CEF4, 2.1, 2.7, 0),
        b(0.5, 2.8, 0.2, 0xCEEBFC, -2.1, 2.7, 0.68),
        b(0.5, 2.8, 0.2, 0xCEEBFC, 2.1, 2.7, 0.68),
        b(0.3, 2.5, 1.16, 0x5692CC, -1.52, 2.65, 0),
        b(0.3, 2.5, 1.16, 0x5692CC, 1.52, 2.65, 0),
        b(5.5, 1.0, 1.4, 0xCEEBFC, 0, 5.0, 0),
        b(4.2, 0.5, 1.55, 0x84CEF4, 0, 5.75, 0),
        b(2.6, 0.35, 1.65, 0xF2F8FE, 0, 6.18, 0),
        b(0.82, 0.82, 0.26, 0x5692CC, 0, 5.0, 0.8),
        b(0.34, 1.05, 0.34, 0xCEEBFC, -1.5, 4.25, 0.42),
        b(0.3, 0.82, 0.3, 0xF2F8FE, 0, 4.38, 0.42),
        b(0.34, 0.95, 0.34, 0xCEEBFC, 1.5, 4.3, 0.42),
        b(0.42, 0.42, 0.2, 0xA0ECC6, -2.1, 3.6, 0.8),
        b(0.42, 0.42, 0.2, 0xA0ECC6, 2.1, 3.6, 0.8),
    ];
    join(parts).named("glace_arche_givre")
}
