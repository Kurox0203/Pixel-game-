// BLOCK EXPRESS — Champignon géant Sporange (voxel Forêt, GeoMeshy).
// 20 boxes = 240 triangles (target 250, max 350). Stepped orange cap, cream spots, glow spores.

const TITLE = "BLOCK EXPRESS — Champignon géant Sporange (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let stem = hx(0xECDDC4);
    let stemShade = hx(0xCDB898);
    let cap = hx(0xEB8C48);
    let capLight = hx(0xFCC47A);
    let capDark = hx(0xC86A30);
    let gill = hx(0xCE9E74);
    let spot = hx(0xFFF2D8);
    let glow = hx(0x96F5E1);

    let p = [];
    // Stem and roots.
    p.push(piece(3.0, 2.2, 3.0, stem, 0, 1.1, 0));
    p.push(piece(2.2, 3.2, 2.2, stem, 0, 3.4, 0));
    p.push(piece(1.6, 1.4, 1.6, stemShade, 0, 5.4, 0));
    p.push(piece(1.8, 0.8, 1.3, stemShade, 1.9, 0.4, 0.5));
    p.push(piece(1.6, 0.8, 1.3, stemShade, -1.8, 0.4, -0.3));
    // Stepped cap silhouette in six blocks.
    p.push(piece(9.2, 0.8, 9.2, capDark, 0, 6.4, 0));
    p.push(piece(8.2, 1.6, 8.2, cap, 0, 7.4, 0));
    p.push(piece(6.2, 1.8, 6.2, cap, 0, 8.8, 0));
    p.push(piece(4.2, 1.4, 4.2, capLight, 0, 10.1, 0));
    p.push(piece(2.2, 1.0, 2.2, cap, 0, 11.1, 0));
    p.push(piece(3.2, 0.5, 3.2, capLight, -1.0, 11.0, 1.2));
    // Gills under the rim.
    p.push(piece(6.6, 0.4, 0.8, gill, 0, 5.95, 2.1));
    p.push(piece(6.6, 0.4, 0.8, gill, 0, 5.95, -2.1));
    // Five cream cap spots, laid on the visible front faces of the cap tiers.
    p.push(piece(1.2, 0.6, 0.25, spot, -2.0, 7.35, 4.16));
    p.push(piece(1.4, 0.55, 0.25, spot, 1.9, 7.35, 4.16));
    p.push(piece(1.0, 0.5, 0.25, spot, 1.7, 8.8, 3.16));
    p.push(piece(0.85, 0.4, 0.25, spot, -1.4, 8.9, 3.16));
    p.push(piece(0.8, 0.4, 0.25, spot, 0.4, 10.05, 2.16));
    // Two clusters of glowing spores.
    p.push(piece(0.7, 0.45, 0.7, glow, 3.2, 5.5, 2.4));
    p.push(piece(0.6, 0.4, 0.6, glow, -3.2, 5.6, -2.2));

    join(p).named("champignon_geant_sporange")
}
