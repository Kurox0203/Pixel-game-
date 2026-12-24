// Nuagibus — mouton-nuage des Îles célestes (voxel GeoMeshy).
// Common, budget max 450 tris (cible 300). 25 boîtes = 300 tris.
const TITLE = "Nuagibus — mouton-nuage voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const WOOL = 0xFFFAFF;
const BODY = 0xFAF4FC;
const SHADE = 0xD8D4EA;
const SKY = 0xCEE4FA;
const SKY_DARK = 0x9FB9DD;
const EYE = 0x5C6E9E;
const GLINT = 0xFFFFFF;
const GOLD = 0xF8D67A;
const GOLD_DARK = 0xB98A3E;

fn build() {
    let parts = [];
    // Corps laineux et volume nuage.
    parts.push(box(2.2, 1.3, 2.6, BODY).move(0, 2.05, -0.1));
    parts.push(box(1.8, 0.3, 2.1, SHADE).move(0, 1.42, -0.1));
    parts.push(box(2.4, 0.6, 2.2, WOOL).move(0, 2.82, -0.2));
    parts.push(box(1.5, 0.45, 1.5, WOOL).move(0.35, 3.18, -0.35));
    parts.push(box(0.7, 1.0, 1.8, WOOL).move(-1.2, 2.1, -0.2));
    parts.push(box(0.7, 1.0, 1.8, WOOL).move(1.2, 2.1, -0.2));
    parts.push(box(1.4, 0.9, 0.7, WOOL).move(0, 2.25, -1.72));
    parts.push(box(1.5, 0.85, 0.55, WOOL).move(0, 1.95, 1.32));
    // Queue en pompon.
    parts.push(box(0.85, 0.85, 0.85, WOOL).move(0, 2.4, -2.15));
    // Tête, museau et oreilles.
    parts.push(box(1.55, 1.3, 1.4, BODY).move(0, 2.55, 1.75));
    parts.push(box(0.85, 0.6, 0.6, SKY).move(0, 2.3, 2.72));
    parts.push(box(0.28, 0.22, 0.16, EYE).move(0, 2.38, 3.04));
    for s in [-1, 1] {
        parts.push(box(0.38, 0.62, 0.32, SKY).move(s * 0.78, 3.3, 1.62));
        parts.push(box(0.28, 0.32, 0.16, SKY_DARK).move(s * 0.78, 3.3, 1.8));
        parts.push(box(0.28, 0.32, 0.16, EYE).move(s * 0.43, 2.72, 2.46));
        parts.push(box(0.1, 0.1, 0.08, GLINT).move(s * 0.43 - 0.05, 2.79, 2.56));
    }
    // Pattes courtes de nuage.
    for s in [-1, 1] {
        for z in [-0.85, 0.72] {
            			parts.push(box(0.52, 1.1, 0.52, SKY).move(s * 0.66, 0.74, z));
            parts.push(box(0.58, 0.28, 0.58, SKY_DARK).move(s * 0.66, 0.14, z));
        }
    }
    // Collier et clochette dorée.
    parts.push(box(1.1, 0.16, 0.24, GOLD_DARK).move(0, 2.2, 1.48));
    parts.push(box(0.44, 0.44, 0.44, GOLD).move(0, 1.92, 1.66).glowing());
    parts.push(box(0.18, 0.18, 0.18, EYE).move(0, 1.66, 1.7));
    join(parts).named("nuagibus")
}
