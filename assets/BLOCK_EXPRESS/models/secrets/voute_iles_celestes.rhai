// BLOCK EXPRESS — Nid de l'Éthérion (voxel Îles célestes, GeoMeshy).
// 23 boxes = 276 triangles (target 100, max 300), scaled 0.8. Cloud-marble vault with gold star seal.

const TITLE = "BLOCK EXPRESS — Nid de l'Éthérion (voxel)";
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
    let skyDeep = hx(0x4678B8);
    let gold = hx(0xFAD878);
    let goldLight = hx(0xFFEEA0);
    let goldDark = hx(0xBC9040);
    let glow = hx(0xFFF0A8);
    let ether = hx(0xB2A4F8);
    let door = hx(0x54609A);
    let doorLight = hx(0x7684C0);

    let a = [];
    // Cloud steps.
    a.push(p(5.4, 0.35, 2.2, marbleDark, 0, 0.175, 0.3));
    a.push(p(4.6, 0.35, 1.8, cloudShade, 0, 0.525, 0.2));
    // Cloud-marble pillars.
    a.push(p(0.95, 1.1, 1.0, marble, -2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, sky, -2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, marbleDark, -2.2, 3.65, 0));
    a.push(p(0.95, 1.1, 1.0, marble, 2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, sky, 2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, marbleDark, 2.2, 3.65, 0));
    // Lintel, gold band and cloud crest.
    a.push(p(5.7, 0.85, 1.05, marble, 0, 4.25, 0));
    a.push(p(5.0, 0.22, 1.08, gold, 0, 4.25, 0));
    a.push(p(2.9, 0.55, 0.95, cloud, 0, 4.95, 0));
    a.push(p(1.7, 0.4, 0.85, cloudPink, -0.85, 5.42, 0));
    a.push(p(1.7, 0.4, 0.85, cloudPink, 0.85, 5.42, 0));
    // Gold star crest.
    a.push(p(0.6, 1.3, 0.45, gold, 0, 5.65, 0.3));
    a.push(p(1.35, 0.42, 0.45, goldLight, 0, 5.78, 0.3));
    // Twin doors.
    a.push(p(1.35, 2.65, 0.35, door, -0.72, 2.05, 0.02));
    a.push(p(1.35, 2.65, 0.35, door, 0.72, 2.05, 0.02));
    a.push(p(1.05, 0.25, 0.16, doorLight, -0.72, 2.95, 0.24));
    a.push(p(1.05, 0.25, 0.16, doorLight, 0.72, 2.95, 0.24));
    a.push(p(0.22, 2.4, 0.18, skyDeep, 0, 2.05, 0.25));
    // Star seal and ether gem.
    a.push(p(1.2, 1.2, 0.22, gold, 0, 2.25, 0.28));
    a.push(p(0.8, 0.8, 0.25, goldLight, 0, 2.25, 0.42));
    a.push(p(0.34, 0.34, 0.3, ether, 0, 2.25, 0.47));
    a.push(p(2.3, 0.24, 0.22, goldLight, 0, 3.12, 0.36));

    join(a).scale(0.8, 0.8, 0.8).named("voute_iles_celestes")
}
