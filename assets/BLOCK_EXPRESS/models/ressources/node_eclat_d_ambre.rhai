// BLOCK EXPRESS — Nœud Éclat d'Ambre (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Bloc de roche et pointes d'ambre.
const TITLE = "BLOCK EXPRESS — Nœud Éclat d'Ambre (voxel)";
const STYLE = "studio";
fn build() {
    let rock = hx(0x6A5038); let stone = hx(0x9A7A52); let amber = hx(0xE89A44);
    let light = hx(0xFFC47A); let dark = hx(0xB86E2C); let glow = hx(0xFFE0A0);
    let p = [];
    p.push(box(3.8, 0.5, 3.4, rock).move(0, 0.25, 0));
    p.push(box(3.0, 0.45, 2.6, stone).move(0, 0.7, 0));
    p.push(box(1.2, 1.5, 1.1, amber).move(-0.7, 1.55, 0.2));
    p.push(box(0.8, 2.0, 0.8, dark).move(0.55, 1.7, -0.35));
    p.push(box(0.7, 0.9, 0.7, light).move(1.15, 1.15, 0.5));
    p.push(box(0.55, 0.7, 0.55, amber).move(-1.25, 1.0, 0.9));
    p.push(box(1.1, 0.35, 1.0, glow).move(-0.7, 2.38, 0.2).glowing());
    p.push(box(0.8, 0.3, 0.8, glow).move(0.55, 2.8, -0.35).glowing());
    p.push(box(0.3, 0.3, 0.3, light).move(1.15, 1.65, 0.5));
    p.push(box(0.35, 0.3, 0.35, glow).move(0, 1.3, 1.35));
    p.push(box(0.4, 0.25, 0.4, stone).move(1.5, 0.85, -1.1));
    join(p).named("node_eclat_d_ambre")
}
