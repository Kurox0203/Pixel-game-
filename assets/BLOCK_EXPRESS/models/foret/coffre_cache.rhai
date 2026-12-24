// BLOCK EXPRESS — Coffre caché (kit Forêt, GeoMeshy).
// 21 boxes = 252 triangles (target 150, max 350). Violet moss-covered mystery chest.

const TITLE = "BLOCK EXPRESS — Coffre caché (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let body = hx(0x8E70C0);
    let bodyDark = hx(0x624A88);
    let bodyLight = hx(0xB896E8);
    let gold = hx(0xD8B24A);
    let goldLight = hx(0xFFE98A);
    let cream = hx(0xF6ECD2);
    let dark = hx(0x2F2A3E);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);
    let glow = hx(0x96F5E1);

    let p = [];
    // Feet.
    p.push(piece(0.5, 0.35, 1.8, bodyDark, -1.1, 0.175, 0));
    p.push(piece(0.5, 0.35, 1.8, bodyDark, 1.1, 0.175, 0));
    // Body and raised front panel.
    p.push(piece(3.0, 1.5, 1.9, body, 0, 1.05, 0));
    p.push(piece(2.2, 0.8, 0.16, bodyDark, 0, 1.05, 0.98));
    // Stepped lid.
    p.push(piece(3.1, 0.55, 2.0, bodyLight, 0, 1.95, 0));
    p.push(piece(2.5, 0.35, 1.6, body, 0, 2.35, 0));
    // Gold bands on body and lid.
    p.push(piece(0.22, 1.5, 2.0, gold, -0.8, 1.05, 0));
    p.push(piece(0.22, 1.5, 2.0, gold, 0.8, 1.05, 0));
    p.push(piece(0.22, 0.6, 2.02, gold, -0.8, 1.95, 0));
    p.push(piece(0.22, 0.6, 2.02, gold, 0.8, 1.95, 0));
    // Four dark corner posts.
    p.push(piece(0.25, 1.55, 0.25, bodyDark, -1.45, 1.05, 0.9));
    p.push(piece(0.25, 1.55, 0.25, bodyDark, 1.45, 1.05, 0.9));
    p.push(piece(0.25, 1.55, 0.25, bodyDark, -1.45, 1.05, -0.9));
    p.push(piece(0.25, 1.55, 0.25, bodyDark, 1.45, 1.05, -0.9));
    // Lock plate, latch, keyhole and glowing rune.
    p.push(piece(0.6, 0.65, 0.2, gold, 0, 1.35, 1.02));
    p.push(piece(0.3, 0.3, 0.16, cream, 0, 1.65, 1.12));
    p.push(piece(0.12, 0.28, 0.1, dark, 0, 1.25, 1.14));
    p.push(piece(0.35, 0.35, 0.14, glow, 0, 0.98, 1.06));
    // Lid handle and moss growth.
    p.push(piece(1.2, 0.2, 0.25, goldLight, 0, 2.58, 0));
    p.push(piece(1.9, 0.3, 1.0, moss, -0.3, 2.62, 0.35));
    p.push(piece(0.55, 1.1, 0.45, mossLight, 1.25, 1.2, 0.95));

    join(p).named("coffre_cache")
}
