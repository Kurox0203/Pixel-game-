// Voxel pilier du soleil — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Pilier du soleil (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [7.6, 8.8] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(3.4, 0.5, 3.4, 0x86664C, 0, 0.25, 0),
        b(2.8, 0.5, 2.8, 0xECCE8C, 0, 0.75, 0),
        b(2.2, 0.5, 2.2, 0xFAE4AE, 0, 1.25, 0),
        b(1.6, 3.4, 1.6, 0xECCE8C, 0, 3.2, 0),
        b(1.76, 0.3, 1.76, 0x86664C, 0, 2.35, 0),
        b(1.76, 0.3, 1.76, 0x86664C, 0, 4.2, 0),
        b(0.56, 0.95, 0.22, 0xFFC84E, 0, 3.3, 0.86),
        b(0.22, 0.8, 0.56, 0xE89640, 0.86, 3.3, 0),
        b(2.2, 0.6, 2.2, 0xE89640, 0, 5.2, 0),
        b(1.8, 0.36, 1.8, 0xFAE4AE, 0, 5.68, 0),
        b(1.25, 0.5, 1.25, 0xFFC84E, 0, 6.1, 0),
        b(0.82, 1.0, 0.82, 0xFFE8A4, 0, 6.85, 0),
        b(0.46, 0.75, 0.46, 0xFFC84E, 0, 7.7, 0),
        b(0.26, 0.62, 0.26, 0xE89640, -1.16, 4.85, 0.55),
        b(0.26, 0.62, 0.26, 0xE89640, 1.16, 4.85, 0.55),
    ];
    join(parts).named("desert_pilier_soleil")
}
