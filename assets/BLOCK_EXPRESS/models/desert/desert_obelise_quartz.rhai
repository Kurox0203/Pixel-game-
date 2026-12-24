// Voxel obélisque de quartz — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Obélisque de quartz (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [8.2, 9.6] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(3.2, 0.5, 3.2, 0x86664C, 0, 0.25, 0),
        b(2.6, 0.45, 2.6, 0xECCE8C, 0, 0.72, 0),
        b(2.0, 0.45, 2.0, 0xFAE4AE, 0, 1.17, 0),
        b(1.55, 2.7, 1.55, 0xFAE4AE, 0, 2.7, 0),
        b(1.3, 2.1, 1.3, 0xA0E2E8, 0, 5.1, 0),
        b(1.0, 1.5, 1.0, 0xD2F4F6, 0, 6.9, 0),
        b(0.62, 0.95, 0.62, 0xA0E2E8, 0, 8.12, 0),
        b(0.88, 0.26, 0.22, 0xFFC84E, 0, 3.75, 0.8),
        b(0.6, 0.26, 0.22, 0xFFC84E, 0, 2.35, 0.8),
        b(0.22, 0.8, 0.55, 0x4AB0B2, 0.62, 4.4, 0),
        b(0.22, 0.55, 0.55, 0x4AB0B2, 0.62, 2.8, 0),
        b(0.28, 0.9, 0.24, 0xD2F4F6, 0, 5.4, 0.68),
        b(0.24, 0.55, 0.24, 0x4AB0B2, -0.68, 5.1, 0.0),
        b(0.42, 0.42, 0.42, 0xFFE8A4, 0, 8.85, 0),
        b(0.5, 0.35, 0.5, 0xFFC84E, 0.95, 1.0, 0.95),
    ];
    join(parts).named("desert_obelise_quartz")
}
