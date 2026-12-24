// BLOCK EXPRESS — Grande veine co-op Désert (voxel, GeoMeshy).
// 32 boxes = 384 triangles (coop_vein target 300, max 500). Géode solaire géante de Cœur de Soleil.
const TITLE = "BLOCK EXPRESS — Veine co-op Désert (voxel)";
const STYLE = "studio";
fn build() {
    let dark = hx(0x8A6640); let rock = hx(0xA47C4C); let sand = hx(0xD8B478);
    let gold = hx(0xFFC648); let amber = hx(0xE89A44); let light = hx(0xFFE89A);
    let white = hx(0xFFF8D8); let stone = hx(0x6E5A42);
    let p = [];
    p.push(box(6.4, 0.7, 6.0, stone).move(0, 0.35, 0));
    p.push(box(5.4, 0.6, 5.0, dark).move(0, 1.0, 0));
    p.push(box(4.2, 0.5, 4.0, sand).move(0, 1.55, 0));
    p.push(box(1.3, 1.2, 1.3, rock).move(2.5, 1.55, 1.8));
    p.push(box(1.2, 1.0, 1.2, rock).move(-2.5, 1.45, -1.7));
    p.push(box(1.2, 1.0, 1.2, dark).move(-2.2, 1.45, 2.0));
    p.push(box(1.1, 0.9, 1.1, stone).move(2.2, 1.4, -2.1));
    p.push(box(2.2, 3.4, 2.2, gold).move(0, 3.5, 0));
    p.push(box(1.5, 1.5, 1.5, light).move(0, 5.85, 0));
    p.push(box(0.85, 0.9, 0.85, white).move(0, 7.0, 0).glowing());
    p.push(box(1.5, 2.7, 1.5, amber).move(-2.05, 3.0, 0.5));
    p.push(box(0.9, 0.9, 0.9, light).move(-2.05, 4.75, 0.5));
    p.push(box(1.4, 2.5, 1.4, gold).move(2.05, 2.9, -0.4));
    p.push(box(0.85, 0.85, 0.85, light).move(2.05, 4.5, -0.4));
    p.push(box(1.2, 2.1, 1.2, gold).move(0.35, 2.8, 2.05));
    p.push(box(0.75, 0.75, 0.75, white).move(0.35, 4.15, 2.05));
    p.push(box(1.2, 1.9, 1.2, amber).move(-0.3, 2.7, -2.05));
    p.push(box(0.75, 0.65, 0.75, light).move(-0.3, 3.9, -2.05));
    p.push(box(1.6, 0.6, 0.6, light).move(2.85, 3.2, 0.2));
    p.push(box(1.6, 0.6, 0.6, gold).move(-2.85, 3.1, 0.2));
    p.push(box(0.6, 0.6, 1.6, light).move(0.2, 3.2, 2.85));
    p.push(box(0.6, 0.6, 1.6, gold).move(0.2, 3.1, -2.85));
    p.push(box(0.7, 1.4, 0.7, light).move(1.75, 2.1, 1.7));
    p.push(box(0.65, 1.3, 0.65, amber).move(-1.65, 2.05, 1.75));
    p.push(box(0.7, 1.2, 0.7, gold).move(1.55, 2.0, -1.75));
    p.push(box(0.6, 1.1, 0.6, light).move(-1.75, 1.95, -1.35));
    p.push(box(0.45, 0.45, 0.45, white).move(1.0, 4.9, 1.0).glowing());
    p.push(box(0.4, 0.4, 0.4, white).move(-1.9, 4.2, 1.2).glowing());
    p.push(box(0.4, 0.4, 0.4, white).move(1.9, 3.7, -1.0).glowing());
    p.push(box(0.35, 0.35, 0.35, white).move(-0.8, 2.7, -2.5).glowing());
    p.push(box(0.6, 0.45, 0.6, gold).move(2.7, 1.05, -0.9));
    p.push(box(0.55, 0.4, 0.55, light).move(-1.0, 1.0, 2.6));
    join(p).named("veine_desert")
}
