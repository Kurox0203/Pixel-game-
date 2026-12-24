// Brasix — lézard de braise du Monde volcanique (voxel GeoMeshy).
// Common, budget max 450 tris (cible 300). 33 boîtes = 396 tris.
const TITLE = "Brasix — lézard de braise voxel";
const STYLE = "studio";
const VIEWS = ["front", "side", "three_quarter"];

const BODY = 0x584A4E;
const DARK = 0x3E3438;
const LIGHT = 0x786468;
const ACCENT = 0xFA843E;
const EMBER = 0xFFD670;
const DEEP = 0xCC4A2C;
const GLOW = 0xFFB454;

fn build() {
    let parts = [];
    // Corps bas et ventre clair.
    parts.push(box(1.6, 0.9, 2.4, BODY).move(0, 1.55, -0.1));
    parts.push(box(1.2, 0.3, 2.0, LIGHT).move(0, 1.05, -0.1));
    parts.push(box(1.0, 0.3, 1.7, DARK).move(0, 2.02, -0.35));
    // Tête, mâchoire et sourcils.
    parts.push(box(1.5, 1.0, 1.3, BODY).move(0, 1.6, 1.55));
    parts.push(box(0.9, 0.6, 0.6, DARK).move(0, 1.42, 2.4));
    parts.push(box(0.7, 0.22, 0.45, LIGHT).move(0, 1.15, 2.32));
    for s in [-1, 1] {
        parts.push(box(0.4, 0.18, 0.3, DARK).move(s * 0.45, 1.98, 2.05));
        parts.push(box(0.25, 0.26, 0.12, EMBER).move(s * 0.45, 1.72, 2.23).glowing());
        parts.push(box(0.12, 0.12, 0.1, DARK).move(s * 0.45, 1.72, 2.31));
        parts.push(box(0.12, 0.32, 0.5, ACCENT).move(s * 0.82, 1.42, 0.55));
        parts.push(box(0.12, 0.26, 0.4, GLOW).move(s * 0.82, 1.38, -0.35));
    }
    // Crête de flammes sur le dos.
    parts.push(box(0.3, 0.5, 0.55, ACCENT).move(0, 2.32, 0.55));
    parts.push(box(0.28, 0.44, 0.5, DEEP).move(0, 2.28, 0.0));
    parts.push(box(0.26, 0.38, 0.45, ACCENT).move(0, 2.25, -0.55));
    parts.push(box(0.22, 0.32, 0.4, GLOW).move(0, 2.22, -1.05));
    // Queue en trois segments avec pointe braise.
    	parts.push(box(1.0, 0.55, 1.1, BODY).move(0, 1.5, -1.75));
	parts.push(box(0.7, 0.42, 0.8, DEEP).move(0.12, 1.42, -2.55));
	parts.push(box(0.46, 0.32, 0.6, EMBER).move(-0.08, 1.5, -3.15).glowing());
    // Quatre pattes trapues.
    for s in [-1, 1] {
        for z in [-0.85, 0.82] {
            parts.push(box(0.45, 0.8, 0.45, BODY).move(s * 0.75, 0.75, z));
            parts.push(box(0.55, 0.3, 0.65, DARK).move(s * 0.8, 0.15, z + 0.08));
        }
    }
    // Tache de lave au poitrail.
    parts.push(box(0.5, 0.4, 0.16, ACCENT).move(0, 1.55, 1.35).glowing());
    parts.push(box(0.28, 0.22, 0.12, EMBER).move(0, 1.55, 1.44));
    join(parts).named("brasix")
}
