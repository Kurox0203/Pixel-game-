// Brasio — petit phénix des geysers de cendres (voxel GeoMeshy).
// Common, budget max 450 tris (cible 300). 29 boîtes = 348 tris.
const TITLE = "Brasio — petit phénix voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0xD65E3A;
const DEEP = 0x8C3028;
const ORANGE = 0xFFB248;
const GOLD = 0xFFE896;
const CREAM = 0xFFC87A;
const BEAK = 0xFFDE84;

fn build() {
    let parts = [];
    // Corps, poitrail et dos sombre.
    parts.push(box(1.5, 1.6, 1.8, BODY).move(0, 2.35, 0));
    parts.push(box(1.1, 0.9, 0.3, CREAM).move(0, 2.3, 0.95));
    parts.push(box(1.2, 0.6, 1.2, DEEP).move(0, 2.7, -0.35));
    parts.push(box(0.9, 0.35, 1.2, ORANGE).move(0, 1.55, 0.05));
    // Tête, masque et bec.
    parts.push(box(1.2, 1.1, 1.1, BODY).move(0, 3.4, 0.35));
    parts.push(box(0.85, 0.55, 0.2, CREAM).move(0, 3.38, 0.95));
    parts.push(box(0.4, 0.28, 0.45, BEAK).move(0, 3.28, 1.35));
    parts.push(box(0.3, 0.18, 0.35, ORANGE).move(0, 3.1, 1.3));
    for s in [-1, 1] {
        parts.push(box(0.24, 0.28, 0.12, DEEP).move(s * 0.36, 3.5, 0.96));
        parts.push(box(0.09, 0.09, 0.08, GOLD).move(s * 0.3, 3.57, 1.02).glowing());
    }
    // Crête de flammes.
    parts.push(box(0.4, 0.8, 0.4, ORANGE).move(0, 4.35, 0.3));
    parts.push(box(0.3, 0.65, 0.35, GOLD).move(0, 4.2, 0.65));
    parts.push(box(0.32, 0.6, 0.35, DEEP).move(0, 4.15, -0.05));
    parts.push(box(0.24, 0.5, 0.28, GOLD).move(0.15, 4.9, -0.05).glowing());
    // Ailes de flammes.
    for s in [-1, 1] {
        parts.push(box(0.45, 0.8, 1.1, DEEP).move(s * 0.95, 2.65, -0.1));
        parts.push(box(0.9, 0.3, 1.3, BODY).move(s * 1.55, 2.85, -0.2));
        parts.push(box(0.75, 0.28, 1.0, ORANGE).move(s * 1.8, 2.45, -0.35));
        parts.push(box(0.5, 0.24, 0.7, GOLD).move(s * 2.25, 2.65, -0.1));
    }
    // Queue en plumes de feu.
    parts.push(box(0.45, 0.3, 1.5, ORANGE).move(0, 2.25, -1.55));
    parts.push(box(0.35, 0.28, 1.2, DEEP).move(0, 1.95, -1.7));
    parts.push(box(0.3, 0.26, 1.1, GOLD).move(-0.45, 2.55, -1.4));
    parts.push(box(0.3, 0.26, 1.1, GOLD).move(0.45, 2.55, -1.4));
    // Pattes et serres.
    for s in [-1, 1] {
        		parts.push(box(0.3, 1.0, 0.3, DEEP).move(s * 0.42, 0.9, 0.05));
		parts.push(box(0.55, 0.26, 0.65, BEAK).move(s * 0.42, 0.3, 0.25));
    }
    join(parts).named("brasio")
}
