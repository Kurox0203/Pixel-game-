// BLOCK EXPRESS — Voûte de la Sylve (voxel Forêt, GeoMeshy).
// 25 boxes = 300 triangles (target 100, max 300), scaled 0.8. Mossy stone arch, leaf crest and gold seal.

const TITLE = "BLOCK EXPRESS — Voûte de la Sylve (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let stone = hx(0x8C9484);
    let stoneDark = hx(0x5A625C);
    let stoneLight = hx(0xA6AE9A);
    let door = hx(0x3A4640);
    let doorLight = hx(0x4E5E56);
    let woodDark = hx(0x523624);
    let gold = hx(0xEBBE46);
    let goldLight = hx(0xFFE98A);
    let glow = hx(0x96F5E1);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);

    let a = [];
    // Steps.
    a.push(p(5.4, 0.35, 2.2, stoneDark, 0, 0.175, 0.3));
    a.push(p(4.6, 0.35, 1.8, stone, 0, 0.525, 0.2));
    // Stacked pillars.
    a.push(p(0.95, 1.1, 1.0, stoneDark, -2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, stone, -2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, stoneDark, -2.2, 3.65, 0));
    a.push(p(0.95, 1.1, 1.0, stoneDark, 2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, stone, 2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, stoneDark, 2.2, 3.65, 0));
    // Lintel, arch crest and gold band.
    a.push(p(5.7, 0.85, 1.05, stoneLight, 0, 4.25, 0));
    a.push(p(2.6, 0.55, 0.85, stoneDark, 0, 4.92, 0));
    a.push(p(5.0, 0.22, 1.08, gold, 0, 4.25, 0));
    // Leaf crest.
    a.push(p(1.7, 0.45, 0.75, moss, -0.9, 5.35, 0));
    a.push(p(1.7, 0.45, 0.75, moss, 0.9, 5.35, 0));
    a.push(p(0.75, 0.55, 0.75, mossLight, 0, 5.55, 0));
    // Twin doors and plank details.
    a.push(p(1.35, 2.65, 0.35, door, -0.72, 2.05, 0.02));
    a.push(p(1.35, 2.65, 0.35, door, 0.72, 2.05, 0.02));
    a.push(p(1.1, 0.22, 0.16, doorLight, -0.72, 3.0, 0.24));
    a.push(p(1.1, 0.22, 0.16, doorLight, 0.72, 3.0, 0.24));
    // Gold seal with glowing gem and bar.
    a.push(p(1.15, 1.15, 0.22, gold, 0, 2.25, 0.28));
    a.push(p(0.62, 0.62, 0.25, glow, 0, 2.25, 0.42));
    a.push(p(2.25, 0.24, 0.22, goldLight, 0, 2.25, 0.36));
    a.push(p(0.4, 0.5, 0.25, goldLight, 0, 3.05, 0.45));
    // Moss and hanging vines.
    a.push(p(0.9, 0.35, 0.3, mossLight, 0, 6.0, 0.45));
    a.push(p(0.35, 2.2, 0.35, moss, -2.55, 2.5, 0.55));
    a.push(p(0.8, 0.35, 0.5, moss, 1.9, 4.85, 0.5));

    join(a).scale(0.8, 0.8, 0.8).named("voute_foret")
}
