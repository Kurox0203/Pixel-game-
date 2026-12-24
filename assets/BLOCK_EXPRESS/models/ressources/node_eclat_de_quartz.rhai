// BLOCK EXPRESS — Nœud Éclat de Quartz (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Grappe de quartz sur roche sombre.
const TITLE = "BLOCK EXPRESS — Nœud Éclat de Quartz (voxel)";
const STYLE = "studio";
fn build() {
    let rockDark = hx(0x5A4E40); let stone = hx(0x8A7E6C); let quartz = hx(0xA0E2E8);
    let light = hx(0xD8F8FA); let dark = hx(0x5AAEB8); let glow = hx(0xF0FFFF);
    let p = [];
    p.push(box(3.8, 0.5, 3.4, rockDark).move(0, 0.25, 0));
    p.push(box(2.8, 0.4, 2.6, stone).move(0, 0.68, 0));
    p.push(box(1.0, 2.2, 1.0, quartz).move(-0.5, 1.6, 0));
    p.push(box(0.6, 0.7, 0.6, light).move(-0.5, 3.05, 0));
    p.push(box(0.8, 1.6, 0.8, dark).move(0.75, 1.35, 0.3));
    p.push(box(0.5, 0.5, 0.5, light).move(0.75, 2.45, 0.3));
    p.push(box(0.65, 1.2, 0.65, quartz).move(-1.2, 1.1, 0.6));
    p.push(box(0.6, 1.0, 0.6, dark).move(0.2, 1.05, -0.9));
    p.push(box(0.5, 0.5, 0.5, glow).move(-0.5, 2.0, 0.55).glowing());
    p.push(box(0.35, 0.35, 0.35, glow).move(0.75, 1.8, 0.75).glowing());
    p.push(box(0.45, 0.65, 0.45, light).move(1.4, 0.95, -0.6));
    join(p).named("node_eclat_de_quartz")
}
