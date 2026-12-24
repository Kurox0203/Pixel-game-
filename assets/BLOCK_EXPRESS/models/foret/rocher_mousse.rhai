// BLOCK EXPRESS — Rocher moussu (voxel Forêt, GeoMeshy).
// 10 boxes = 120 triangles (target 60, max 200). Clustered voxel rocks with moss and lichen.

const TITLE = "BLOCK EXPRESS — Rocher moussu (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let stone = hx(0x8C9484);
    let stoneDark = hx(0x666E66);
    let stoneLight = hx(0xA8B09C);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);
    let glow = hx(0x9EE8D2);

    let p = [];
    p.push(piece(3.6, 2.0, 3.0, stone, 0, 1.0, 0));
    p.push(piece(2.8, 1.6, 2.4, stoneLight, 0.5, 2.3, 0.2));
    p.push(piece(2.2, 1.4, 2.0, stoneDark, -1.6, 1.2, 0.5));
    p.push(piece(1.8, 1.1, 1.6, stone, 1.9, 1.5, -0.4));
    p.push(piece(1.5, 1.0, 1.2, stoneLight, -0.2, 1.1, 1.7));
    p.push(piece(1.5, 1.0, 1.3, stone, -0.4, 3.2, -0.1));
    p.push(piece(0.5, 1.5, 0.4, stoneDark, 0.6, 1.6, 1.45));
    p.push(piece(2.8, 0.45, 2.0, moss, -0.3, 2.95, 0.1));
    p.push(piece(1.2, 0.4, 1.0, mossLight, 1.6, 2.0, 0.2));
    p.push(piece(0.5, 0.25, 0.5, glow, -1.6, 1.85, 0.85));

    join(p).named("rocher_mousse")
}
