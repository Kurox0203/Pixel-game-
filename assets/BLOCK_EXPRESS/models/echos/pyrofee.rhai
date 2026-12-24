// Pyrofee — salamandre de lave du Monde volcanique (voxel GeoMeshy).
// Rare, budget max 650 tris (cible 500). 41 boîtes = 492 tris.
const TITLE = "Pyrofee — salamandre de lave voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0x84423E;
const DARK = 0x5E2E2E;
const DEEP = 0xD64A2C;
const ACCENT = 0xFC8840;
const ORANGE = 0xFFA440;
const YELLOW = 0xFFE278;

fn build() {
    let parts = [];
    // Corps de salamandre, ventre sombre et dos.
    parts.push(box(2.2, 1.0, 2.8, BODY).move(0, 1.55, -0.2));
    parts.push(box(1.7, 0.3, 2.3, DARK).move(0, 1.0, -0.2));
    parts.push(box(1.3, 0.3, 2.2, DARK).move(0, 2.05, -0.3));
    // Tête large, museau et mâchoire.
    parts.push(box(1.9, 1.05, 1.4, BODY).move(0, 1.6, 1.7));
    parts.push(box(1.3, 0.55, 0.6, DARK).move(0, 1.42, 2.6));
    parts.push(box(1.1, 0.25, 0.5, DEEP).move(0, 1.1, 2.5));
    parts.push(box(1.4, 0.2, 0.35, DARK).move(0, 2.08, 1.95));
    for s in [-1, 1] {
        parts.push(box(0.32, 0.36, 0.16, DEEP).move(s * 0.58, 1.78, 2.32));
        parts.push(box(0.24, 0.28, 0.12, YELLOW).move(s * 0.58, 1.78, 2.4).glowing());
        parts.push(box(0.1, 0.1, 0.1, DARK).move(s * 0.58, 1.78, 2.48));
        parts.push(box(0.12, 0.12, 0.1, DARK).move(s * 0.35, 1.5, 2.93));
        // Cornes de braise étagées.
        parts.push(box(0.32, 0.5, 0.32, ORANGE).move(s * 0.5, 2.42, 1.45));
        parts.push(box(0.24, 0.42, 0.24, YELLOW).move(s * 0.68, 2.82, 1.38).glowing());
        // Ouïes-franges.
        parts.push(box(0.42, 0.65, 0.3, ACCENT).move(s * 1.08, 1.82, 1.8));
        parts.push(box(0.35, 0.45, 0.28, YELLOW).move(s * 1.25, 1.5, 1.65));
    }
    // Quatre pattes écartées.
    for s in [-1, 1] {
        for z in [-0.95, 0.75] {
            			parts.push(box(0.5, 0.88, 0.5, BODY).move(s * 0.95, 0.72, z));
            parts.push(box(0.65, 0.28, 0.7, DARK).move(s * 1.12, 0.14, z + 0.15));
        }
    }
    // Queue en fouet de lave.
    parts.push(box(0.8, 0.65, 0.9, BODY).move(0, 1.5, -2.05));
    parts.push(box(0.65, 0.55, 0.8, DEEP).move(0.25, 1.42, -2.68));
    parts.push(box(0.5, 0.45, 0.7, ACCENT).move(0.55, 1.32, -3.25));
    parts.push(box(0.38, 0.36, 0.6, DEEP).move(0.75, 1.28, -3.8));
    parts.push(box(0.45, 0.45, 0.45, YELLOW).move(0.9, 1.5, -4.25).glowing());
    // Veines de lave sur le dos et les flancs.
    parts.push(box(0.8, 0.12, 1.8, ACCENT).move(0, 2.18, -0.25).glowing());
    parts.push(box(0.1, 0.18, 0.9, ACCENT).move(-1.12, 1.65, 0.2));
    parts.push(box(0.1, 0.18, 0.9, ACCENT).move(1.12, 1.65, 0.2));
    parts.push(box(0.14, 0.16, 0.5, ORANGE).move(-0.3, 1.78, -2.25));
    parts.push(box(0.14, 0.16, 0.5, ORANGE).move(0.42, 1.68, -2.75));
    join(parts).named("pyrofee")
}
