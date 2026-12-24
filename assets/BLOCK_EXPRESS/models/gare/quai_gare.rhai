// BLOCK EXPRESS — Quai de gare (voxel, GeoMeshy Rhai).
// Long wooden platform (9 x 70 studs) with coral edge, flag, number board,
// two lamp posts, a bench, bollards and rope rail. 32 boxes = 384 tris (max 400).

const TITLE = "BLOCK EXPRESS quai de gare (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [8.5, 11.0], width: [8.5, 12.0], depth: [69.0, 71.0] };

fn blk(w, h, d, c, x, y, z) {
    box(w, h, d, c).move(x, y, z)
}

fn build() {
    let p = [];
    let wood = hx(0xA88A64);
    let woodDark = hx(0x6E563C);
    let woodLight = hx(0xC6A478);
    let coral = hx(0xE86A4A);
    let dark = hx(0x3C424E);
    let steel = hx(0x6A7280);
    let cream = hx(0xF6ECD2);
    let lamp = hx(0xFFE08A);
    let gold = hx(0xE6B45C);

    // deck, coral edge and underside beams
    p.push(blk(9.0, 0.5, 70.0, wood, 0, 1.15, 0));
    p.push(blk(0.5, 0.3, 70.0, coral, -4.35, 1.48, 0));
    p.push(blk(0.5, 0.55, 70.0, woodDark, -2.8, 0.75, 0));
    p.push(blk(0.5, 0.55, 70.0, woodDark, 2.8, 0.75, 0));

    // plank seams
    for z in [-26, -13, 0, 13, 26] {
        p.push(blk(8.6, 0.08, 0.45, woodLight, 0.1, 1.44, z));
    }

    // flag pole, coral flag, gold finial
    p.push(blk(1.1, 0.7, 1.1, dark, 3.0, 1.75, -25));
    p.push(blk(0.42, 8.0, 0.42, steel, 3.0, 5.9, -25));
    p.push(blk(2.7, 1.8, 0.2, coral, 4.35, 8.35, -25));
    p.push(blk(0.62, 0.42, 0.62, gold, 3.0, 10.05, -25));

    // number board on two posts
    p.push(blk(0.28, 2.3, 0.28, woodDark, -0.85, 2.5, -17));
    p.push(blk(0.28, 2.3, 0.28, woodDark, 0.85, 2.5, -17));
    p.push(blk(2.7, 1.9, 0.22, cream, 0, 4.25, -17));
    p.push(blk(2.2, 1.4, 0.16, hx(0xE88658), 0, 4.25, -16.86));

    // two lamp posts
    for lz in [-10, 15] {
        p.push(blk(0.9, 0.4, 0.9, dark, -3.1, 1.6, lz));
        p.push(blk(0.4, 6.2, 0.4, dark, -3.1, 4.8, lz));
        p.push(blk(1.25, 0.95, 1.25, lamp, -3.1, 8.15, lz));
    }

    // bench
    p.push(blk(2.4, 0.4, 4.4, woodLight, 1.2, 2.45, -3));
    p.push(blk(0.32, 1.7, 4.4, wood, 2.25, 3.35, -3));
    p.push(blk(1.9, 0.7, 0.45, dark, 1.2, 1.72, -4.7));
    p.push(blk(1.9, 0.7, 0.45, dark, 1.2, 1.72, -1.3));

    // bollards and rope rails
    for bz in [-31, -22, 22, 31] {
        p.push(blk(0.5, 1.2, 0.5, dark, 3.75, 1.95, bz));
    }
    p.push(blk(0.12, 0.16, 9.0, gold, 3.75, 2.28, -26.5));
    p.push(blk(0.12, 0.16, 9.0, gold, 3.75, 2.28, 26.5));

    join(p).named("quai_gare")
}
