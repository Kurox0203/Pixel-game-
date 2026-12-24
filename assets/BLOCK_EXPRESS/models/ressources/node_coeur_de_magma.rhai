// BLOCK EXPRESS — Nœud rare Cœur de Magma (voxel, GeoMeshy).
// 18 boxes = 216 triangles (rare_node target 150, max 300). Cœur de magma sur obsidienne et basalte.
const TITLE = "BLOCK EXPRESS — Nœud Cœur de Magma (voxel)";
const STYLE = "studio";
fn build() {
    let dark = hx(0x302C3A); let basalt = hx(0x4A4652); let obsidian = hx(0x2E2840);
    let ash = hx(0x6E5C68); let magma = hx(0xFF5C30); let lava = hx(0xFA7E30);
    let light = hx(0xFFBA48); let white = hx(0xFFE08A);
    let p = [];
    p.push(box(4.8, 0.6, 4.6, dark).move(0, 0.3, 0));
    p.push(box(4.0, 0.55, 3.8, basalt).move(0, 0.85, 0));
    p.push(box(3.0, 0.45, 2.8, obsidian).move(0, 1.35, 0));
    p.push(box(1.3, 0.5, 1.2, ash).move(1.6, 1.1, 1.3));
    p.push(box(1.8, 1.8, 1.8, magma).move(0, 2.65, 0).glowing());
    p.push(box(1.2, 1.2, 1.3, lava).move(0, 2.65, 0.38).glowing());
    p.push(box(0.6, 0.6, 0.55, white).move(0, 2.65, 0.72).glowing());
    p.push(box(0.65, 1.0, 0.65, lava).move(0, 4.0, 0));
    p.push(box(0.75, 0.7, 0.75, magma).move(0, 1.55, 0));
    p.push(box(1.1, 0.5, 0.6, light).move(-1.65, 2.65, 0).glowing());
    p.push(box(1.1, 0.5, 0.6, lava).move(1.65, 2.65, 0).glowing());
    p.push(box(0.6, 0.5, 1.1, light).move(0, 2.65, 1.65).glowing());
    p.push(box(0.6, 0.5, 1.1, lava).move(0, 2.65, -1.65).glowing());
    p.push(box(0.65, 0.55, 0.65, obsidian).move(-1.4, 1.85, 1.0));
    p.push(box(0.6, 0.5, 0.6, obsidian).move(1.45, 1.8, -0.9));
    p.push(box(0.4, 0.4, 0.4, white).move(-1.35, 3.25, 0.55).glowing());
    p.push(box(0.35, 0.35, 0.35, white).move(1.3, 2.05, 1.0).glowing());
    p.push(box(0.45, 0.45, 0.45, white).move(0, 4.75, 0).glowing());
    join(p).named("node_coeur_de_magma")
}
