// BLOCK EXPRESS — Totem de la Sylve (voxel Forêt, GeoMeshy).
// 17 boxes = 204 triangles (target 100, max 300). Tiered totem with glowing eyes and moss.

const TITLE = "BLOCK EXPRESS — Totem de la Sylve (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let stone = hx(0x8C9484);
    let stoneDark = hx(0x666E66);
    let woodDark = hx(0x523624);
    let totem = hx(0x607C68);
    let totemDark = hx(0x485E50);
    let totemLight = hx(0x7E9C86);
    let gold = hx(0xEBBE46);
    let glow = hx(0x96F5E1);
    let moss = hx(0x6EA660);

    let p = [];
    p.push(piece(2.2, 0.5, 2.2, stone, 0, 0.25, 0));
    p.push(piece(1.7, 0.4, 1.7, stoneDark, 0, 0.7, 0));
    p.push(piece(1.2, 1.8, 1.2, woodDark, 0, 1.8, 0));
    p.push(piece(1.4, 1.4, 1.4, totem, 0, 3.4, 0));
    p.push(piece(1.7, 0.3, 1.7, gold, 0, 4.2, 0));
    p.push(piece(1.9, 1.5, 1.9, totemLight, 0, 5.25, 0));
    p.push(piece(2.0, 0.3, 0.3, totemDark, 0, 5.75, 0.95));
    p.push(piece(0.35, 0.3, 0.2, glow, -0.45, 5.45, 0.98));
    p.push(piece(0.35, 0.3, 0.2, glow, 0.45, 5.45, 0.98));
    p.push(piece(0.3, 0.6, 0.4, gold, 0, 5.1, 1.05));
    p.push(piece(1.5, 0.35, 1.5, gold, 0, 6.15, 0));
    p.push(piece(0.8, 0.6, 0.8, totem, 0, 6.55, 0));
    p.push(piece(0.45, 1.5, 0.8, totemDark, -1.1, 5.0, 0));
    p.push(piece(0.45, 1.5, 0.8, totemDark, 1.1, 5.0, 0));
    p.push(piece(0.4, 0.4, 0.15, glow, 0, 3.5, 0.72));
    p.push(piece(0.4, 0.4, 0.15, glow, 0, 3.0, 0.72));
    p.push(piece(0.7, 0.4, 0.9, moss, -0.95, 1.2, 0.4));

    join(p).named("totem_sylve")
}
