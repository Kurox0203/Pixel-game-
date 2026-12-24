// BLOCK EXPRESS — Fleur lumen (voxel Forêt, GeoMeshy).
// 6 boxes = 72 triangles (max 80). Four-petal glowing voxel flower.

const TITLE = "BLOCK EXPRESS — Fleur lumen (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let stem = hx(0x7CC462);
    let leaf = hx(0x5EA650);
    let petal = hx(0xD8FFF2);
    let glow = hx(0x96F5E1);
    let core = hx(0xFFF0A8);

    let p = [];
    p.push(piece(0.22, 1.5, 0.22, stem, 0, 0.75, 0));
    p.push(piece(0.7, 0.18, 0.45, leaf, -0.4, 0.55, 0.1));
    p.push(piece(0.7, 0.18, 0.45, leaf, 0.4, 0.85, 0.1));
    p.push(piece(0.95, 0.35, 0.42, petal, 0, 1.75, 0));
    p.push(piece(0.42, 0.35, 0.95, glow, 0, 1.75, 0));
    p.push(piece(0.5, 0.5, 0.5, core, 0, 1.8, 0));

    join(p).named("fleur_lumen")
}
