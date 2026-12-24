// Voxel dune dorée — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Dune dorée (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [2.0, 2.8] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(4.5, 0.35, 3.5, 0xC49A5C, 0, 0.175, 0),
        b(3.9, 0.5, 2.9, 0xECCE8C, 0.1, 0.6, 0),
        b(3.1, 0.5, 2.3, 0xFAE4AE, 0.35, 1.1, 0),
        b(2.2, 0.45, 1.6, 0xECCE8C, 0.6, 1.55, 0),
        b(1.3, 0.35, 1.0, 0xFAE4AE, 0.8, 1.95, 0),
        b(1.2, 0.4, 0.85, 0xC49A5C, -1.55, 0.6, 0.55),
        b(0.34, 1.3, 0.34, 0xA0E2E8, -1.05, 1.6, 0.65),
        b(0.3, 0.85, 0.3, 0xD2F4F6, 0.0, 2.0, 0.72),
        b(0.52, 0.36, 0.52, 0xE89640, 1.45, 0.93, -0.55),
        b(0.3, 0.26, 0.3, 0xFFC84E, -0.55, 1.28, 1.05),
    ];
    join(parts).named("desert_dune_doree")
}
