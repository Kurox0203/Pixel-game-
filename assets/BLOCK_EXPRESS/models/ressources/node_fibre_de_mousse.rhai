// BLOCK EXPRESS — Nœud Fibre de Mousse (voxel, GeoMeshy).
// 10 boxes = 120 triangles (resource_node target 60, max 150). Touffes de mousse et bulbes lumineux.
const TITLE = "BLOCK EXPRESS — Nœud Fibre de Mousse (voxel)";
const STYLE = "studio";
fn build() {
    let soil = hx(0x5E4532); let mossDark = hx(0x3E6E4A); let moss = hx(0x68A060);
    let mossLight = hx(0x92C880); let glow = hx(0x96F5E1);
    let p = [];
    p.push(box(3.8, 0.45, 3.6, soil).move(0, 0.225, 0));
    p.push(box(3.0, 1.0, 2.8, mossDark).move(0, 0.9, 0));
    p.push(box(2.2, 0.8, 2.0, moss).move(-0.5, 1.65, -0.2));
    p.push(box(1.6, 0.6, 1.5, mossLight).move(0.7, 1.55, 0.45));
    p.push(box(1.2, 0.5, 1.2, moss).move(0.25, 2.1, -0.5));
    p.push(box(0.35, 1.0, 0.35, mossLight).move(-1.35, 1.55, 0.9));
    p.push(box(0.35, 0.8, 0.35, mossLight).move(1.4, 1.45, -0.8));
    p.push(box(0.55, 0.45, 0.55, glow).move(0.9, 2.25, 0.2).glowing());
    p.push(box(0.45, 0.35, 0.45, glow).move(-0.9, 2.2, 0.5).glowing());
    p.push(box(0.5, 0.3, 0.5, soil).move(1.5, 0.55, 1.2));
    join(p).named("node_fibre_de_mousse")
}
