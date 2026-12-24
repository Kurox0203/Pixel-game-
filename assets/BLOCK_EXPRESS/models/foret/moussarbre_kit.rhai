// BLOCK EXPRESS — Moussarbre (voxel Forêt, GeoMeshy).
// 24 boxes = 288 triangles (target 100, max 300). Friendly guardian tree with luminous runes.

const TITLE = "BLOCK EXPRESS — Moussarbre (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let bark = hx(0x5C3E2A);
    let barkDark = hx(0x46301F);
    let barkLight = hx(0x765236);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);
    let leaf = hx(0x548C58);
    let leafLight = hx(0x70B068);
    let leafBright = hx(0x98CC7A);
    let leafDark = hx(0x3E7848);
    let glow = hx(0x96F5E1);

    let p = [];
    // Roots.
    p.push(piece(1.4, 0.9, 3.0, barkDark, 0, 0.45, 1.9));
    p.push(piece(1.4, 0.9, 3.0, barkDark, 0, 0.45, -1.9));
    p.push(piece(3.0, 0.9, 1.4, barkDark, 1.9, 0.45, 0));
    p.push(piece(3.0, 0.9, 1.4, barkDark, -1.9, 0.45, 0));
    // Trunk.
    p.push(piece(3.2, 3.4, 3.2, bark, 0, 2.2, 0));
    p.push(piece(2.8, 3.2, 2.8, barkLight, 0, 5.2, 0));
    // Two raised arms and mitten hands.
    p.push(piece(0.8, 3.2, 0.8, bark, -2.1, 4.4, 0));
    p.push(piece(0.8, 3.2, 0.8, bark, 2.1, 4.4, 0));
    p.push(piece(1.1, 0.9, 1.1, barkLight, -2.1, 5.9, 0.2));
    p.push(piece(1.1, 0.9, 1.1, barkLight, 2.1, 5.9, 0.2));
    // Crown in five blocks.
    p.push(piece(4.4, 1.8, 4.2, leafDark, 0, 7.6, 0));
    p.push(piece(3.2, 1.6, 3.2, leaf, 0, 8.9, 0));
    p.push(piece(2.6, 1.4, 2.6, leaf, 0, 7.8, 2.0));
    p.push(piece(2.4, 1.3, 2.4, leafDark, 0, 7.7, -2.0));
    p.push(piece(1.8, 0.9, 1.8, leafBright, 0.6, 9.9, 0.2));
    // Face: eyes, brows and a gentle mouth.
    p.push(piece(0.35, 0.3, 0.22, glow, -0.7, 5.4, 1.48));
    p.push(piece(0.35, 0.3, 0.22, glow, 0.7, 5.4, 1.48));
    p.push(piece(0.7, 0.25, 0.3, moss, -0.7, 5.9, 1.45));
    p.push(piece(0.7, 0.25, 0.3, moss, 0.7, 5.9, 1.45));
    p.push(piece(0.7, 0.25, 0.2, barkDark, 0, 4.6, 1.5));
    // Glowing runes on the trunk.
    p.push(piece(0.4, 0.5, 0.15, glow, -1.0, 2.8, 1.62));
    p.push(piece(0.4, 0.5, 0.15, glow, 1.0, 2.8, 1.62));
    // Moss tufts.
    p.push(piece(0.8, 0.6, 0.5, moss, -1.2, 6.4, 0.7));
    p.push(piece(0.8, 0.5, 0.5, mossLight, 1.3, 3.0, 0.8));

    join(p).named("moussarbre")
}
