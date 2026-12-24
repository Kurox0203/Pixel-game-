// BLOCK EXPRESS — Panneau de la Sylve (voxel Forêt, GeoMeshy).
// 6 boxes = 72 triangles (max 80). Carved wooden sign with gold leaf emblem.

const TITLE = "BLOCK EXPRESS — Panneau de la Sylve (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let post = hx(0x7C583A);
    let board = hx(0xB89466);
    let woodLight = hx(0xD2AE7C);
    let woodDark = hx(0x5C3E2A);
    let gold = hx(0xEBBE46);
    let cream = hx(0xF6ECD2);

    let p = [];
    p.push(piece(0.32, 2.8, 0.32, post, 0, 1.4, 0));
    p.push(piece(2.6, 1.2, 0.22, board, 0, 2.35, 0));
    p.push(piece(2.8, 0.2, 0.34, woodDark, 0, 3.05, 0));
    p.push(piece(2.4, 0.2, 0.28, woodDark, 0, 1.62, 0));
    p.push(piece(0.55, 0.55, 0.12, gold, 0, 2.4, 0.17));
    p.push(piece(1.4, 0.16, 0.12, cream, -0.25, 1.95, 0.17));

    join(p).named("panneau_sylve")
}
