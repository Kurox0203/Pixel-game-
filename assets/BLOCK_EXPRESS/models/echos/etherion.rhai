// Etherion — oiseau légendaire gardien du Noyau d'Éther (voxel GeoMeshy).
// Legendary, budget max 1500 tris (cible 1100). 88 boîtes = 1056 tris.
const TITLE = "Etherion — oiseau céleste voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0xFAF2E2;
const CREAM = 0xFFF6E0;
const GOLD = 0xFADC8A;
const GOLD_DARK = 0xE0B85C;
const BLUE = 0xEEF4FF;
const ICY = 0xBFD4F8;
const EYE = 0x9668CC;
const PURPLE = 0x8C68B8;
const WHITE = 0xFFFFFF;

fn build() {
    let parts = [];
    // Torse majestueux et poitrail doré.
    parts.push(box(2.4, 2.2, 3.4, BODY).move(0, 3.25, 0));
    parts.push(box(2.0, 1.6, 0.6, CREAM).move(0, 3.25, 1.55));
    parts.push(box(1.5, 1.2, 0.3, GOLD).move(0, 3.15, 1.95));
    parts.push(box(1.8, 0.5, 2.7, BLUE).move(0, 2.15, -0.1));
    parts.push(box(2.0, 1.8, 1.1, BODY).move(0, 3.1, -1.8));
    // Cou et tête.
    parts.push(box(1.1, 1.5, 1.1, BODY).move(0, 4.55, 1.25));
    parts.push(box(0.8, 1.1, 0.4, GOLD).move(0, 4.5, 1.85));
    parts.push(box(1.6, 1.4, 1.7, BODY).move(0, 5.45, 1.95));
    parts.push(box(1.25, 0.8, 0.25, CREAM).move(0, 5.35, 2.82));
    parts.push(box(0.6, 0.42, 0.75, GOLD_DARK).move(0, 5.28, 3.38));
    parts.push(box(0.42, 0.24, 0.55, GOLD).move(0, 5.02, 3.28));
    for s in [-1, 1] {
        parts.push(box(0.3, 0.4, 0.16, EYE).move(s * 0.48, 5.55, 2.95).glowing());
        parts.push(box(0.11, 0.11, 0.1, WHITE).move(s * 0.4, 5.64, 3.04).glowing());
        parts.push(box(0.42, 0.16, 0.24, GOLD).move(s * 0.48, 5.85, 2.88));
        parts.push(box(0.35, 0.55, 0.45, CREAM).move(s * 0.86, 5.2, 2.55));
    }
    // Crête de plumes solaires.
    parts.push(box(0.4, 0.9, 0.45, GOLD).move(0, 6.55, 2.05));
    parts.push(box(0.3, 0.7, 0.4, GOLD).move(-0.42, 6.38, 2.0));
    parts.push(box(0.3, 0.7, 0.4, GOLD).move(0.42, 6.38, 2.0));
    // Halo octogonal derrière la tête.
    parts.push(box(0.9, 0.16, 0.18, GOLD).move(0, 7.15, 1.05));
    parts.push(box(0.9, 0.16, 0.18, GOLD).move(0, 4.65, 1.05));
    parts.push(box(0.16, 0.9, 0.18, GOLD).move(-1.25, 5.9, 1.05));
    parts.push(box(0.16, 0.9, 0.18, GOLD).move(1.25, 5.9, 1.05));
    for sx in [-1, 1] {
        for sy in [-1, 1] {
            parts.push(box(0.3, 0.3, 0.2, GOLD).move(sx * 1.1, 5.9 + sy * 1.0, 1.05));
        }
    }
    // Couronne frontale.
    parts.push(box(0.22, 0.42, 0.22, GOLD).move(-0.38, 6.28, 2.48));
    parts.push(box(0.24, 0.54, 0.22, GOLD).move(0, 6.34, 2.48));
    parts.push(box(0.22, 0.42, 0.22, GOLD).move(0.38, 6.28, 2.48));
    parts.push(box(0.28, 0.28, 0.28, WHITE).move(0, 6.34, 2.62).glowing());
    // Grandes ailes en éventail.
    for s in [-1, 1] {
        parts.push(box(0.7, 1.0, 1.6, CREAM).move(s * 1.35, 3.8, -0.25));
        parts.push(box(1.5, 0.28, 1.5, CREAM).move(s * 2.15, 4.3, -0.4));
        parts.push(box(1.4, 0.26, 1.35, BLUE).move(s * 2.75, 3.95, -0.5));
        parts.push(box(1.2, 0.25, 1.2, CREAM).move(s * 2.25, 3.55, -0.55));
        parts.push(box(1.1, 0.24, 1.1, BLUE).move(s * 2.95, 3.45, -0.4));
        parts.push(box(1.0, 0.24, 1.0, ICY).move(s * 2.3, 3.05, -0.6));
        parts.push(box(0.9, 0.22, 0.95, GOLD).move(s * 2.85, 2.95, -0.25));
        parts.push(box(0.8, 0.3, 1.0, ICY).move(s * 1.75, 3.1, -0.7));
        parts.push(box(1.3, 0.14, 0.3, GOLD).move(s * 1.9, 4.55, -0.3));
    }
    // Éventail de queue et plumes d'or.
    parts.push(box(0.7, 0.3, 2.2, CREAM).move(0, 2.9, -3.2));
    parts.push(box(0.6, 0.28, 2.0, GOLD).move(-0.7, 3.1, -3.0));
    parts.push(box(0.6, 0.28, 2.0, GOLD).move(0.7, 3.1, -3.0));
    parts.push(box(0.55, 0.26, 1.7, BLUE).move(-1.35, 3.4, -2.65));
    parts.push(box(0.55, 0.26, 1.7, BLUE).move(1.35, 3.4, -2.65));
    parts.push(box(0.5, 0.24, 1.4, ICY).move(-1.9, 3.65, -2.15));
    parts.push(box(0.5, 0.24, 1.4, ICY).move(1.9, 3.65, -2.15));
    parts.push(box(0.3, 0.3, 0.3, GOLD).move(-1.95, 3.78, -2.8));
    parts.push(box(0.3, 0.3, 0.3, GOLD).move(1.95, 3.78, -2.8));
    // Serres dorées.
    for s in [-1, 1] {
        parts.push(box(0.55, 1.1, 0.55, GOLD).move(s * 0.72, 1.7, 0.2));
        		parts.push(box(0.4, 0.88, 0.4, GOLD_DARK).move(s * 0.72, 0.86, 0.25));
        parts.push(box(0.65, 0.3, 0.8, GOLD).move(s * 0.72, 0.3, 0.45));
        for t in [-1, 1] {
            parts.push(box(0.2, 0.22, 0.4, GOLD_DARK).move(s * 0.72 + t * 0.2, 0.16, 0.95));
        }
    }
    // Gemme de poitrail.
    parts.push(box(0.75, 0.75, 0.25, GOLD).move(0, 3.45, 2.12));
    parts.push(box(0.45, 0.45, 0.16, BLUE).move(0, 3.45, 2.26));
    parts.push(box(0.22, 0.22, 0.2, WHITE).move(0, 3.45, 2.34).glowing());
    // Colliers et plumes d'épaule.
    parts.push(box(1.2, 0.18, 0.25, GOLD).move(0, 4.05, 1.8));
    parts.push(box(0.9, 0.14, 0.2, GOLD_DARK).move(0, 4.28, 1.82));
    parts.push(box(0.55, 0.35, 1.1, WHITE).move(-1.0, 4.35, 0.15));
    parts.push(box(0.55, 0.35, 1.1, WHITE).move(1.0, 4.35, 0.15));
    parts.push(box(0.9, 0.5, 0.6, GOLD).move(0, 4.9, 0.95));
    // Couvertures de queue sur le dos.
    parts.push(box(1.2, 0.35, 0.8, GOLD).move(0, 4.6, -1.6));
    parts.push(box(0.5, 0.3, 0.8, BLUE).move(-0.7, 4.25, -1.8));
    parts.push(box(0.5, 0.3, 0.8, BLUE).move(0.7, 4.25, -1.8));
    parts.push(box(0.8, 0.3, 0.7, CREAM).move(0, 4.0, -2.1));
    // Étoiles flottantes et plume stellaire.
    parts.push(box(0.2, 0.5, 0.18, GOLD).move(1.9, 4.9, -1.1));
    parts.push(box(0.5, 0.2, 0.18, GOLD).move(1.9, 4.9, -1.1));
    parts.push(box(0.18, 0.42, 0.16, GOLD).move(-2.0, 2.2, 0.2));
    parts.push(box(0.42, 0.18, 0.16, GOLD).move(-2.0, 2.2, 0.2));
    parts.push(box(0.5, 0.5, 0.5, GOLD).move(0, 3.9, -4.15).glowing());
    join(parts).named("etherion")
}
