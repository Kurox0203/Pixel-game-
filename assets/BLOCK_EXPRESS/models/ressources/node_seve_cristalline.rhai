// BLOCK EXPRESS — Nœud rare Sève Cristalline (voxel, GeoMeshy).
// 18 boxes = 216 triangles (rare_node target 150, max 300). Grappe de cristaux turquoise sur souche moussue.
const TITLE = "BLOCK EXPRESS — Nœud Sève Cristalline (voxel)";
const STYLE = "studio";
fn build() {
    let soil = hx(0x5E4532); let moss = hx(0x3E6E4A); let mossLight = hx(0x92C880);
    let bark = hx(0x7A5A3A); let quartz = hx(0x6EDCD2); let light = hx(0xB8F4EA);
    let dark = hx(0x3EAAA4); let glow = hx(0xD8FFF8);
    let p = [];
    p.push(box(4.4, 0.6, 4.0, soil).move(0, 0.3, 0));
    p.push(box(3.4, 0.5, 3.0, moss).move(0, 0.85, 0));
    p.push(box(1.2, 0.4, 0.8, bark).move(1.9, 0.55, 0.6));
    p.push(box(1.2, 0.4, 0.8, bark).move(-1.9, 0.55, -0.5));
    p.push(box(0.8, 0.35, 1.3, bark).move(0.5, 0.5, 1.8));
    p.push(box(1.4, 2.4, 1.4, quartz).move(0, 2.7, 0));
    p.push(box(0.9, 0.9, 0.9, light).move(0, 4.35, 0));
    p.push(box(1.0, 1.7, 1.0, quartz).move(-1.25, 2.1, 0.35));
    p.push(box(0.6, 0.6, 0.6, light).move(-1.25, 3.25, 0.35));
    p.push(box(0.95, 1.5, 0.95, dark).move(1.15, 2.0, -0.35));
    p.push(box(0.55, 0.55, 0.55, light).move(1.15, 3.0, -0.35));
    p.push(box(0.7, 1.1, 0.7, light).move(0.35, 1.9, 1.4));
    p.push(box(0.65, 1.0, 0.65, dark).move(-0.5, 1.85, -1.35));
    p.push(box(0.5, 0.5, 0.5, glow).move(0, 2.9, 0.78).glowing());
    p.push(box(0.35, 0.35, 0.35, glow).move(-1.25, 2.4, 0.92).glowing());
    p.push(box(0.3, 0.3, 0.3, glow).move(1.15, 2.1, 0.32).glowing());
    p.push(box(0.5, 0.35, 0.5, quartz).move(1.75, 1.1, 1.0));
    p.push(box(0.7, 0.3, 0.6, mossLight).move(-0.4, 0.7, 1.6));
    join(p).named("node_seve_cristalline")
}
