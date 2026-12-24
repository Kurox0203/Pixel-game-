// BLOCK EXPRESS — Moussarbre (voxel Forêt, GeoMeshy).
// 24 boxes = 288 triangles (target 100, max 300), scaled 0.68. Guardian treant with antler arms and runes.

const TITLE = "BLOCK EXPRESS — Moussarbre (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let bark = hx(0x5C3E2A);
    let barkDark = hx(0x46301F);
    let barkLight = hx(0x765236);
    let moss = hx(0x6EA660);
    let mossLight = hx(0x8CC474);
    let leaf = hx(0x548C58);
    let leafDark = hx(0x3E7848);
    let leafBright = hx(0x98CC7A);
    let glow = hx(0x96F5E1);

    let a = [];
    // Four spreading roots.
    a.push(p(1.4, 0.8, 2.8, barkDark, 0, 0.4, 1.8));
    a.push(p(1.4, 0.8, 2.8, barkDark, 0, 0.4, -1.8));
    a.push(p(2.8, 0.8, 1.4, barkDark, 1.8, 0.4, 0));
    a.push(p(2.8, 0.8, 1.4, barkDark, -1.8, 0.4, 0));
    // Trunk.
    a.push(p(3.0, 2.8, 2.8, bark, 0, 2.0, 0));
    a.push(p(2.4, 2.6, 2.4, barkLight, 0, 4.5, 0));
    a.push(p(1.2, 2.0, 0.25, bark, 0, 2.5, 1.5));
    // Face: eyes, brows and mouth.
    a.push(p(0.38, 0.32, 0.2, glow, -0.62, 5.0, 1.32));
    a.push(p(0.38, 0.32, 0.2, glow, 0.62, 5.0, 1.32));
    a.push(p(0.8, 0.26, 0.28, moss, -0.62, 5.45, 1.35));
    a.push(p(0.8, 0.26, 0.28, moss, 0.62, 5.45, 1.35));
    a.push(p(0.75, 0.26, 0.22, barkDark, 0, 4.42, 1.32));
    // Raised antler arms and hands.
    a.push(p(0.75, 2.6, 0.75, bark, -2.05, 4.9, 0));
    a.push(p(0.75, 2.6, 0.75, bark, 2.05, 4.9, 0));
    a.push(p(1.1, 0.85, 1.1, barkLight, -2.05, 6.35, 0.2));
    a.push(p(1.1, 0.85, 1.1, barkLight, 2.05, 6.35, 0.2));
    // Layered crown.
    a.push(p(4.4, 1.5, 4.0, leafDark, 0, 7.25, 0));
    a.push(p(3.1, 1.4, 2.9, leaf, 0, 8.35, 0));
    a.push(p(1.7, 1.05, 1.7, leafBright, 0, 9.3, 0));
    a.push(p(2.2, 1.2, 1.6, leaf, 0, 7.1, 2.0));
    a.push(p(2.0, 1.1, 1.5, leafDark, 0, 7.0, -2.0));
    // Runes and moss.
    a.push(p(0.55, 0.65, 0.2, glow, 0, 2.9, 1.52));
    a.push(p(1.0, 0.5, 0.8, moss, -1.4, 6.8, 0.8));
    a.push(p(0.9, 1.1, 0.3, moss, 0.9, 3.0, 1.45));

    join(a).scale(0.68, 0.68, 0.68).named("gardien_foret")
}
