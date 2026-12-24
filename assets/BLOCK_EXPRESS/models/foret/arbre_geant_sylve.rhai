// BLOCK EXPRESS — Arbre géant de Sylve (voxel Forêt, GeoMeshy).
// 29 boxes = 348 triangles (target 350, max 500). Y up, +Z front, base at y = 0.

const TITLE = "BLOCK EXPRESS — Arbre géant de Sylve (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let bark = hx(0x765236);
    let barkDark = hx(0x5C3E2A);
    let barkLight = hx(0x946A46);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);
    let leaf = hx(0x548C58);
    let leafLight = hx(0x70B068);
    let leafBright = hx(0x98CC7A);
    let leafDark = hx(0x3E7848);
    let glow = hx(0x96F5E1);

    let p = [];
    // Four buttress roots.
    p.push(piece(1.8, 1.6, 3.6, barkDark, 0, 0.8, 3.4));
    p.push(piece(1.8, 1.6, 3.6, barkDark, 0, 0.8, -3.4));
    p.push(piece(3.6, 1.6, 1.8, barkDark, 3.4, 0.8, 0));
    p.push(piece(3.6, 1.6, 1.8, barkDark, -3.4, 0.8, 0));
    // Tapering trunk in four sections.
    p.push(piece(4.8, 5.0, 4.8, bark, 0, 3.2, 0));
    p.push(piece(4.0, 5.5, 4.0, bark, 0, 8.4, 0));
    p.push(piece(3.2, 5.0, 3.2, barkDark, 0, 13.5, 0));
    p.push(piece(2.4, 4.0, 2.4, bark, 0, 17.8, 0));
    // Bark highlight on the front face.
    p.push(piece(1.2, 8.0, 0.35, barkLight, -0.8, 8.2, 2.05));
    // Three branches.
    p.push(piece(4.6, 1.1, 1.2, bark, 3.2, 12.5, 0.4));
    p.push(piece(4.4, 1.1, 1.2, barkDark, -3.1, 14.8, -0.5));
    p.push(piece(1.2, 1.1, 4.2, bark, 0.6, 11.8, 2.4));
    // Layered crown: ten stepped leaf blocks.
    p.push(piece(8.0, 3.6, 7.6, leafDark, 0, 21.2, 0));
    p.push(piece(5.0, 3.0, 5.0, leaf, 0, 24.2, 0.4));
    p.push(piece(5.6, 3.0, 5.0, leaf, 0, 20.6, 4.2));
    p.push(piece(5.4, 2.8, 4.8, leafDark, 0, 20.8, -4.2));
    p.push(piece(5.2, 3.0, 5.6, leafLight, 4.4, 21.6, 0.2));
    p.push(piece(5.0, 2.8, 5.4, leaf, -4.4, 20.6, -0.2));
    p.push(piece(3.8, 2.4, 3.8, leafBright, 3.4, 23.2, 3.2));
    p.push(piece(3.6, 2.2, 3.6, leafLight, -3.2, 23.4, 2.8));
    p.push(piece(3.6, 2.2, 3.6, leaf, 3.4, 22.8, -3.2));
    p.push(piece(3.4, 2.0, 3.4, leafDark, -3.4, 22.2, -3.0));
    // Three hanging vines.
    p.push(piece(0.8, 3.2, 0.8, leafLight, -3.8, 17.8, 2.2));
    p.push(piece(0.8, 2.6, 0.8, leaf, 3.6, 18.0, -2.0));
    p.push(piece(0.7, 2.2, 0.7, leafDark, 1.0, 18.8, 4.2));
    // Moss patches on the trunk.
    p.push(piece(3.8, 1.2, 0.45, moss, 0, 7.0, 2.35));
    p.push(piece(0.45, 1.6, 3.4, mossLight, 2.15, 10.4, 0));
    // Two luminous mushroom caps at the roots of the crown.
    p.push(piece(0.8, 0.5, 0.8, glow, -1.8, 18.7, 2.6));
    p.push(piece(0.7, 0.4, 0.7, glow, 2.2, 17.6, -2.4));

    join(p).named("arbre_geant_sylve")
}
