// BLOCK EXPRESS — Arbre standard de Sylve (voxel Forêt, GeoMeshy).
// 7 boxes = 84 triangles (target 60, max 120). Layered little tree.

const TITLE = "BLOCK EXPRESS — Arbre standard de Sylve (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let bark = hx(0x765236);
    let barkDark = hx(0x5C3E2A);
    let leaf = hx(0x548C58);
    let leafLight = hx(0x70B068);
    let leafDark = hx(0x3E7848);
    let leafBright = hx(0x98CC7A);

    let p = [];
    p.push(piece(1.2, 3.0, 1.2, bark, 0, 1.5, 0));
    p.push(piece(0.9, 2.0, 0.9, barkDark, 0.15, 3.8, 0));
    p.push(piece(3.4, 2.2, 3.4, leafDark, 0, 5.8, 0));
    p.push(piece(1.9, 1.5, 2.2, leaf, 1.35, 5.7, 0));
    p.push(piece(1.9, 1.5, 2.2, leaf, -1.35, 5.5, 0));
    p.push(piece(2.6, 1.8, 2.6, leafLight, 0, 7.3, 0));
    p.push(piece(1.5, 1.1, 1.5, leafBright, 0.3, 8.5, 0.2));

    join(p).named("arbre_standard_sylve")
}
