// BLOCK EXPRESS — Nœud Basalte (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Colonnes de basalte étagées.
const TITLE = "BLOCK EXPRESS — Nœud Basalte (voxel)";
const STYLE = "studio";
fn build() {
    let dark = hx(0x302C3A); let basalt = hx(0x4A4652); let light = hx(0x6C6270);
    let ash = hx(0x806E7E); let metal = hx(0x5C5258);
    let p = [];
    p.push(box(4.0, 0.5, 3.8, dark).move(0, 0.25, 0));
    p.push(box(3.2, 0.45, 3.0, basalt).move(0, 0.72, 0));
    p.push(box(1.1, 1.8, 1.1, basalt).move(-0.9, 1.5, -0.4));
    p.push(box(0.9, 0.25, 0.9, light).move(-0.9, 2.5, -0.4));
    p.push(box(1.0, 2.3, 1.0, basalt).move(0.35, 1.75, -0.5));
    p.push(box(0.85, 0.25, 0.85, light).move(0.35, 3.0, -0.5));
    p.push(box(0.9, 1.4, 0.9, metal).move(1.2, 1.3, 0.4));
    p.push(box(0.75, 0.22, 0.75, ash).move(1.2, 2.1, 0.4));
    p.push(box(0.8, 1.1, 0.8, basalt).move(-1.45, 1.1, 0.85));
    p.push(box(0.7, 1.0, 0.7, ash).move(0.4, 1.0, 1.15));
    p.push(box(0.5, 0.35, 0.5, dark).move(-0.2, 0.9, -1.35));
    join(p).named("node_basalte")
}
