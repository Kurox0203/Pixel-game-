// BLOCK EXPRESS — Nœud Minerai de Givre (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Roche sombre veinée de cristaux de givre.
const TITLE = "BLOCK EXPRESS — Nœud Minerai de Givre (voxel)";
const STYLE = "studio";
fn build() {
    let rockDark = hx(0x4E608C); let rock = hx(0x768CB8); let pale = hx(0x9EB4D4);
    let frost = hx(0xA6D4F2); let light = hx(0xD8F0FF); let glow = hx(0xF0FAFF);
    let p = [];
    p.push(box(3.9, 0.55, 3.6, rockDark).move(0, 0.275, 0));
    p.push(box(3.0, 0.7, 2.8, rock).move(-0.2, 0.9, 0));
    p.push(box(1.6, 0.8, 1.4, pale).move(0.75, 1.15, 0.45));
    p.push(box(0.9, 1.5, 0.9, frost).move(-0.85, 1.95, 0.15));
    p.push(box(0.55, 0.55, 0.55, light).move(-0.85, 2.95, 0.15));
    p.push(box(0.7, 1.1, 0.7, frost).move(0.65, 2.0, -0.55));
    p.push(box(0.45, 0.45, 0.45, light).move(0.65, 2.75, -0.55));
    p.push(box(0.55, 0.8, 0.55, light).move(0.05, 1.65, 1.05));
    p.push(box(0.35, 0.35, 0.35, glow).move(-0.85, 2.15, 0.65).glowing());
    p.push(box(0.3, 0.3, 0.3, glow).move(0.65, 1.95, -0.15).glowing());
    p.push(box(0.5, 0.35, 0.5, pale).move(1.5, 0.9, -0.9));
    join(p).named("node_minerai_de_givre")
}
