// BLOCK EXPRESS — Grande veine co-op Forêt (voxel, GeoMeshy).
// 34 boxes = 408 triangles (coop_vein target 300, max 500). Grand gisement de Sève Cristalline.
const TITLE = "BLOCK EXPRESS — Veine co-op Forêt (voxel)";
const STYLE = "studio";
fn build() {
    let soil = hx(0x4E3828); let moss = hx(0x3E6E4A); let mossLight = hx(0x92C880);
    let stone = hx(0x48584E); let bark = hx(0x7A5A3A); let barkDark = hx(0x5A3E26);
    let quartz = hx(0x6EDCD2); let light = hx(0xB8F4EA); let dark = hx(0x3EAAA4);
    let glow = hx(0xE0FFF8); let leaf = hx(0x68A060);
    let p = [];
    p.push(box(6.2, 0.7, 6.0, soil).move(0, 0.35, 0));
    p.push(box(5.2, 0.6, 5.0, moss).move(0, 1.0, 0));
    p.push(box(4.2, 0.5, 4.0, stone).move(0, 1.55, 0));
    p.push(box(2.4, 0.6, 1.2, bark).move(2.6, 0.7, 1.5));
    p.push(box(2.4, 0.6, 1.2, bark).move(-2.6, 0.7, -1.4));
    p.push(box(1.2, 0.6, 2.4, bark).move(-1.6, 0.7, 2.5));
    p.push(box(1.2, 0.6, 2.4, barkDark).move(1.7, 0.65, -2.4));
    p.push(box(1.0, 0.5, 1.0, bark).move(0, 1.7, 2.2));
    p.push(box(2.0, 3.6, 2.0, quartz).move(0, 3.7, 0));
    p.push(box(1.4, 1.4, 1.4, light).move(0, 6.2, 0));
    p.push(box(0.8, 0.8, 0.8, glow).move(0, 7.3, 0).glowing());
    p.push(box(1.4, 2.8, 1.4, dark).move(-2.0, 3.0, 0.5));
    p.push(box(0.9, 0.9, 0.9, light).move(-2.0, 4.85, 0.5));
    p.push(box(1.3, 2.5, 1.3, quartz).move(2.0, 2.85, -0.4));
    p.push(box(0.8, 0.8, 0.8, light).move(2.0, 4.5, -0.4));
    p.push(box(1.1, 2.0, 1.1, quartz).move(0.4, 2.8, 2.0));
    p.push(box(0.7, 0.7, 0.7, light).move(0.4, 4.15, 2.0));
    p.push(box(1.1, 1.9, 1.1, dark).move(-0.3, 2.75, -2.0));
    p.push(box(0.7, 0.6, 0.7, light).move(-0.3, 4.0, -2.0));
    p.push(box(0.7, 1.4, 0.7, light).move(1.8, 2.1, 1.6));
    p.push(box(0.6, 1.2, 0.6, quartz).move(-1.5, 2.0, 1.8));
    p.push(box(0.7, 1.3, 0.7, dark).move(1.4, 1.9, -1.8));
    p.push(box(0.6, 1.1, 0.6, quartz).move(-1.8, 1.8, -1.2));
    p.push(box(0.65, 1.2, 0.65, light).move(0.3, 2.0, 2.8));
    p.push(box(0.6, 1.1, 0.6, dark).move(2.8, 1.9, -1.6));
    p.push(box(0.45, 0.45, 0.45, glow).move(0.95, 4.2, 0.95).glowing());
    p.push(box(0.4, 0.4, 0.4, glow).move(-1.9, 3.8, 1.1).glowing());
    p.push(box(0.4, 0.4, 0.4, glow).move(1.9, 3.5, -0.8).glowing());
    p.push(box(0.35, 0.35, 0.35, glow).move(0.8, 2.6, 2.55).glowing());
    p.push(box(0.35, 0.35, 0.35, glow).move(-1.5, 2.4, -1.8).glowing());
    p.push(box(0.9, 0.5, 0.9, leaf).move(-2.5, 1.6, 1.9));
    p.push(box(0.9, 0.45, 0.9, mossLight).move(2.6, 1.55, 1.6));
    p.push(box(0.8, 0.4, 0.8, leaf).move(2.2, 1.5, -2.3));
    p.push(box(0.7, 0.35, 0.7, mossLight).move(-2.2, 1.45, -2.2));
    join(p).named("veine_foret")
}
