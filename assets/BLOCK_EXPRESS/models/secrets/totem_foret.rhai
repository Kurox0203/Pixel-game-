// BLOCK EXPRESS — Totem de la Sylve (voxel Forêt, GeoMeshy).
// 21 boxes = 252 triangles (target 100, max 300), scaled 0.75. Forest totem with antlers, moss and runes.

const TITLE = "BLOCK EXPRESS — Totem de la Sylve (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let stone = hx(0x8C9484);
    let stoneDark = hx(0x5E665E);
    let woodDark = hx(0x523624);
    let totem = hx(0x607C68);
    let totemDark = hx(0x485E50);
    let totemLight = hx(0x86A48E);
    let gold = hx(0xEBBE46);
    let goldLight = hx(0xFFE98A);
    let glow = hx(0x96F5E1);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);

    let a = [];
    // Stepped stone and wooden base.
    a.push(p(2.4, 0.45, 2.4, stone, 0, 0.225, 0));
    a.push(p(1.9, 0.35, 1.9, stoneDark, 0, 0.625, 0));
    a.push(p(1.15, 1.8, 1.15, woodDark, 0, 1.7, 0));
    // Carved body, belt and head.
    a.push(p(1.5, 1.5, 1.4, totem, 0, 3.35, 0));
    a.push(p(1.65, 0.28, 1.55, totemDark, 0, 4.14, 0));
    a.push(p(1.9, 1.5, 1.9, totemLight, 0, 5.0, 0));
    // Gold crown and leaf finial.
    a.push(p(2.05, 0.3, 2.05, gold, 0, 5.84, 0));
    a.push(p(0.95, 0.55, 0.95, totem, 0, 6.26, 0));
    a.push(p(1.3, 0.42, 0.9, mossLight, 0, 6.74, 0));
    // Branch antlers and leaf tufts.
    a.push(p(0.45, 1.6, 0.7, woodDark, -1.15, 5.35, 0));
    a.push(p(0.45, 1.6, 0.7, woodDark, 1.15, 5.35, 0));
    a.push(p(0.8, 0.45, 0.6, moss, -1.25, 6.25, 0.15));
    a.push(p(0.8, 0.45, 0.6, moss, 1.25, 6.25, 0.15));
    // Carved face.
    a.push(p(0.36, 0.3, 0.18, glow, -0.45, 5.18, 0.97));
    a.push(p(0.36, 0.3, 0.18, glow, 0.45, 5.18, 0.97));
    a.push(p(1.15, 0.26, 0.2, totemDark, 0, 5.58, 0.95));
    a.push(p(0.55, 0.26, 0.2, goldLight, 0, 4.76, 0.96));
    // Chest rune, gem and moss.
    a.push(p(0.58, 0.58, 0.18, glow, 0, 3.38, 0.78));
    a.push(p(0.34, 0.34, 0.22, gold, 0, 4.46, 0.82));
    a.push(p(0.8, 0.35, 0.55, moss, -0.9, 0.95, 0.55));
    a.push(p(0.95, 1.3, 0.35, moss, 0.1, 4.15, -0.9));

    join(a).scale(0.75, 0.75, 0.75).named("totem_foret")
}
