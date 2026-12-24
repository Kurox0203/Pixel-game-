// Voxel arche de grès — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Arche de grès (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.5, 6.6] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(5.8, 0.5, 2.2, 0x86664C, 0, 0.25, 0),
        b(1.7, 0.5, 1.9, 0xBA9268, -2.05, 0.75, 0),
        b(1.7, 0.5, 1.9, 0xBA9268, 2.05, 0.75, 0),
        b(1.15, 3.6, 1.3, 0xBA9268, -2.05, 2.8, 0),
        b(1.15, 3.6, 1.3, 0xBA9268, 2.05, 2.8, 0),
        b(0.56, 2.6, 0.2, 0xFAE4AE, -2.05, 2.8, 0.68),
        b(0.56, 2.6, 0.2, 0xFAE4AE, 2.05, 2.8, 0.68),
        b(0.28, 2.4, 1.16, 0x86664C, -1.52, 2.75, 0),
        b(0.28, 2.4, 1.16, 0x86664C, 1.52, 2.75, 0),
        b(1.5, 0.42, 1.6, 0xE89640, -2.05, 4.8, 0),
        b(1.5, 0.42, 1.6, 0xE89640, 2.05, 4.8, 0),
        b(5.7, 0.8, 1.4, 0xBA9268, 0, 5.4, 0),
        b(4.9, 0.42, 1.6, 0xFAE4AE, 0, 6.0, 0),
        b(0.9, 0.95, 0.26, 0xE89640, 0, 5.4, 0.8),
        b(0.32, 0.32, 0.2, 0xFFC84E, 0, 5.4, 0.98),
    ];
    join(parts).named("desert_arche_gres")
}
