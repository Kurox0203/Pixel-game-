// BLOCK EXPRESS — Quai de biome Forêt (voxel Forêt, GeoMeshy).
// 55 boxes = 660 triangles (target 400, max 800). Planked dock, lanterns, flag, bench and cargo.

const TITLE = "BLOCK EXPRESS — Quai de biome Forêt (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let wood = hx(0x9C7652);
    let woodDark = hx(0x64462E);
    let woodLight = hx(0xB89466);
    let woodPale = hx(0xD2AE7C);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);
    let gold = hx(0xEBBE46);
    let cream = hx(0xF6ECD2);
    let glow = hx(0xFFE98A);
    let lamp = hx(0x9EE8D2);

    let p = [];
    // Base deck and eight pale planks.
    p.push(piece(8.0, 0.45, 20.0, woodDark, 0, 0.225, 0));
    for i in 0..8 {
        let z = -8.75 + i * 2.5;
        p.push(piece(7.4, 0.16, 1.9, if i % 2 == 0 { woodLight } else { woodPale }, 0, 0.53, z));
    }
    // Six piles with mossy caps.
    for x in [-3.7, 3.7] {
        for z in [-9.0, 0.0, 9.0] {
            p.push(piece(0.65, 3.4, 0.65, woodDark, x, -0.6, z));
            p.push(piece(0.8, 0.25, 0.8, moss, x, 1.25, z));
        }
    }
    // Side rails and four posts.
    p.push(piece(0.18, 0.25, 16.0, moss, -3.95, 1.55, 0));
    p.push(piece(0.18, 0.25, 16.0, moss, 3.95, 1.55, 0));
    for x in [-3.95, 3.95] {
        for z in [-6.0, 6.0] {
            p.push(piece(0.22, 0.9, 0.22, woodDark, x, 1.2, z));
        }
    }
    // Two lanterns: post, housing, glow and cap (4 boxes each).
    for z in [-7.5, 7.5] {
        p.push(piece(0.4, 3.4, 0.4, woodDark, 3.4, 2.0, z));
        p.push(piece(0.9, 0.7, 0.9, gold, 3.4, 4.0, z));
        p.push(piece(0.55, 0.45, 0.55, glow, 3.4, 4.0, z));
        p.push(piece(0.95, 0.18, 0.95, woodDark, 3.4, 4.44, z));
    }
    // Flag pole and green banner.
    p.push(piece(0.3, 4.8, 0.3, woodDark, -3.4, 2.9, -8.4));
    p.push(piece(1.8, 1.25, 0.15, moss, -2.4, 4.6, -8.4));
    // Sign board on two posts, with frame and cream plate.
    p.push(piece(0.2, 2.6, 0.2, woodDark, -1.2, 1.4, -9.6));
    p.push(piece(0.2, 2.6, 0.2, woodDark, 1.2, 1.4, -9.6));
    p.push(piece(2.8, 1.5, 0.22, woodLight, 0, 2.2, -9.6));
    p.push(piece(3.0, 0.2, 0.28, gold, 0, 3.0, -9.6));
    p.push(piece(1.8, 0.6, 0.12, cream, 0, 2.15, -9.45));
    // Bench on the left.
    p.push(piece(1.9, 0.3, 2.6, woodLight, -2.5, 1.3, 2.0));
    p.push(piece(0.28, 1.5, 2.6, woodLight, -3.35, 2.0, 2.0));
    p.push(piece(1.5, 0.65, 0.35, woodDark, -2.5, 0.95, 0.9));
    p.push(piece(1.5, 0.65, 0.35, woodDark, -2.5, 0.95, 3.1));
    // Cargo: crate with band, barrel with two hoops.
    p.push(piece(1.3, 1.2, 1.3, wood, 2.7, 1.2, 3.2));
    p.push(piece(1.4, 0.2, 1.4, gold, 2.7, 1.75, 3.2));
    p.push(piece(1.0, 1.4, 1.0, woodLight, 2.8, 1.3, -3.5));
    p.push(piece(1.1, 0.2, 1.1, woodDark, 2.8, 1.15, -3.5));
    p.push(piece(1.1, 0.2, 1.1, woodDark, 2.8, 1.6, -3.5));
    // Moss ribbons and a small glowing lantern by the bench.
    p.push(piece(0.25, 0.3, 5.0, mossLight, -3.92, 1.75, 1.0));
    p.push(piece(0.75, 0.35, 0.75, moss, -3.7, 1.15, 9.0));
    p.push(piece(0.75, 0.35, 0.75, moss, 3.7, 1.15, 9.0));
    p.push(piece(0.45, 0.55, 0.45, lamp, -2.5, 1.72, 2.0));

    join(p).named("quai_biome_foret")
}
