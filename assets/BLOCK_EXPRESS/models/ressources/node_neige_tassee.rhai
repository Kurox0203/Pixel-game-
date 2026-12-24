// BLOCK EXPRESS — Nœud Neige Tassée (voxel, GeoMeshy).
// 10 boxes = 120 triangles (resource_node target 60, max 150). Tas de neige compacte et cristaux de givre.
const TITLE = "BLOCK EXPRESS — Nœud Neige Tassée (voxel)";
const STYLE = "studio";
fn build() {
    let shade = hx(0xD0E2F2); let snow = hx(0xF2F8FE); let bright = hx(0xFFFFFF);
    let ice = hx(0xCEEBFC); let blue = hx(0x84CEF4); let rock = hx(0x9AAECE);
    let p = [];
    p.push(box(4.0, 0.5, 3.8, shade).move(0, 0.25, 0));
    p.push(box(3.3, 0.7, 3.1, snow).move(0, 0.85, 0));
    p.push(box(2.4, 0.7, 2.2, snow).move(-0.25, 1.55, -0.15));
    p.push(box(1.5, 0.55, 1.4, bright).move(-0.55, 2.18, -0.25));
    p.push(box(1.0, 0.8, 1.0, ice).move(1.2, 1.15, 0.7));
    p.push(box(0.7, 0.6, 0.7, blue).move(1.2, 1.85, 0.7));
    p.push(box(0.8, 0.6, 0.8, bright).move(-1.35, 1.15, 0.9));
    p.push(box(0.45, 0.45, 0.45, ice).move(0.35, 0.95, -1.25));
    p.push(box(0.35, 0.35, 0.35, blue).move(1.65, 0.95, -0.6));
    p.push(box(0.55, 0.3, 0.5, rock).move(-1.55, 0.75, -1.1));
    join(p).named("node_neige_tassee")
}
