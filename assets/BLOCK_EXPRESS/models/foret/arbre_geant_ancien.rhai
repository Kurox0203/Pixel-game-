// BLOCK EXPRESS — Arbre géant ancien (voxel Forêt, GeoMeshy).
// 29 boxes = 348 triangles (target 350, max 500). Twisted trunk, broken crown, hanging moss.

const TITLE = "BLOCK EXPRESS — Arbre géant ancien (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let bark = hx(0x6E4C32);
    let barkDark = hx(0x523624);
    let barkLight = hx(0x8E6442);
    let moss = hx(0x649A58);
    let mossLight = hx(0x84BA6C);
    let leaf = hx(0x497E50);
    let leafLight = hx(0x66A45E);
    let leafBright = hx(0x8AC274);
    let leafDark = hx(0x356A42);
    let glow = hx(0xF2D27A);

    let p = [];
    // Five spreading roots.
    p.push(piece(1.8, 1.5, 3.8, barkDark, 0, 0.75, 3.4));
    p.push(piece(1.8, 1.5, 3.8, barkDark, 0, 0.75, -3.4));
    p.push(piece(3.8, 1.5, 1.8, barkDark, 3.4, 0.75, 0));
    p.push(piece(3.8, 1.5, 1.8, barkDark, -3.4, 0.75, 0));
    p.push(piece(2.6, 1.4, 1.6, bark, 2.4, 0.7, -2.4));
    // Crooked trunk: offset sections and a dark collar knot.
    p.push(piece(5.0, 4.2, 5.0, bark, 0, 2.6, 0));
    p.push(piece(4.2, 5.2, 4.2, barkDark, -0.3, 7.2, 0));
    p.push(piece(3.4, 4.8, 3.4, bark, -0.7, 11.8, 0.2));
    p.push(piece(2.6, 4.0, 2.6, barkDark, -0.3, 16.0, 0.4));
    p.push(piece(4.0, 1.4, 4.0, barkDark, 0.1, 9.7, -0.2));
    // Three heavy branches.
    p.push(piece(4.2, 1.0, 1.2, bark, 3.0, 12.6, 0));
    p.push(piece(3.8, 1.0, 1.2, barkDark, -3.0, 15.0, 0.5));
    p.push(piece(1.2, 1.0, 3.8, bark, -0.3, 10.8, -2.2));
    // Nine crown blocks with an offset, asymmetrical top.
    p.push(piece(7.4, 3.2, 6.8, leafDark, -0.4, 20.6, 0));
    p.push(piece(4.2, 2.6, 4.0, leaf, 1.2, 23.4, 0.8));
    p.push(piece(4.8, 2.6, 4.2, leaf, -0.6, 19.8, 3.6));
    p.push(piece(4.6, 2.4, 4.0, leafDark, -0.8, 20.0, -3.6));
    p.push(piece(4.6, 2.6, 4.6, leafLight, 3.8, 21.0, 0.4));
    p.push(piece(4.4, 2.4, 4.4, leaf, -4.2, 20.4, 0.2));
    p.push(piece(3.4, 2.0, 3.2, leafBright, 2.8, 22.4, 2.6));
    p.push(piece(3.2, 1.8, 3.2, leafLight, -3.0, 21.8, -2.4));
    p.push(piece(2.2, 1.4, 2.2, leafBright, 1.6, 24.8, -0.2));
    // Three hanging moss curtains.
    p.push(piece(0.8, 3.6, 0.8, moss, -4.0, 18.0, 1.8));
    p.push(piece(0.8, 2.8, 0.8, mossLight, 3.8, 18.4, -1.6));
    p.push(piece(0.7, 2.4, 0.7, leafDark, -0.4, 18.6, -3.8));
    // Moss belt and side patch.
    p.push(piece(4.2, 1.1, 0.45, moss, 0, 6.9, 2.2));
    p.push(piece(0.45, 1.5, 3.5, mossLight, 2.1, 12.8, 0.2));
    // Two amber lantern-fruits in the crown.
    p.push(piece(0.7, 0.6, 0.7, glow, -2.6, 19.2, 2.8));
    p.push(piece(0.6, 0.5, 0.6, glow, 2.8, 20.2, -2.2));

    join(p).named("arbre_geant_ancien")
}
