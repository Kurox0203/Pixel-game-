// BLOCK EXPRESS — Nœud Soufre (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Cristaux de soufre jaune sur roche sombre.
const TITLE = "BLOCK EXPRESS — Nœud Soufre (voxel)";
const STYLE = "studio";
fn build() {
    let dark = hx(0x3A3430); let rock = hx(0x5E544C); let sulfur = hx(0xECDC5C);
    let light = hx(0xFFF29A); let deep = hx(0xC8B63E); let glow = hx(0xFFF8C8);
    let p = [];
    p.push(box(3.9, 0.5, 3.6, dark).move(0, 0.25, 0));
    p.push(box(3.0, 0.45, 2.7, rock).move(0, 0.72, 0));
    p.push(box(1.1, 1.8, 1.1, sulfur).move(-0.4, 1.55, 0));
    p.push(box(0.65, 0.65, 0.65, light).move(-0.4, 2.72, 0));
    p.push(box(0.8, 1.3, 0.8, deep).move(0.7, 1.3, 0.3));
    p.push(box(0.5, 0.45, 0.5, sulfur).move(0.7, 2.15, 0.3));
    p.push(box(0.65, 0.95, 0.65, sulfur).move(-1.2, 1.2, 0.7));
    p.push(box(0.55, 0.8, 0.55, light).move(0.4, 1.1, -0.85));
    p.push(box(0.4, 0.35, 0.4, glow).move(-0.4, 1.65, 0.58).glowing());
    p.push(box(0.3, 0.3, 0.3, glow).move(0.7, 1.4, 0.72).glowing());
    p.push(box(0.45, 0.3, 0.45, rock).move(1.45, 0.85, -0.8));
    join(p).named("node_soufre")
}
