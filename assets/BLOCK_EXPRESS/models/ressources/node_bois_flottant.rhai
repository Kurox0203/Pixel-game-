// BLOCK EXPRESS — Nœud Bois Flottant (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Bois flotté posé sur un nuage.
const TITLE = "BLOCK EXPRESS — Nœud Bois Flottant (voxel)";
const STYLE = "studio";
fn build() {
    let cloudShade = hx(0xDEE4F8); let cloud = hx(0xF6F2FC); let wood = hx(0xC6AA84);
    let woodDark = hx(0x96785C); let woodLight = hx(0xE0CAA4); let leaf = hx(0xA4DCBE);
    let leafLight = hx(0xCAF0D8); let star = hx(0xFFEC96); let cut = hx(0xF0DCB8);
    let p = [];
    p.push(box(4.0, 0.55, 3.8, cloudShade).move(0, 0.275, 0));
    p.push(box(3.0, 0.45, 2.8, cloud).move(0, 0.75, 0));
    p.push(box(3.2, 0.8, 1.0, wood).move(-0.2, 1.3, -0.6));
    p.push(box(2.4, 0.7, 0.9, woodLight).move(0.4, 1.25, 0.45));
    p.push(box(1.6, 0.65, 0.85, woodDark).move(-0.5, 1.95, 0));
    p.push(box(0.14, 0.72, 0.86, cut).move(1.42, 1.3, -0.6));
    p.push(box(0.14, 0.63, 0.78, cut).move(1.62, 1.25, 0.45));
    p.push(box(0.5, 0.9, 0.5, leaf).move(1.35, 1.85, 0.05));
    p.push(box(0.75, 0.35, 0.75, leafLight).move(1.35, 2.42, 0.05));
    p.push(box(0.75, 0.4, 0.7, cloud).move(-1.45, 1.1, 0.8));
    p.push(box(0.35, 0.35, 0.35, star).move(-1.45, 1.5, 0.75).glowing());
    join(p).named("node_bois_flottant")
}
