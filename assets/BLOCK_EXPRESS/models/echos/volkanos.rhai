// Volkanos — colosse volcanique du Cratère battant (voxel GeoMeshy).
// Legendary, budget max 1500 tris (cible 1100). 91 boîtes = 1092 tris.
const TITLE = "Volkanos — colosse volcanique voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0x3E3642;
const DARK = 0x28222C;
const LIGHT = 0x5C5058;
const ORANGE = 0xFA6C30;
const YELLOW = 0xFFE070;
const EMBER_WING = 0xB03A2C;
const DEEP = 0x7C2A24;

fn build() {
    let parts = [];
    // Torse colossal, abdomen, bassin et ceinture.
    parts.push(box(3.0, 2.6, 2.2, BODY).move(0, 4.25, 0));
    parts.push(box(2.5, 1.2, 0.5, LIGHT).move(0, 4.85, 1.25));
    parts.push(box(2.2, 1.2, 1.9, DARK).move(0, 2.55, 0.05));
    parts.push(box(2.0, 0.8, 1.8, BODY).move(0, 1.75, 0));
    parts.push(box(2.2, 0.3, 2.0, LIGHT).move(0, 1.95, 0));
    // Cœur de magma à triple cœur.
    parts.push(box(1.3, 1.3, 0.35, ORANGE).move(0, 4.25, 1.25).glowing());
    parts.push(box(0.85, 0.85, 0.25, YELLOW).move(0, 4.25, 1.42).glowing());
    parts.push(box(0.4, 0.4, 0.2, YELLOW).move(0, 4.25, 1.55).glowing());
    // Pauldrons immenses et pointes.
    for s in [-1, 1] {
        parts.push(box(1.7, 1.4, 1.9, LIGHT).move(s * 2.05, 5.15, 0));
        parts.push(box(1.25, 0.4, 1.4, BODY).move(s * 2.05, 6.0, 0));
        parts.push(box(0.35, 1.1, 1.4, DARK).move(s * 2.95, 5.1, 0));
        parts.push(box(0.45, 0.9, 0.45, ORANGE).move(s * 2.0, 6.4, 0.45).glowing());
        parts.push(box(0.35, 0.8, 0.35, DARK).move(s * 2.85, 5.9, -0.3));
        parts.push(box(0.5, 0.25, 0.5, ORANGE).move(s * 2.0, 5.55, 0.95));
    }
    // Bras et poings géants.
    for s in [-1, 1] {
        parts.push(box(1.05, 1.9, 1.15, BODY).move(s * 2.15, 3.55, 0.15));
        parts.push(box(0.9, 0.6, 1.0, LIGHT).move(s * 2.2, 2.55, 0.2));
        parts.push(box(1.15, 1.5, 1.2, LIGHT).move(s * 2.25, 2.0, 0.3));
        parts.push(box(1.25, 1.0, 1.35, DARK).move(s * 2.25, 1.15, 0.4));
        parts.push(box(0.9, 0.3, 0.5, BODY).move(s * 2.25, 1.5, 1.1));
        parts.push(box(0.25, 0.9, 0.14, ORANGE).move(s * 2.25, 2.05, 0.92).glowing());
    }
    // Jambes et pieds.
    for s in [-1, 1] {
        parts.push(box(1.1, 1.2, 1.15, BODY).move(s * 0.85, 1.4, 0));
        parts.push(box(0.85, 0.5, 0.5, LIGHT).move(s * 0.85, 1.45, 0.7));
        parts.push(box(1.0, 0.85, 1.0, DARK).move(s * 0.85, 0.65, 0.05));
        parts.push(box(1.35, 0.5, 1.6, BODY).move(s * 0.9, 0.25, 0.35));
        parts.push(box(0.55, 0.28, 0.45, LIGHT).move(s * 0.9, 0.3, 1.15));
        parts.push(box(0.25, 0.6, 0.14, ORANGE).move(s * 0.85, 0.65, 0.58).glowing());
    }
    // Tête casquée, yeux ardents, cornes et couronne de lave.
    parts.push(box(1.8, 1.5, 1.6, BODY).move(0, 6.35, 0.45));
    parts.push(box(1.4, 0.7, 0.25, LIGHT).move(0, 6.25, 1.28));
    parts.push(box(1.8, 0.28, 0.5, DARK).move(0, 6.8, 1.15));
    parts.push(box(1.3, 0.4, 0.4, DARK).move(0, 5.85, 1.3));
    parts.push(box(0.7, 0.16, 0.2, ORANGE).move(0, 6.0, 1.48).glowing());
    parts.push(box(1.5, 0.28, 1.3, LIGHT).move(0, 7.1, 0.45));
    for s in [-1, 1] {
        parts.push(box(0.34, 0.36, 0.14, DARK).move(s * 0.48, 6.4, 1.32));
        parts.push(box(0.26, 0.28, 0.12, YELLOW).move(s * 0.48, 6.4, 1.4).glowing());
        parts.push(box(0.45, 0.6, 0.45, DARK).move(s * 0.72, 7.15, 0.5));
        parts.push(box(0.38, 0.65, 0.38, BODY).move(s * 1.02, 7.55, 0.45));
        parts.push(box(0.3, 0.65, 0.3, DARK).move(s * 1.28, 7.95, 0.4));
    }
    parts.push(box(0.26, 0.5, 0.26, ORANGE).move(-0.5, 7.45, 1.1).glowing());
    parts.push(box(0.28, 0.65, 0.26, YELLOW).move(0, 7.52, 1.1).glowing());
    parts.push(box(0.26, 0.5, 0.26, ORANGE).move(0.5, 7.45, 1.1).glowing());
    parts.push(box(0.3, 0.3, 0.3, YELLOW).move(0, 7.5, 1.28).glowing());
    // Ailes de braise déployées.
    for s in [-1, 1] {
        parts.push(box(0.7, 1.1, 1.5, DARK).move(s * 1.6, 5.1, -0.9));
        parts.push(box(1.2, 0.4, 1.6, EMBER_WING).move(s * 2.3, 5.6, -1.1));
        parts.push(box(1.5, 0.36, 1.5, EMBER_WING).move(s * 3.0, 5.2, -1.0));
        parts.push(box(1.3, 0.32, 1.3, DEEP).move(s * 2.6, 4.7, -1.2));
        parts.push(box(1.1, 0.3, 1.1, ORANGE).move(s * 3.4, 4.4, -0.8));
        parts.push(box(0.9, 0.28, 0.9, YELLOW).move(s * 3.8, 4.9, -0.6).glowing());
    }
    // Épines dorsales.
    parts.push(box(0.7, 1.0, 0.5, DARK).move(0, 5.4, -1.15));
    parts.push(box(0.55, 0.8, 0.45, EMBER_WING).move(0, 4.6, -1.2));
    parts.push(box(0.5, 0.7, 0.4, DARK).move(0, 3.8, -1.05));
    parts.push(box(0.4, 0.55, 0.35, ORANGE).move(0, 3.05, -0.98));
    // Fissures de lave.
    parts.push(box(0.14, 0.8, 0.9, ORANGE).move(-1.52, 4.4, 0.2).glowing());
    parts.push(box(0.14, 0.8, 0.9, ORANGE).move(1.52, 4.4, 0.2).glowing());
    parts.push(box(0.6, 0.18, 0.14, ORANGE).move(-0.55, 2.55, 1.02));
    parts.push(box(0.6, 0.18, 0.14, ORANGE).move(0.55, 2.55, 1.02));
    parts.push(box(0.7, 0.18, 0.14, ORANGE).move(-0.45, 4.0, -1.13));
    parts.push(box(0.7, 0.18, 0.14, ORANGE).move(0.45, 4.0, -1.13));
    // Plaques de bassin.
    parts.push(box(1.2, 0.8, 0.28, LIGHT).move(0, 1.75, 0.98));
    parts.push(box(0.3, 0.9, 1.1, DARK).move(-1.1, 1.7, 0.05));
    parts.push(box(0.3, 0.9, 1.1, DARK).move(1.1, 1.7, 0.05));
    // Braises flottantes.
    parts.push(box(0.32, 0.32, 0.32, ORANGE).move(-2.3, 6.7, 0.4).glowing());
    parts.push(box(0.28, 0.28, 0.28, YELLOW).move(2.5, 6.5, -0.5).glowing());
    join(parts).named("volkanos")
}
