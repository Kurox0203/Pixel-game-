// BLOCK EXPRESS — Grande veine co-op Monde volcanique (voxel, GeoMeshy).
// 32 boxes = 384 triangles (coop_vein target 300, max 500). Caldeira d'obsidienne et cœur de magma géant.
const TITLE = "BLOCK EXPRESS — Veine co-op Monde volcanique (voxel)";
const STYLE = "studio";
fn build() {
    let dark = hx(0x282430); let basalt = hx(0x4A4652); let obsidian = hx(0x2E2840);
    let ash = hx(0x6E5C68); let lava = hx(0xFA7E30); let magma = hx(0xFF5C30);
    let light = hx(0xFFBA48); let white = hx(0xFFE08A); let metal = hx(0x5C5258);
    let p = [];
    p.push(box(6.4, 0.7, 6.2, dark).move(0, 0.35, 0));
    p.push(box(5.6, 0.6, 5.4, basalt).move(0, 1.0, 0));
    p.push(box(4.6, 0.5, 4.4, obsidian).move(0, 1.55, 0));
    p.push(box(3.4, 0.4, 3.2, ash).move(0, 1.95, 0));
    p.push(box(1.4, 2.8, 1.4, obsidian).move(-2.45, 2.8, 0.5));
    p.push(box(1.0, 0.8, 1.0, basalt).move(-2.45, 4.55, 0.5));
    p.push(box(1.3, 2.5, 1.3, basalt).move(2.45, 2.65, -0.4));
    p.push(box(0.9, 0.7, 0.9, obsidian).move(2.45, 4.2, -0.4));
    p.push(box(1.2, 2.0, 1.2, obsidian).move(0.3, 2.5, 2.45));
    p.push(box(1.2, 1.9, 1.2, basalt).move(-0.5, 2.45, -2.45));
    p.push(box(2.1, 3.6, 2.1, magma).move(0, 3.6, 0).glowing());
    p.push(box(1.4, 1.4, 1.4, lava).move(0, 6.1, 0).glowing());
    p.push(box(0.8, 0.8, 0.8, white).move(0, 7.15, 0).glowing());
    p.push(box(1.5, 2.7, 1.5, lava).move(-2.05, 3.0, 0.5).glowing());
    p.push(box(0.9, 0.9, 0.9, light).move(-2.05, 4.75, 0.5).glowing());
    p.push(box(1.4, 2.5, 1.4, magma).move(2.05, 2.9, -0.4).glowing());
    p.push(box(0.85, 0.85, 0.85, light).move(2.05, 4.5, -0.4).glowing());
    p.push(box(1.2, 2.1, 1.2, magma).move(0.35, 2.8, 2.05).glowing());
    p.push(box(0.75, 0.75, 0.75, white).move(0.35, 4.15, 2.05).glowing());
    p.push(box(1.2, 1.9, 1.2, lava).move(-0.3, 2.7, -2.05).glowing());
    p.push(box(0.75, 0.65, 0.75, light).move(-0.3, 3.9, -2.05).glowing());
    p.push(box(0.4, 0.45, 2.6, light).move(0, 2.1, 0).glowing());
    p.push(box(2.6, 0.45, 0.4, lava).move(0, 2.1, 0).glowing());
    p.push(box(0.7, 1.4, 0.7, obsidian).move(1.75, 2.1, 1.7));
    p.push(box(0.65, 1.3, 0.65, basalt).move(-1.65, 2.05, 1.75));
    p.push(box(0.7, 1.2, 0.7, obsidian).move(1.55, 2.0, -1.75));
    p.push(box(0.6, 1.1, 0.6, ash).move(-1.75, 1.95, -1.35));
    p.push(box(0.45, 0.45, 0.45, white).move(1.0, 4.9, 1.0).glowing());
    p.push(box(0.4, 0.4, 0.4, white).move(-1.9, 4.2, 1.2).glowing());
    p.push(box(0.4, 0.4, 0.4, white).move(1.9, 3.7, -1.0).glowing());
    p.push(box(0.55, 0.4, 0.55, metal).move(2.75, 1.35, 1.0));
    p.push(box(0.55, 0.35, 0.55, ash).move(-1.0, 1.25, 2.8));
    join(p).named("veine_monde_volcanique")
}
