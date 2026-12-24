// BLOCK EXPRESS — Nœud Éther Léger (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Éclats d'éther flottant sur un nuage.
const TITLE = "BLOCK EXPRESS — Nœud Éther Léger (voxel)";
const STYLE = "studio";
fn build() {
    let cloudShade = hx(0xDEE4F8); let cloud = hx(0xF6F2FC); let sky = hx(0x9ED4FA);
    let ether = hx(0xB2A4F8); let violet = hx(0x8E7AE0); let light = hx(0xDCD2FF); let glow = hx(0xFFF6D6);
    let p = [];
    p.push(box(4.0, 0.55, 3.8, cloudShade).move(0, 0.275, 0));
    p.push(box(3.2, 0.45, 3.0, cloud).move(0, 0.75, 0));
    p.push(box(1.1, 0.9, 1.1, ether).move(0, 1.5, 0));
    p.push(box(0.85, 0.9, 0.85, light).move(0, 2.55, 0).glowing());
    p.push(box(1.7, 0.4, 0.45, sky).move(0, 2.0, 0));
    p.push(box(0.45, 0.4, 1.7, sky).move(0, 2.0, 0));
    p.push(box(0.6, 0.7, 0.6, violet).move(-1.25, 1.7, 0.5));
    p.push(box(0.55, 0.6, 0.55, ether).move(1.25, 1.6, -0.5));
    p.push(box(0.45, 0.45, 0.45, glow).move(0, 3.35, 0).glowing());
    p.push(box(0.3, 0.3, 0.3, light).move(1.6, 2.35, 0.4).glowing());
    p.push(box(0.8, 0.4, 0.8, cloud).move(-1.45, 1.1, 0.8));
    join(p).named("node_ether_leger")
}
