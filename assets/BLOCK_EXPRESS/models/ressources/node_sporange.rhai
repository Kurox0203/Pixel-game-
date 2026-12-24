// BLOCK EXPRESS — Nœud Sporange (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Petit bouquet de champignons.
const TITLE = "BLOCK EXPRESS — Nœud Sporange (voxel)";
const STYLE = "studio";
fn build() {
    let soil = hx(0x5E4532); let stem = hx(0xF0DEC0); let stemShade = hx(0xCFB896);
    let orange = hx(0xEB8C48); let light = hx(0xFCC47A); let cream = hx(0xFFF2D8); let glow = hx(0x96F5E1);
    let p = [];
    p.push(box(3.6, 0.5, 3.4, soil).move(0, 0.25, 0));
    p.push(box(1.4, 1.2, 1.4, stem).move(-0.9, 1.0, -0.3));
    p.push(box(1.0, 0.9, 1.0, stemShade).move(1.0, 0.85, 0.5));
    p.push(box(0.9, 1.0, 0.9, stem).move(0.4, 0.95, -1.0));
    p.push(box(2.6, 0.7, 2.6, orange).move(-0.9, 2.0, -0.3));
    p.push(box(1.7, 0.5, 1.7, light).move(-0.9, 2.55, -0.3));
    p.push(box(2.0, 0.6, 2.0, orange).move(1.0, 1.65, 0.5));
    p.push(box(1.3, 0.45, 1.3, light).move(0.4, 1.85, -1.0));
    p.push(box(0.45, 0.25, 0.35, cream).move(-1.4, 2.35, 0.72));
    p.push(box(0.4, 0.22, 0.3, cream).move(-0.3, 2.35, 0.72));
    p.push(box(0.4, 0.4, 0.4, glow).move(1.7, 0.75, 0.5).glowing());
    join(p).named("node_sporange")
}
