// BLOCK EXPRESS — Nœud Plume de Nuage (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Plume voxel étagée sur coussin de nuage.
const TITLE = "BLOCK EXPRESS — Nœud Plume de Nuage (voxel)";
const STYLE = "studio";
fn build() {
    let cloudShade = hx(0xDEE4F8); let cloud = hx(0xF6F2FC); let pink = hx(0xFAE0EC);
    let pale = hx(0xC8DCF8); let glow = hx(0xFFF6D6);
    let p = [];
    p.push(box(4.0, 0.55, 3.8, cloudShade).move(0, 0.275, 0));
    p.push(box(3.2, 0.45, 3.0, cloud).move(0, 0.75, 0));
    p.push(box(0.35, 2.5, 0.4, pale).move(-0.4, 1.75, 0));
    p.push(box(1.1, 0.42, 0.5, cloud).move(-1.0, 1.45, 0));
    p.push(box(1.0, 0.42, 0.5, pink).move(0.25, 1.45, 0));
    p.push(box(1.5, 0.45, 0.5, pink).move(-1.25, 2.1, 0));
    p.push(box(1.3, 0.45, 0.5, cloud).move(0.45, 2.1, 0));
    p.push(box(1.15, 0.45, 0.5, cloud).move(-1.0, 2.75, 0));
    p.push(box(0.95, 0.45, 0.5, pink).move(0.2, 2.75, 0));
    p.push(box(0.65, 0.5, 0.55, glow).move(-0.5, 3.2, 0).glowing());
    p.push(box(0.6, 0.3, 0.6, pale).move(1.35, 0.65, 0.85));
    join(p).named("node_plume_de_nuage")
}
