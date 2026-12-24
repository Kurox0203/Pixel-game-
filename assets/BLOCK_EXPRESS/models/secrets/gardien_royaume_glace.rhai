// BLOCK EXPRESS — Stellacorne (voxel Royaume glacé, GeoMeshy).
// 25 boxes = 300 triangles (target 100, max 300), scaled 0.78. Aurora ice stag with a star-tipped horn.

const TITLE = "BLOCK EXPRESS — Stellacorne (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let iceDark = hx(0x3A5476);
    let ice = hx(0x6C9ED0);
    let iceMid = hx(0x86B6E2);
    let iceLight = hx(0xC6ECFC);
    let snow = hx(0xF2F8FE);
    let snowShade = hx(0xD2E4F4);
    let aurora = hx(0xA0ECDC);
    let auroraViolet = hx(0xB89AF0);
    let gold = hx(0xF0D684);
    let glow = hx(0xE8FCFF);
    let dark = hx(0x223650);

    let a = [];
    // Four legs to the ground.
    a.push(p(0.52, 1.9, 0.52, iceDark, -0.9, 0.95, 1.25));
    a.push(p(0.52, 1.9, 0.52, iceDark, 0.9, 0.95, 1.25));
    a.push(p(0.52, 1.9, 0.52, ice, -0.9, 0.95, -1.25));
    a.push(p(0.52, 1.9, 0.52, ice, 0.9, 0.95, -1.25));
    // Body and chest.
    a.push(p(2.2, 1.6, 3.6, iceMid, 0, 2.5, 0));
    a.push(p(1.7, 1.2, 0.3, iceLight, 0, 2.65, 1.78));
    // Neck, head and snout.
    a.push(p(1.1, 1.9, 1.1, ice, 0, 3.75, 1.35));
    a.push(p(1.4, 1.25, 1.9, snow, 0, 4.9, 2.05));
    a.push(p(0.9, 0.7, 0.9, snowShade, 0, 4.65, 3.2));
    a.push(p(0.4, 0.3, 0.25, dark, 0, 4.8, 3.68));
    // Eyes.
    a.push(p(0.34, 0.3, 0.18, glow, -0.46, 5.08, 2.58));
    a.push(p(0.34, 0.3, 0.18, glow, 0.46, 5.08, 2.58));
    // Ears and star horn.
    a.push(p(0.36, 0.8, 0.36, iceMid, -0.52, 5.75, 1.72));
    a.push(p(0.36, 0.8, 0.36, iceMid, 0.52, 5.75, 1.72));
    a.push(p(0.42, 1.15, 0.42, gold, 0, 6.05, 2.25));
    a.push(p(0.32, 0.95, 0.32, iceLight, 0, 6.95, 2.25));
    a.push(p(0.22, 0.8, 0.22, gold, 0, 7.72, 2.25));
    a.push(p(0.52, 0.5, 0.5, glow, 0, 8.32, 2.25));
    // Aurora mane.
    a.push(p(0.35, 0.7, 1.3, aurora, 0, 4.6, 1.0));
    a.push(p(0.35, 0.65, 1.2, auroraViolet, 0, 3.9, 0.45));
    a.push(p(0.35, 0.6, 1.1, aurora, 0, 3.3, -0.2));
    // Tail, flank plates and snow drift.
    a.push(p(0.55, 1.0, 0.55, aurora, 0, 2.9, -2.0));
    a.push(p(0.22, 0.8, 1.6, iceLight, -1.18, 2.95, 0));
    a.push(p(0.22, 0.8, 1.6, iceLight, 1.18, 2.95, 0));
    a.push(p(1.6, 0.25, 0.8, snow, 0, 0.125, 0.8));

    join(a).scale(0.78, 0.78, 0.78).named("gardien_royaume_glace")
}
