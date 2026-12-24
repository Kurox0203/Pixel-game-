// Voxel flèche de quartz — remake GeoMeshy, 1 unité = 1 stud, Y up, +Z face.
const TITLE = "Désert — Flèche de cristal (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [7.5, 9.0] };

fn b(w, h, d, c, x, y, z) { box(w, h, d, hx(c)).move(x, y, z) }

fn build() {
    let parts = [
        b(4.6, 0.5, 4.6, 0x86664C, 0, 0.25, 0),
        b(3.8, 0.6, 3.8, 0xBA9268, 0, 0.8, 0),
        b(3.0, 0.5, 3.0, 0xC49A5C, 0, 1.35, 0),
        b(2.0, 2.6, 2.0, 0xA0E2E8, 0, 2.9, 0),
        b(0.8, 2.2, 0.22, 0xD2F4F6, 0, 3.0, 1.05),
        b(0.22, 2.0, 1.2, 0x4AB0B2, -1.05, 2.85, 0),
        b(1.6, 1.1, 1.6, 0xA0E2E8, 0, 4.75, 0),
        b(1.2, 1.9, 1.2, 0xD2F4F6, 0, 6.2, 0),
        b(0.7, 1.5, 0.7, 0xA0E2E8, 0, 7.85, 0),
        b(0.62, 1.9, 0.62, 0xD2F4F6, -1.25, 2.0, 0.35),
        b(0.52, 1.3, 0.52, 0xA0E2E8, 1.2, 1.7, -0.3),
        b(0.75, 1.5, 0.75, 0x4AB0B2, 0.3, 2.3, -0.9),
        b(0.34, 0.34, 0.3, 0xFFE8A4, 0.4, 4.65, 0.86),
        b(0.5, 0.4, 0.5, 0xFFC84E, -1.2, 1.05, 1.05),
        b(0.42, 0.3, 0.42, 0xFFC84E, 1.15, 1.0, 1.0),
    ];
    join(parts).named("desert_cristal_spire")
}
