// BLOCK EXPRESS — Nœud Bois de Sylve (voxel, GeoMeshy).
// 11 boxes = 132 triangles (resource_node target 60, max 150). Pile de bûches et jeune pousse.
const TITLE = "BLOCK EXPRESS — Nœud Bois de Sylve (voxel)";
const STYLE = "studio";
fn build() {
    let bark = hx(0x966C42); let dark = hx(0x6E4C2E); let light = hx(0xB88A5A);
    let cut = hx(0xE3C08E); let cutDark = hx(0xC9A06C); let leaf = hx(0x68A060); let leafLight = hx(0x9AD08A);
    let p = [];
    p.push(box(4.0, 0.9, 3.2, dark).move(0, 0.45, 0));
    p.push(box(3.4, 0.8, 1.1, bark).move(-0.1, 1.25, -0.75));
    p.push(box(2.8, 0.75, 1.0, light).move(0.35, 1.2, 0.65));
    p.push(box(2.0, 0.7, 0.9, bark).move(-0.4, 1.95, 0.05));
    p.push(box(0.14, 0.72, 0.95, cut).move(1.62, 1.25, -0.75));
    p.push(box(0.14, 0.72, 0.95, cut).move(-1.62, 1.25, -0.75));
    p.push(box(0.14, 0.68, 0.86, cutDark).move(1.76, 1.2, 0.65));
    p.push(box(1.6, 0.65, 0.85, cutDark).move(0.2, 2.55, -0.2));
    p.push(box(0.14, 0.58, 0.7, cut).move(1.0, 2.55, -0.2));
    p.push(box(0.35, 0.55, 0.35, leaf).move(-1.3, 1.95, 0.7));
    p.push(box(0.75, 0.35, 0.75, leafLight).move(-1.3, 2.4, 0.7));
    join(p).named("node_bois_de_sylve")
}
