// Voxel cactus de verre — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Cactus de verre (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [3.0, 3.8] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(2.1, 0.3, 2.1, 0xC49A5C, 0, 0.15, 0),
        b(0.9, 1.7, 0.9, 0x4AB0B2, 0, 1.15, 0),
        b(0.68, 1.25, 0.68, 0xD2F4F6, 0, 2.6, 0),
        b(0.62, 0.36, 0.46, 0x4AB0B2, -0.72, 1.55, 0),
        b(0.46, 1.15, 0.46, 0xA0E2E8, -1.0, 2.25, 0),
        b(0.44, 0.95, 0.44, 0x4AB0B2, 0.62, 1.85, 0.12),
    ];
    join(parts).named("desert_cactus_verre")
}
