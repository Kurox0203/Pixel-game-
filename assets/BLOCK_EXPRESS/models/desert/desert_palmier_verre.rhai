// Voxel palmier de verre — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Palmier de verre (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [4.8, 5.8] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(1.9, 0.3, 1.9, 0xC49A5C, 0, 0.15, 0),
        b(0.72, 1.8, 0.72, 0x8E6C4C, 0, 1.2, 0),
        b(0.62, 1.5, 0.62, 0x664E38, 0.24, 2.85, 0),
        b(0.5, 1.25, 0.5, 0x8E6C4C, 0.46, 4.22, 0),
        b(0.95, 0.38, 0.95, 0xFFE8A4, 0.46, 4.98, 0),
        b(3.0, 0.3, 0.9, 0x4AB0B2, -0.95, 4.82, 0.46),
        b(0.9, 0.3, 2.9, 0x4AB0B2, 0.46, 4.92, -0.85),
        b(1.9, 0.28, 0.8, 0xA0E2E8, 1.25, 4.82, 0.4),
        b(0.8, 0.28, 1.9, 0xA0E2E8, 0.46, 4.82, 1.0),
        b(0.34, 0.5, 0.34, 0xFFC84E, 0.46, 4.62, 0.28),
    ];
    join(parts).named("desert_palmier_verre")
}
