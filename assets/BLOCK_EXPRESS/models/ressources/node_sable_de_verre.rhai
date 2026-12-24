// BLOCK EXPRESS — Nœud Sable de Verre (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Dune de sable et éclats de verre.
const TITLE = "BLOCK EXPRESS — Nœud Sable de Verre (voxel)";
const STYLE = "studio";
fn build() {
    let sandDark = hx(0xC49A5C); let sand = hx(0xECCE8C); let sandLight = hx(0xFAE4AE);
    let glass = hx(0xA0E2E8); let light = hx(0xD4F4F6); let dark = hx(0x4AB0B2); let gold = hx(0xFFC648);
    let p = [];
    p.push(box(4.0, 0.55, 3.8, sandDark).move(0, 0.275, 0));
    p.push(box(3.2, 0.55, 2.9, sand).move(0, 0.85, 0));
    p.push(box(2.3, 0.5, 2.0, sandLight).move(-0.35, 1.3, -0.25));
    p.push(box(0.8, 1.6, 0.8, glass).move(0.9, 1.75, 0.5));
    p.push(box(0.5, 0.5, 0.5, light).move(0.9, 2.8, 0.5).glowing());
    p.push(box(0.6, 1.1, 0.6, dark).move(-0.9, 1.55, 0.6));
    p.push(box(0.45, 0.45, 0.45, light).move(-0.9, 2.3, 0.6));
    p.push(box(0.5, 0.8, 0.5, glass).move(0.2, 1.6, -0.9));
    p.push(box(0.3, 0.3, 0.3, light).move(1.65, 1.35, -0.5).glowing());
    p.push(box(0.45, 0.3, 0.45, gold).move(-1.5, 0.85, 1.1));
    p.push(box(0.35, 0.25, 0.35, glass).move(1.4, 0.85, 1.2));
    join(p).named("node_sable_de_verre")
}
