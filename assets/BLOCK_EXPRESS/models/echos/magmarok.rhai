// Magmarok — golem de basalte du Cratère central (voxel GeoMeshy).
// Epic, budget max 1000 tris (cible 750). 62 boîtes = 744 tris.
const TITLE = "Magmarok — golem de basalte voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0x4E4650;
const DARK = 0x342E38;
const LIGHT = 0x685C66;
const ORANGE = 0xFA7636;
const YELLOW = 0xFFCE62;
const CORE = 0xFFE9A6;

fn build() {
    let parts = [];
    // Torse massif, abdomen et bassin.
    parts.push(box(2.4, 2.0, 1.8, BODY).move(0, 2.7, 0));
    parts.push(box(1.9, 1.4, 0.35, LIGHT).move(0, 2.85, 0.98));
    parts.push(box(1.8, 0.8, 1.5, DARK).move(0, 1.45, 0.05));
    parts.push(box(1.7, 0.6, 1.5, BODY).move(0, 0.95, 0));
    // Cœur de magma sur la poitrine.
    parts.push(box(0.95, 0.95, 0.25, ORANGE).move(0, 2.85, 1.2).glowing());
    parts.push(box(0.6, 0.6, 0.2, YELLOW).move(0, 2.85, 1.32).glowing());
    parts.push(box(0.28, 0.28, 0.18, CORE).move(0, 2.85, 1.4).glowing());
    // Épaulières rocheuses et pointes.
    for s in [-1, 1] {
        parts.push(box(1.3, 1.2, 1.4, BODY).move(s * 1.65, 3.55, 0));
        parts.push(box(0.9, 0.35, 1.0, LIGHT).move(s * 1.65, 4.25, 0));
        parts.push(box(0.25, 0.9, 1.0, DARK).move(s * 2.32, 3.5, 0));
        parts.push(box(0.4, 0.7, 0.4, ORANGE).move(s * 1.7, 4.5, 0.2).glowing());
        parts.push(box(0.25, 0.55, 0.14, YELLOW).move(s * 1.65, 3.6, 0.72));
        parts.push(box(0.24, 0.24, 0.2, YELLOW).move(s * 1.8, 3.82, 0.74).glowing());
    }
    // Bras et poings.
    for s in [-1, 1] {
        parts.push(box(0.85, 1.5, 0.95, BODY).move(s * 1.75, 2.55, 0.1));
        parts.push(box(0.95, 1.1, 1.0, LIGHT).move(s * 1.85, 1.65, 0.25));
        parts.push(box(1.05, 0.85, 1.1, DARK).move(s * 1.85, 1.0, 0.35));
        parts.push(box(0.2, 0.5, 0.12, ORANGE).move(s * 1.75, 1.65, 0.78));
        parts.push(box(0.45, 0.35, 0.16, ORANGE).move(s * 1.85, 1.0, 0.95).glowing());
    }
    // Jambes courtes et plaques de genou.
    for s in [-1, 1] {
        parts.push(box(0.9, 0.9, 0.95, BODY).move(s * 0.65, 0.7, 0));
        parts.push(box(1.05, 0.45, 1.25, DARK).move(s * 0.68, 0.225, 0.2));
        parts.push(box(0.65, 0.35, 0.4, LIGHT).move(s * 0.65, 1.0, 0.55));
        parts.push(box(0.5, 0.18, 0.3, ORANGE).move(s * 0.68, 0.34, 0.85));
    }
    // Tête encastrée entre les épaules.
    parts.push(box(1.5, 1.25, 1.4, BODY).move(0, 4.05, 0.35));
    parts.push(box(1.6, 0.25, 0.45, DARK).move(0, 4.55, 1.02));
    parts.push(box(1.2, 0.6, 0.35, LIGHT).move(0, 3.95, 1.08));
    parts.push(box(1.1, 0.25, 0.3, DARK).move(0, 3.68, 1.15));
    parts.push(box(1.1, 0.25, 1.1, LIGHT).move(0, 4.82, 0.35));
    for s in [-1, 1] {
        parts.push(box(0.3, 0.28, 0.14, DARK).move(s * 0.42, 4.25, 1.08));
        parts.push(box(0.22, 0.22, 0.12, YELLOW).move(s * 0.42, 4.25, 1.14).glowing());
        parts.push(box(0.35, 0.55, 0.35, DARK).move(s * 0.68, 4.85, 0.3));
        parts.push(box(0.22, 0.26, 0.14, ORANGE).move(s * 0.55, 4.02, 1.26));
    }
    // Pointes dorsales.
    parts.push(box(0.55, 0.7, 0.4, ORANGE).move(0, 3.55, -0.98));
    parts.push(box(0.48, 0.55, 0.36, DARK).move(0, 2.95, -0.92));
    parts.push(box(0.42, 0.55, 0.32, ORANGE).move(0, 2.1, -0.78));
    // Fissures de lave sur le torse, le dos, les flancs et l'abdomen.
    parts.push(box(0.1, 0.55, 0.7, ORANGE).move(-1.22, 2.9, 0.1));
    parts.push(box(0.1, 0.55, 0.7, ORANGE).move(1.22, 2.9, 0.1));
    parts.push(box(0.55, 0.12, 0.12, ORANGE).move(-0.35, 1.55, 0.8));
    parts.push(box(0.55, 0.12, 0.12, ORANGE).move(0.35, 1.55, 0.8));
    parts.push(box(0.6, 0.14, 0.14, ORANGE).move(-0.35, 2.5, -0.93));
    parts.push(box(0.6, 0.14, 0.14, ORANGE).move(0.35, 2.5, -0.93));
    // Plaques de bassin.
    parts.push(box(1.0, 0.65, 0.22, LIGHT).move(0, 0.95, 0.88));
    parts.push(box(0.25, 0.7, 0.9, LIGHT).move(-0.95, 0.95, 0.05));
    parts.push(box(0.25, 0.7, 0.9, LIGHT).move(0.95, 0.95, 0.05));
    join(parts).named("magmarok")
}
