// BLOCK EXPRESS — Coffre du chemin (kit Forêt, GeoMeshy).
// 20 boxes = 240 triangles (target 150, max 350). Oak chest, gold bands, stepped lid.

const TITLE = "BLOCK EXPRESS — Coffre du chemin (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let wood = hx(0xA97845);
    let woodDark = hx(0x7A5230);
    let woodLight = hx(0xC99A63);
    let gold = hx(0xEBBE46);
    let goldLight = hx(0xFFE98A);
    let cream = hx(0xF6ECD2);
    let dark = hx(0x2F3540);

    let p = [];
    // Feet.
    p.push(piece(0.5, 0.35, 1.8, woodDark, -1.1, 0.175, 0));
    p.push(piece(0.5, 0.35, 1.8, woodDark, 1.1, 0.175, 0));
    // Body and raised front panel.
    p.push(piece(3.0, 1.5, 1.9, wood, 0, 1.05, 0));
    p.push(piece(2.2, 0.8, 0.16, woodDark, 0, 1.05, 0.98));
    // Stepped lid.
    p.push(piece(3.1, 0.55, 2.0, woodLight, 0, 1.95, 0));
    p.push(piece(2.5, 0.35, 1.6, wood, 0, 2.35, 0));
    // Gold bands on body and lid.
    p.push(piece(0.22, 1.5, 2.0, gold, -0.8, 1.05, 0));
    p.push(piece(0.22, 1.5, 2.0, gold, 0.8, 1.05, 0));
    p.push(piece(0.22, 0.6, 2.02, gold, -0.8, 1.95, 0));
    p.push(piece(0.22, 0.6, 2.02, gold, 0.8, 1.95, 0));
    // Four dark corner posts.
    p.push(piece(0.25, 1.55, 0.25, woodDark, -1.45, 1.05, 0.9));
    p.push(piece(0.25, 1.55, 0.25, woodDark, 1.45, 1.05, 0.9));
    p.push(piece(0.25, 1.55, 0.25, woodDark, -1.45, 1.05, -0.9));
    p.push(piece(0.25, 1.55, 0.25, woodDark, 1.45, 1.05, -0.9));
    // Lock plate, latch and keyhole.
    p.push(piece(0.6, 0.65, 0.2, gold, 0, 1.35, 1.02));
    p.push(piece(0.3, 0.3, 0.16, cream, 0, 1.65, 1.12));
    p.push(piece(0.12, 0.28, 0.1, dark, 0, 1.25, 1.14));
    // Lid handle and two gold side studs.
    p.push(piece(1.2, 0.2, 0.25, goldLight, 0, 2.58, 0));
    p.push(piece(0.25, 0.25, 0.25, gold, -1.55, 0.55, 0.7));
    p.push(piece(0.25, 0.25, 0.25, gold, 1.55, 0.55, 0.7));

    join(p).named("coffre_chemin")
}
