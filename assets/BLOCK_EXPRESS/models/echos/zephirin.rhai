// Zephirin — esprit du vent des Îles célestes (voxel GeoMeshy).
// Common, budget max 450 tris (cible 300). 33 boîtes = 396 tris.
const TITLE = "Zephirin — esprit du vent voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0xD6ECFC;
const PALE = 0xE2F4FF;
const WHITE = 0xFAF4FC;
const ACCENT = 0xACE0F6;
const DARK = 0x7FB8D8;
const EYE = 0x5E8CB4;

fn build() {
    let parts = [];
    // Corps-vent et tourbillon.
    parts.push(box(1.5, 1.7, 1.2, BODY).move(0, 2.5, 0));
    parts.push(box(1.1, 1.0, 0.3, PALE).move(0, 2.5, 0.68));
    parts.push(box(0.95, 0.65, 0.95, ACCENT).move(0, 1.55, -0.05));
    parts.push(box(0.65, 0.55, 0.75, PALE).move(0, 1.0, -0.35));
    parts.push(box(0.85, 0.18, 0.3, ACCENT).move(-0.95, 1.2, 0.1));
    parts.push(box(0.85, 0.18, 0.3, ACCENT).move(0.95, 1.2, -0.1));
    parts.push(box(0.3, 0.18, 0.85, PALE).move(0, 1.3, 0.82));
    parts.push(box(0.3, 0.18, 0.85, PALE).move(0, 1.1, -0.82));
    // Tête, masque clair et petit bec.
    parts.push(box(1.35, 1.25, 1.25, BODY).move(0, 3.55, 0.2));
    parts.push(box(1.05, 0.72, 0.2, PALE).move(0, 3.52, 0.88));
    parts.push(box(0.42, 0.32, 0.4, DARK).move(0, 3.36, 1.15));
    for s in [-1, 1] {
        parts.push(box(0.24, 0.32, 0.12, EYE).move(s * 0.4, 3.68, 0.93));
        parts.push(box(0.09, 0.09, 0.09, WHITE).move(s * 0.33, 3.75, 0.99).glowing());
    }
    // Toupet et mèches en volute.
    parts.push(box(0.72, 0.48, 0.62, PALE).move(0, 4.4, 0.02));
    parts.push(box(0.42, 0.42, 0.48, WHITE).move(0.26, 4.8, -0.05));
    parts.push(box(0.48, 0.38, 0.58, ACCENT).move(0, 4.15, -0.48));
    // Ailes étagées.
    for s in [-1, 1] {
        parts.push(box(0.5, 0.95, 1.25, PALE).move(s * 1.05, 3.05, -0.12));
        parts.push(box(0.95, 0.34, 1.45, WHITE).move(s * 1.68, 3.28, -0.22));
        parts.push(box(0.85, 0.28, 1.05, ACCENT).move(s * 2.35, 3.56, -0.36));
        parts.push(box(0.65, 0.42, 1.0, PALE).move(s * 1.85, 2.72, -0.36));
        parts.push(box(0.42, 0.42, 0.5, PALE).move(s * 1.1, 2.0, 0.62));
    }
    // Queue en rubans de vent.
    parts.push(box(0.62, 0.52, 0.95, ACCENT).move(0, 2.05, -1.12));
    parts.push(box(0.45, 0.4, 0.8, WHITE).move(0.18, 1.68, -1.68));
    parts.push(box(0.34, 0.34, 0.6, PALE).move(-0.18, 1.28, -2.02));
    // Volutes claires sur le torse.
    parts.push(box(0.95, 0.16, 0.12, WHITE).move(0, 2.95, 0.84));
    parts.push(box(0.65, 0.14, 0.12, WHITE).move(0.2, 2.15, 0.74));
    join(parts).named("zephirin")
}
