// Voxel lanterne de caravane — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Lanterne de caravane (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [3.7, 4.4] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(1.15, 0.3, 1.15, 0x86664C, 0, 0.15, 0),
        b(0.42, 2.3, 0.42, 0x664E38, 0, 1.45, 0),
        b(0.6, 0.26, 0.6, 0xFFC84E, 0, 2.2, 0),
        b(0.88, 0.8, 0.88, 0xFFE8A4, 0, 3.0, 0),
        b(1.08, 0.3, 1.08, 0xE89640, 0, 3.55, 0),
        b(0.3, 0.36, 0.3, 0xFFC84E, 0, 3.88, 0),
    ];
    join(parts).named("desert_lanterne_caravane")
}
