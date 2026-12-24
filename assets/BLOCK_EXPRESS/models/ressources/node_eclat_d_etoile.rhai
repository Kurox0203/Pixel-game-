// BLOCK EXPRESS — Nœud rare Éclat d'Étoile (voxel, GeoMeshy).
// 18 boxes = 216 triangles (rare_node target 150, max 300). Étoile de cristal dorée sur nuage rose.
const TITLE = "BLOCK EXPRESS — Nœud Éclat d'Étoile (voxel)";
const STYLE = "studio";
fn build() {
    let cloudShade = hx(0xDEE4F8); let cloud = hx(0xF6F2FC); let pink = hx(0xFAE0EC);
    let gold = hx(0xFAD878); let star = hx(0xFFEEA8); let white = hx(0xFFF8E0); let glow = hx(0xFFF6D6);
    let violet = hx(0xB2A4F8);
    let p = [];
    p.push(box(4.8, 0.6, 4.6, cloudShade).move(0, 0.3, 0));
    p.push(box(4.0, 0.5, 3.8, cloud).move(0, 0.85, 0));
    p.push(box(3.0, 0.4, 2.8, pink).move(0, 1.3, 0));
    p.push(box(1.4, 1.4, 1.2, gold).move(0, 2.9, 0));
    p.push(box(0.6, 1.2, 0.8, star).move(0, 4.1, 0));
    p.push(box(0.6, 1.1, 0.8, gold).move(0, 1.75, 0));
    p.push(box(1.1, 0.6, 0.8, star).move(-1.35, 2.9, 0));
    p.push(box(1.1, 0.6, 0.8, gold).move(1.35, 2.9, 0));
    p.push(box(0.7, 0.7, 1.1, star).move(0, 2.9, 1.15));
    p.push(box(0.65, 0.65, 0.55, white).move(0, 2.9, 0.58).glowing());
    p.push(box(0.55, 0.55, 0.55, gold).move(-1.75, 3.55, 0.45));
    p.push(box(0.55, 0.55, 0.55, star).move(1.75, 3.55, 0.45));
    p.push(box(0.5, 0.5, 0.5, star).move(-1.55, 2.15, -0.65));
    p.push(box(0.5, 0.5, 0.5, gold).move(1.55, 2.15, -0.65));
    p.push(box(0.35, 0.35, 0.35, white).move(-0.8, 4.4, 0.4).glowing());
    p.push(box(0.35, 0.35, 0.35, white).move(0.8, 2.0, 1.2).glowing());
    p.push(box(0.85, 0.45, 0.85, cloud).move(-1.6, 1.15, 1.0));
    p.push(box(0.8, 0.4, 0.8, pink).move(1.6, 1.1, -1.0));
    join(p).named("node_eclat_d_etoile")
}
