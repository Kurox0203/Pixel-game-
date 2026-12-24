// BLOCK EXPRESS — Girouette de vent (voxel Îles célestes, GeoMeshy).
// 23 boxes = 276 triangles (target 100, max 300), scaled 0.75. Cloud marble totem with a golden wind star.

const TITLE = "BLOCK EXPRESS — Girouette de vent (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let cloud = hx(0xF6F2FC);
    let cloudShade = hx(0xD2DCF4);
    let cloudPink = hx(0xF8E0EC);
    let marble = hx(0xE6E2F0);
    let marbleDark = hx(0x9098C8);
    let sky = hx(0x9ED4FA);
    let skyDark = hx(0x6AA6E4);
    let gold = hx(0xFAD878);
    let goldLight = hx(0xFFEEA0);
    let glow = hx(0xFFF0A8);
    let ether = hx(0xB2A4F8);
    let dark = hx(0x5C6494);

    let a = [];
    // Cloud base.
    a.push(p(2.4, 0.45, 2.4, cloud, 0, 0.225, 0));
    a.push(p(2.7, 0.32, 1.5, cloudPink, 0, 0.3, 0));
    a.push(p(1.5, 0.32, 2.7, cloudShade, 0, 0.28, 0));
    a.push(p(1.8, 0.35, 1.8, cloudShade, 0, 0.65, 0));
    a.push(p(1.05, 1.85, 1.05, marble, 0, 1.75, 0));
    // Body and head.
    a.push(p(1.48, 1.5, 1.38, sky, 0, 3.42, 0));
    a.push(p(1.66, 0.28, 1.56, gold, 0, 4.25, 0));
    a.push(p(1.9, 1.45, 1.78, marble, 0, 5.05, 0));
    // Cloud wings on the sides.
    a.push(p(0.48, 1.3, 0.85, cloud, -1.18, 5.18, 0));
    a.push(p(0.48, 1.3, 0.85, cloud, 1.18, 5.18, 0));
    a.push(p(0.3, 0.55, 0.55, cloudPink, -1.42, 5.62, -0.1));
    a.push(p(0.3, 0.55, 0.55, cloudPink, 1.42, 5.62, -0.1));
    // Golden wind star crest.
    a.push(p(0.55, 1.25, 0.4, gold, 0, 6.35, 0));
    a.push(p(1.25, 0.42, 0.4, goldLight, 0, 6.45, 0));
    a.push(p(0.7, 0.7, 0.45, gold, 0, 6.42, 0));
    a.push(p(0.32, 0.32, 0.5, glow, 0, 6.42, 0.05));
    // Face.
    a.push(p(0.36, 0.3, 0.18, glow, -0.45, 5.2, 0.92));
    a.push(p(0.36, 0.3, 0.18, glow, 0.45, 5.2, 0.92));
    a.push(p(1.15, 0.26, 0.2, marbleDark, 0, 5.6, 0.9));
    a.push(p(0.55, 0.26, 0.2, gold, 0, 4.76, 0.91));
    // Ether emblem and swirl.
    a.push(p(0.75, 0.75, 0.18, ether, 0, 3.45, 0.78));
    a.push(p(0.34, 0.34, 0.22, glow, 0, 3.45, 0.9));
    a.push(p(1.0, 0.35, 0.5, skyDark, 0.75, 1.0, 0.62));

    join(a).scale(0.75, 0.75, 0.75).named("totem_iles_celestes")
}
