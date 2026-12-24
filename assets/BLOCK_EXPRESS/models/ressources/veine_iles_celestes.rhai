// BLOCK EXPRESS — Grande veine co-op Îles célestes (voxel, GeoMeshy).
// 32 boxes = 384 triangles (coop_vein target 300, max 500). Îlot de nuage et grand gisement d'Éclats d'Étoile.
const TITLE = "BLOCK EXPRESS — Veine co-op Îles célestes (voxel)";
const STYLE = "studio";
fn build() {
    let cloud = hx(0xF6F2FC); let shade = hx(0xDEE4F8); let pink = hx(0xFAE0EC);
    let sky = hx(0x9ED4FA); let gold = hx(0xFAD878); let star = hx(0xFFEEA8);
    let white = hx(0xFFF8E0); let ether = hx(0xB2A4F8); let violet = hx(0x8E7AE0);
    let glow = hx(0xFFF6D6);
    let p = [];
    p.push(box(6.4, 0.7, 6.2, shade).move(0, 0.35, 0));
    p.push(box(5.6, 0.6, 5.4, cloud).move(0, 1.0, 0));
    p.push(box(4.4, 0.5, 4.2, pink).move(0, 1.55, 0));
    p.push(box(1.8, 1.0, 1.8, cloud).move(-2.9, 0.9, 0.6));
    p.push(box(1.6, 0.9, 1.6, pink).move(2.9, 0.85, -0.6));
    p.push(box(1.4, 0.8, 1.4, cloud).move(0.3, 0.8, 2.9));
    p.push(box(2.2, 3.6, 2.2, gold).move(0, 3.5, 0));
    p.push(box(1.4, 1.4, 1.4, star).move(0, 6.0, 0));
    p.push(box(0.8, 0.8, 0.8, white).move(0, 7.1, 0).glowing());
    p.push(box(0.75, 2.0, 0.9, star).move(0, 4.0, 0));
    p.push(box(0.9, 1.8, 0.8, gold).move(0, 3.2, 0));
    p.push(box(1.8, 0.75, 0.9, star).move(-2.0, 3.5, 0));
    p.push(box(1.8, 0.75, 0.9, gold).move(2.0, 3.5, 0));
    p.push(box(0.9, 0.8, 1.8, star).move(0, 3.5, 2.0));
    p.push(box(0.9, 0.8, 1.8, gold).move(0, 3.5, -2.0));
    p.push(box(1.4, 2.6, 1.4, ether).move(-2.0, 2.95, 0.6));
    p.push(box(0.85, 0.85, 0.85, white).move(-2.0, 4.7, 0.6));
    p.push(box(1.35, 2.4, 1.35, star).move(2.0, 2.9, -0.5));
    p.push(box(0.8, 0.8, 0.8, white).move(2.0, 4.4, -0.5));
    p.push(box(1.1, 1.9, 1.1, gold).move(0.35, 2.75, 2.0));
    p.push(box(0.7, 0.7, 0.7, white).move(0.35, 4.05, 2.0));
    p.push(box(1.15, 1.9, 1.15, ether).move(-0.3, 2.7, -2.0));
    p.push(box(0.7, 0.65, 0.7, white).move(-0.3, 3.95, -2.0));
    p.push(box(0.7, 1.5, 0.7, gold).move(1.75, 2.1, 1.65));
    p.push(box(0.65, 1.3, 0.65, star).move(-1.65, 2.05, 1.75));
    p.push(box(0.7, 1.2, 0.7, ether).move(1.55, 2.0, -1.75));
    p.push(box(0.5, 0.5, 0.5, glow).move(1.0, 4.9, 1.0).glowing());
    p.push(box(0.4, 0.4, 0.4, glow).move(-1.9, 4.2, 1.2).glowing());
    p.push(box(0.4, 0.4, 0.4, glow).move(1.9, 3.7, -1.0).glowing());
    p.push(box(0.35, 0.35, 0.35, glow).move(-0.8, 2.7, -2.5).glowing());
    p.push(box(0.55, 0.4, 0.55, violet).move(2.8, 1.35, 1.0));
    p.push(box(0.7, 0.4, 0.7, sky).move(-2.7, 1.3, -1.1));
    join(p).named("veine_iles_celestes")
}
