// BLOCK EXPRESS — Nœud Braise Vive (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Charbon basaltique et braises incandescentes.
const TITLE = "BLOCK EXPRESS — Nœud Braise Vive (voxel)";
const STYLE = "studio";
fn build() {
    let dark = hx(0x302C3A); let basalt = hx(0x4A4652); let ash = hx(0x806E7E);
    let magma = hx(0xE84A2C); let lava = hx(0xFA7E30); let light = hx(0xFFBA48);
    let p = [];
    p.push(box(4.0, 0.5, 3.8, dark).move(0, 0.25, 0));
    p.push(box(3.2, 0.45, 3.0, basalt).move(0, 0.72, 0));
    p.push(box(1.3, 0.9, 1.2, magma).move(0, 1.25, 0).glowing());
    p.push(box(0.9, 0.7, 0.9, lava).move(-0.8, 1.25, 0.5).glowing());
    p.push(box(0.8, 0.8, 0.8, light).move(0.65, 1.35, 0.35).glowing());
    p.push(box(0.55, 0.6, 0.55, magma).move(0.3, 1.6, -0.75).glowing());
    p.push(box(0.9, 0.6, 0.8, basalt).move(-1.35, 0.95, -0.65));
    p.push(box(0.8, 0.55, 0.8, dark).move(1.3, 0.9, -0.8));
    p.push(box(0.7, 0.4, 0.7, ash).move(-0.7, 0.85, 1.25));
    p.push(box(0.35, 0.35, 0.35, light).move(0, 1.9, 0).glowing());
    p.push(box(0.45, 0.35, 0.45, magma).move(1.35, 0.95, 0.9).glowing());
    join(p).named("node_braise_vive")
}
