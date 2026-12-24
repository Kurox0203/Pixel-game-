// BLOCK EXPRESS — Voûte de la Sylve (voxel Forêt, GeoMeshy).
// 19 boxes = 228 triangles (target 100, max 300). Stone arch, twin doors and gold seal.

const TITLE = "BLOCK EXPRESS — Voûte de la Sylve (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let stone = hx(0x8C9484);
    let stoneDark = hx(0x5A625C);
    let stoneLight = hx(0xA6AE9A);
    let door = hx(0x4E5852);
    let gold = hx(0xEBBE46);
    let goldLight = hx(0xFFE98A);
    let glow = hx(0x96F5E1);
    let moss = hx(0x6EA660);

    let p = [];
    // Two steps.
    p.push(piece(5.4, 0.35, 2.2, stoneDark, 0, 0.175, 0.3));
    p.push(piece(4.6, 0.35, 1.8, stone, 0, 0.525, 0.2));
    // Stacked pillars left and right.
    p.push(piece(0.9, 1.0, 0.9, stoneDark, -2.2, 1.2, 0));
    p.push(piece(0.8, 1.6, 0.8, stone, -2.2, 2.5, 0));
    p.push(piece(1.0, 0.5, 1.0, stoneDark, -2.2, 3.55, 0));
    p.push(piece(0.9, 1.0, 0.9, stoneDark, 2.2, 1.2, 0));
    p.push(piece(0.8, 1.6, 0.8, stone, 2.2, 2.5, 0));
    p.push(piece(1.0, 0.5, 1.0, stoneDark, 2.2, 3.55, 0));
    // Lintel, crest and gold band.
    p.push(piece(5.6, 0.9, 1.0, stoneLight, 0, 4.2, 0));
    p.push(piece(2.6, 0.5, 0.8, stoneDark, 0, 4.85, 0));
    p.push(piece(5.0, 0.25, 1.05, gold, 0, 4.2, 0));
    // Twin doors.
    p.push(piece(1.4, 2.6, 0.35, door, -0.75, 2.0, 0));
    p.push(piece(1.4, 2.6, 0.35, door, 0.75, 2.0, 0));
    // Gold seal: frame, bar and lock.
    p.push(piece(1.05, 1.05, 0.2, gold, 0, 2.2, 0.3));
    p.push(piece(2.2, 0.25, 0.2, goldLight, 0, 2.2, 0.4));
    p.push(piece(0.4, 0.5, 0.25, gold, 0, 3.0, 0.45));
    // Luminous keystone and hanging moss.
    p.push(piece(0.9, 0.35, 0.25, glow, 0, 4.2, 0.58));
    p.push(piece(2.0, 0.3, 0.5, moss, -1.4, 4.72, 0.3));
    p.push(piece(0.35, 2.2, 0.35, moss, -2.55, 2.4, 0.55));

    join(p).named("voute_sylve")
}
