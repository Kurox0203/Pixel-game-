// Astroblou — petite créature étoilée des Îles célestes (voxel GeoMeshy).
// Rare, budget max 650 tris (cible 500). 41 boîtes = 492 tris.
const TITLE = "Astroblou — esprit étoilé voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0xB0C4F8;
const PALE = 0xD6D0FA;
const DEEP = 0x464C8C;
const STAR = 0xFAE8A0;
const STAR_HOT = 0xFFF8E0;

fn build() {
    let parts = [];
    // Corps rond et ventre clair.
    parts.push(box(1.9, 1.7, 1.6, BODY).move(0, 2.35, 0));
    parts.push(box(1.45, 0.45, 1.2, PALE).move(0, 1.55, 0.18));
    parts.push(box(1.4, 0.8, 0.5, DEEP).move(0, 2.2, -0.95));
    // Étoile dorée sur la poitrine.
    parts.push(box(0.42, 0.42, 0.18, STAR).move(0, 2.42, 0.86));
    parts.push(box(0.2, 0.95, 0.16, STAR).move(0, 2.42, 0.84));
    parts.push(box(0.95, 0.2, 0.16, STAR).move(0, 2.42, 0.84));
    parts.push(box(0.26, 0.26, 0.22, STAR_HOT).move(0, 2.42, 0.9).glowing());
    // Grands yeux et joues.
    for s in [-1, 1] {
        parts.push(box(0.42, 0.5, 0.16, DEEP).move(s * 0.46, 2.6, 0.83));
        parts.push(box(0.14, 0.14, 0.1, STAR_HOT).move(s * 0.54, 2.74, 0.91).glowing());
        parts.push(box(0.24, 0.16, 0.1, STAR).move(s * 0.7, 2.2, 0.83));
        parts.push(box(0.42, 0.5, 0.42, DEEP).move(s * 1.1, 2.15, 0.15));
        parts.push(box(0.26, 0.26, 0.26, STAR).move(s * 1.32, 1.95, 0.22).glowing());
        		parts.push(box(0.42, 1.1, 0.42, DEEP).move(s * 0.5, 0.95, 0.15));
		parts.push(box(0.35, 0.28, 0.35, STAR).move(s * 0.5, 0.32, 0.25));
    }
    parts.push(box(0.2, 0.1, 0.1, DEEP).move(0, 2.08, 0.84));
    // Petit nuage de poussière sous les pieds.
    parts.push(box(0.9, 0.22, 0.6, PALE).move(0, 0.15, 0.1));
    // Halo carré doré au-dessus de la tête.
    parts.push(box(2.3, 0.16, 0.28, STAR).move(0, 4.35, 0.95));
    parts.push(box(2.3, 0.16, 0.28, STAR).move(0, 4.35, -0.95));
    parts.push(box(0.28, 0.16, 1.62, STAR).move(1.0, 4.35, 0));
    parts.push(box(0.28, 0.16, 1.62, STAR).move(-1.0, 4.35, 0));
    for sx in [-1, 1] {
        for sz in [-1, 1] {
            parts.push(box(0.26, 0.26, 0.26, STAR).move(sx * 1.05, 4.35, sz * 0.95));
        }
    }
    // Antennes à étoile.
    for s in [-1, 1] {
        parts.push(box(0.16, 0.8, 0.16, DEEP).move(s * 0.55, 3.65, 0.25));
        parts.push(box(0.46, 0.46, 0.46, STAR).move(s * 0.55, 4.15, 0.25).glowing());
    }
    // Poussière d'étoile en queue.
    parts.push(box(0.6, 0.5, 0.7, PALE).move(0.15, 1.75, -1.35));
    parts.push(box(0.45, 0.4, 0.65, DEEP).move(-0.12, 1.25, -1.8));
    // Deux petites étoiles flottantes.
    parts.push(box(0.2, 0.55, 0.18, STAR).move(-1.9, 3.4, 0.1));
    parts.push(box(0.55, 0.2, 0.18, STAR).move(-1.9, 3.4, 0.1));
    parts.push(box(0.2, 0.45, 0.18, STAR).move(1.75, 1.15, 0.65));
    parts.push(box(0.45, 0.2, 0.18, STAR).move(1.75, 1.15, 0.65));
    join(parts).named("astroblou")
}
