// BLOCK EXPRESS — Éthérion (voxel Îles célestes, GeoMeshy).
// 25 boxes = 300 triangles (target 100, max 300), scaled 0.95. Cloud seraph bird with golden crest and halo.

const TITLE = "BLOCK EXPRESS — Éthérion (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let cloud = hx(0xF6F2FC);
    let cloudShade = hx(0xD2DCF4);
    let cloudPink = hx(0xF8E0EC);
    let sky = hx(0x9ED4FA);
    let marble = hx(0xE6E2F0);
    let marbleDark = hx(0x9098C8);
    let gold = hx(0xFAD878);
    let goldLight = hx(0xFFEEA0);
    let amber = hx(0xD89C3C);
    let glow = hx(0xFFF0A8);
    let ether = hx(0xB2A4F8);
    let dark = hx(0x4A5280);

    let a = [];
    // Body, chest and star gem.
    a.push(p(2.1, 2.0, 2.8, marble, 0, 2.8, 0));
    a.push(p(1.5, 1.3, 0.3, cloud, 0, 3.0, 1.45));
    a.push(p(0.58, 0.58, 0.25, glow, 0, 3.0, 1.65));
    // Neck, head, beak and eyes.
    a.push(p(0.9, 0.9, 0.8, cloudShade, 0, 4.15, 0.75));
    a.push(p(1.55, 1.35, 1.55, cloud, 0, 4.95, 1.05));
    a.push(p(0.62, 0.42, 0.95, gold, 0, 4.8, 2.1));
    a.push(p(0.36, 0.3, 0.4, amber, 0, 4.72, 2.68));
    a.push(p(0.34, 0.3, 0.18, glow, -0.42, 5.12, 1.82));
    a.push(p(0.34, 0.3, 0.18, glow, 0.42, 5.12, 1.82));
    // Golden crest.
    a.push(p(0.35, 0.95, 0.45, gold, 0, 6.0, 1.15));
    a.push(p(0.3, 0.65, 0.35, goldLight, -0.38, 5.82, 1.1));
    a.push(p(0.3, 0.65, 0.35, goldLight, 0.38, 5.82, 1.1));
    // Layered wings.
    a.push(p(0.7, 2.2, 1.75, cloud, -1.4, 3.55, 0.1));
    a.push(p(0.7, 2.2, 1.75, cloud, 1.4, 3.55, 0.1));
    a.push(p(0.4, 1.5, 1.35, cloudPink, -1.95, 2.95, -0.25));
    a.push(p(0.4, 1.5, 1.35, cloudPink, 1.95, 2.95, -0.25));
    a.push(p(0.4, 0.75, 1.5, sky, -1.95, 2.2, -0.8));
    a.push(p(0.4, 0.75, 1.5, sky, 1.95, 2.2, -0.8));
    // Tail fan.
    a.push(p(0.5, 0.45, 1.6, cloud, 0, 2.9, -2.3));
    a.push(p(0.45, 0.4, 1.4, cloudPink, -0.55, 3.0, -2.05));
    a.push(p(0.45, 0.4, 1.4, sky, 0.55, 3.0, -2.05));
    // Legs to the ground.
    a.push(p(0.3, 1.8, 0.3, gold, -0.5, 0.9, 0.65));
    a.push(p(0.3, 1.8, 0.3, gold, 0.5, 0.9, 0.65));
    // Halo and star.
    a.push(p(1.9, 0.22, 0.4, goldLight, 0, 6.55, 1.05));
    a.push(p(0.42, 0.42, 0.42, ether, 0, 6.7, 1.05));

    join(a).scale(0.95, 0.95, 0.95).named("gardien_iles_celestes")
}
