// BLOCK EXPRESS — Champignon géant de bois (voxel Forêt, GeoMeshy).
// 20 boxes = 240 triangles (target 250, max 350). Pale woodland cap, warm cream spots.

const TITLE = "BLOCK EXPRESS — Champignon géant de bois (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let stem = hx(0xE6D2B2);
    let stemDark = hx(0xC4AA86);
    let cap = hx(0xD8A066);
    let capLight = hx(0xF0CC98);
    let capDark = hx(0xB27C48);
    let gill = hx(0xC89A70);
    let spot = hx(0xFFF1D0);
    let glow = hx(0x9EE8D2);

    let p = [];
    // Sturdy stem with a dark collar and roots.
    p.push(piece(2.8, 2.0, 2.8, stem, 0, 1.0, 0));
    p.push(piece(2.3, 3.0, 2.3, stemDark, 0.1, 3.2, 0));
    p.push(piece(1.7, 1.3, 1.7, stem, 0.1, 5.1, 0));
    p.push(piece(3.3, 0.45, 3.3, stemDark, 0.1, 4.55, 0));
    p.push(piece(1.7, 0.7, 1.2, stemDark, 1.8, 0.35, 0.4));
    p.push(piece(1.6, 0.7, 1.2, stemDark, -1.7, 0.35, -0.4));
    // Broad stepped cap.
    p.push(piece(8.6, 0.75, 8.6, capDark, 0.1, 6.2, 0));
    p.push(piece(7.6, 1.4, 7.6, cap, 0.1, 7.15, 0));
    p.push(piece(5.8, 1.7, 5.8, cap, 0.1, 8.5, 0));
    p.push(piece(3.9, 1.3, 3.9, capLight, 0.1, 9.8, 0));
    p.push(piece(2.0, 0.9, 2.0, cap, 0.1, 10.8, 0));
    p.push(piece(2.6, 0.45, 2.6, capLight, -1.0, 10.55, 1.0));
    // Gills.
    p.push(piece(6.0, 0.4, 0.8, gill, 0.1, 5.75, 2.0));
    p.push(piece(6.0, 0.4, 0.8, gill, 0.1, 5.75, -2.0));
    // Four cream spots, laid on the visible front faces of the cap tiers.
    p.push(piece(1.2, 0.55, 0.25, spot, -1.9, 7.15, 3.86));
    p.push(piece(1.3, 0.5, 0.25, spot, 1.8, 7.15, 3.86));
    p.push(piece(1.0, 0.45, 0.25, spot, 1.4, 8.55, 2.96));
    p.push(piece(0.8, 0.4, 0.25, spot, -1.2, 8.5, 2.96));
    // One luminous spore cluster and a small tip.
    p.push(piece(0.65, 0.4, 0.65, glow, 2.9, 5.35, 2.2));
    p.push(piece(0.6, 0.35, 0.6, glow, -2.9, 5.35, -2.0));

    join(p).named("champignon_geant_bois")
}
