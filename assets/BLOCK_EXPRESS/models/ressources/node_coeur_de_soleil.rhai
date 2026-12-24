// BLOCK EXPRESS — Nœud rare Cœur de Soleil (voxel, GeoMeshy).
// 18 boxes = 216 triangles (rare_node target 150, max 300). Cristal solaire rayonnant sur socle de grès.
const TITLE = "BLOCK EXPRESS — Nœud Cœur de Soleil (voxel)";
const STYLE = "studio";
fn build() {
    let dark = hx(0x8A6640); let sand = hx(0xB48E5C); let sandLight = hx(0xD4AE78);
    let gold = hx(0xFFC648); let light = hx(0xFFE89A); let white = hx(0xFFF8D8);
    let p = [];
    p.push(box(4.8, 0.6, 4.6, dark).move(0, 0.3, 0));
    p.push(box(4.0, 0.5, 3.8, sand).move(0, 0.85, 0));
    p.push(box(3.0, 0.45, 2.8, sandLight).move(0, 1.3, 0));
    p.push(box(1.9, 1.9, 1.9, gold).move(0, 2.6, 0));
    p.push(box(1.2, 1.2, 1.5, white).move(0, 2.6, 0.25).glowing());
    p.push(box(0.7, 1.0, 0.7, gold).move(0, 4.05, 0));
    p.push(box(0.8, 0.65, 0.8, light).move(0, 1.9, 0));
    p.push(box(1.2, 0.55, 0.65, light).move(-1.65, 2.65, 0));
    p.push(box(1.2, 0.55, 0.65, gold).move(1.65, 2.65, 0));
    p.push(box(0.65, 0.55, 1.2, light).move(0, 2.65, 1.65));
    p.push(box(0.65, 0.55, 1.2, gold).move(0, 2.65, -1.65));
    p.push(box(0.6, 0.5, 0.6, light).move(-1.0, 3.35, 0.8));
    p.push(box(0.6, 0.5, 0.6, gold).move(1.0, 3.35, 0.8));
    p.push(box(0.55, 0.45, 0.55, gold).move(-1.0, 2.0, -0.8));
    p.push(box(0.55, 0.45, 0.55, light).move(1.0, 2.0, -0.8));
    p.push(box(0.35, 0.35, 0.35, white).move(-1.5, 3.2, 0.4).glowing());
    p.push(box(0.35, 0.35, 0.35, white).move(1.5, 2.1, 0.4).glowing());
    p.push(box(0.45, 0.45, 0.45, white).move(0, 4.8, 0).glowing());
    join(p).named("node_coeur_de_soleil")
}
