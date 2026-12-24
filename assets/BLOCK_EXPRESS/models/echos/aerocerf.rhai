// Aerocerf — cerf ailé des Îles célestes (voxel GeoMeshy).
// Epic, budget max 1000 tris (cible 750). 61 boîtes = 732 tris.
const TITLE = "Aerocerf — cerf ailé voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0xF6ECF4;
const ACCENT = 0xD6E0FA;
const WING = 0xE6ECFF;
const LAVENDER = 0xC8B8E8;
const ANTLER = 0xFAE4A0;
const EYE = 0xA06ECE;
const DARK = 0x8C78A8;
const WHITE = 0xFFFFFF;

fn build() {
    let parts = [];
    // Torse, poitrail et arrière-train.
    parts.push(box(2.0, 1.5, 3.0, BODY).move(0, 2.55, -0.15));
    parts.push(box(1.6, 0.9, 0.5, ACCENT).move(0, 2.65, 1.25));
    parts.push(box(1.5, 0.35, 2.2, LAVENDER).move(0, 1.85, -0.1));
    parts.push(box(1.7, 1.3, 0.8, BODY).move(0, 2.5, -1.6));
    // Cou et tête.
    parts.push(box(0.95, 1.1, 0.9, BODY).move(0, 3.45, 1.05));
    parts.push(box(0.9, 0.85, 0.85, BODY).move(0, 3.95, 1.35));
    parts.push(box(1.35, 1.15, 1.5, BODY).move(0, 4.3, 1.85));
    parts.push(box(0.75, 0.6, 0.65, ACCENT).move(0, 4.08, 2.68));
    parts.push(box(0.28, 0.22, 0.18, DARK).move(0, 4.12, 3.02));
    for s in [-1, 1] {
        parts.push(box(0.24, 0.28, 0.12, EYE).move(s * 0.42, 4.4, 2.58));
        parts.push(box(0.09, 0.09, 0.09, WHITE).move(s * 0.36, 4.47, 2.65).glowing());
        parts.push(box(0.36, 0.55, 0.3, BODY).move(s * 0.72, 4.92, 1.65));
        parts.push(box(0.2, 0.32, 0.14, LAVENDER).move(s * 0.72, 4.92, 1.82));
        // Bois dorés ramifiés.
        parts.push(box(0.26, 0.9, 0.26, ANTLER).move(s * 0.35, 5.2, 1.75));
        parts.push(box(0.24, 0.85, 0.24, ANTLER).move(s * 0.55, 5.95, 1.7));
        parts.push(box(0.2, 0.65, 0.2, ANTLER).move(s * 0.85, 6.35, 1.68));
        parts.push(box(0.2, 0.55, 0.2, ANTLER).move(s * 0.25, 5.82, 1.95));
        parts.push(box(0.2, 0.5, 0.2, ANTLER).move(s * 0.82, 5.35, 1.56));
    }
    // Ailes en écailles de plumes.
    for s in [-1, 1] {
        parts.push(box(0.55, 0.9, 1.4, ACCENT).move(s * 1.15, 3.0, -0.35));
        parts.push(box(1.0, 0.35, 1.6, WING).move(s * 1.7, 3.35, -0.5));
        parts.push(box(0.85, 0.32, 1.4, ACCENT).move(s * 2.25, 3.0, -0.6));
        parts.push(box(0.75, 0.3, 1.1, LAVENDER).move(s * 1.95, 2.55, -0.7));
        parts.push(box(0.65, 0.28, 1.0, WING).move(s * 2.65, 2.65, -0.4));
    }
    // Étoile de poitrail.
    parts.push(box(0.55, 0.55, 0.18, ANTLER).move(0, 2.95, 1.52));
    parts.push(box(0.28, 0.28, 0.14, EYE).move(0, 2.95, 1.6));
    // Toupet et crinière.
    parts.push(box(0.8, 0.5, 0.45, ACCENT).move(0, 4.0, 1.15));
    parts.push(box(0.65, 0.42, 0.4, WING).move(0, 3.55, 0.85));
    parts.push(box(0.5, 0.35, 0.45, ACCENT).move(0, 4.85, 2.1));
    // Pattes fines et sabots.
    for s in [-1, 1] {
        for z in [-1.0, 0.95] {
            parts.push(box(0.55, 1.35, 0.55, BODY).move(s * 0.65, 1.15, z));
            parts.push(box(0.45, 0.9, 0.45, ACCENT).move(s * 0.65, 0.55, z));
            parts.push(box(0.52, 0.25, 0.52, DARK).move(s * 0.65, 0.12, z));
        }
    }
    // Queue touffue.
    parts.push(box(0.7, 0.7, 0.7, ACCENT).move(0, 2.9, -2.25));
    parts.push(box(0.5, 0.5, 0.55, WING).move(0, 3.35, -2.55));
    parts.push(box(0.34, 0.34, 0.4, LAVENDER).move(0, 3.75, -2.5));
    // Taches de lumière sur les flancs.
    for s in [-1, 1] {
        parts.push(box(0.12, 0.32, 0.42, LAVENDER).move(s * 1.02, 2.75, 0.4));
        parts.push(box(0.12, 0.26, 0.32, ANTLER).move(s * 1.02, 2.65, -0.55));
    }
    join(parts).named("aerocerf")
}
