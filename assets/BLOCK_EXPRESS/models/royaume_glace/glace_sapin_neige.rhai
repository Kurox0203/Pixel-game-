// Voxel sapin de neige — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Royaume glacé — Sapin de neige (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.0, 5.6] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(2.4, 0.3, 2.4, 0xD0E2F2, 0, 0.15, 0),
        b(0.65, 1.3, 0.65, 0x584844, 0, 0.95, 0),
        b(2.8, 1.0, 2.8, 0x5692CC, 0, 2.0, 0),
        b(2.92, 0.28, 2.92, 0xF2F8FE, 0, 2.53, 0),
        b(2.2, 0.9, 2.2, 0x84CEF4, 0, 3.0, 0),
        b(2.32, 0.24, 2.32, 0xF2F8FE, 0, 3.55, 0),
        b(1.5, 0.8, 1.5, 0xCEEBFC, 0, 3.96, 0),
        b(1.62, 0.22, 1.62, 0xF2F8FE, 0, 4.46, 0),
        b(0.55, 0.62, 0.55, 0xF2F8FE, 0, 4.86, 0),
        b(0.36, 0.36, 0.24, 0xF0D684, 0, 3.92, 0.68),
    ];
    join(parts).named("glace_sapin_neige")
}
