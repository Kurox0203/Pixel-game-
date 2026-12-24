// BLOCK EXPRESS — Nœud Glace Bleue (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Blocs de glace bleue sur neige.
const TITLE = "BLOCK EXPRESS — Nœud Glace Bleue (voxel)";
const STYLE = "studio";
fn build() {
    let snowShade = hx(0xD0E2F2); let snow = hx(0xF2F8FE); let ice = hx(0x84CEF4);
    let light = hx(0xCEEBFC); let dark = hx(0x5692CC); let glow = hx(0xF0FCFF);
    let p = [];
    p.push(box(4.0, 0.5, 3.8, snowShade).move(0, 0.25, 0));
    p.push(box(3.2, 0.45, 3.0, snow).move(0, 0.72, 0));
    p.push(box(1.6, 1.8, 1.5, ice).move(-0.6, 1.5, 0));
    p.push(box(1.0, 0.7, 1.0, light).move(-0.6, 2.75, 0));
    p.push(box(1.1, 1.3, 1.1, dark).move(0.9, 1.25, 0.45));
    p.push(box(0.7, 0.55, 0.7, light).move(0.9, 2.18, 0.45));
    p.push(box(0.8, 0.9, 0.8, ice).move(-1.3, 1.05, 0.8));
    p.push(box(0.7, 0.6, 0.7, light).move(0.6, 0.95, -0.9));
    p.push(box(0.4, 0.35, 0.4, light).move(-1.0, 2.1, 0.55));
    p.push(box(0.35, 0.35, 0.35, glow).move(0.9, 1.65, 1.02).glowing());
    p.push(box(0.3, 0.3, 0.3, dark).move(1.65, 0.85, -0.5));
    join(p).named("node_glace_bleue")
}
