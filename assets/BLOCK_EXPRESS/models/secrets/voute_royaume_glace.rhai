// BLOCK EXPRESS — Sommet des Cimes (voxel Royaume glacé, GeoMeshy).
// 25 boxes = 300 triangles (target 100, max 300), scaled 0.8. Ice vault with icicles, snow cap and aurora seal.

const TITLE = "BLOCK EXPRESS — Sommet des Cimes (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let iceDark = hx(0x3A5476);
    let ice = hx(0x6C9ED0);
    let iceMid = hx(0x86B6E2);
    let iceLight = hx(0xC6ECFC);
    let snow = hx(0xF2F8FE);
    let snowShade = hx(0xD2E4F4);
    let rock = hx(0x4E5C7A);
    let rockDark = hx(0x34425E);
    let door = hx(0x263C5A);
    let doorLight = hx(0x3E5A80);
    let aurora = hx(0xA0ECDC);
    let glow = hx(0xE8FCFF);
    let dark = hx(0x1E304C);

    let a = [];
    // Frozen steps.
    a.push(p(5.4, 0.35, 2.2, rockDark, 0, 0.175, 0.3));
    a.push(p(4.6, 0.35, 1.8, rock, 0, 0.525, 0.2));
    // Ice pillars.
    a.push(p(0.95, 1.1, 1.0, iceDark, -2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, ice, -2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, snowShade, -2.2, 3.65, 0));
    a.push(p(0.95, 1.1, 1.0, iceDark, 2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, ice, 2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, snowShade, 2.2, 3.65, 0));
    // Lintel and snow cap.
    a.push(p(5.7, 0.85, 1.05, iceLight, 0, 4.25, 0));
    a.push(p(2.9, 0.5, 1.15, snow, 0, 4.95, 0));
    a.push(p(1.8, 0.38, 0.95, snowShade, 0, 5.38, 0));
    // Hanging icicles.
    a.push(p(0.3, 1.15, 0.35, iceMid, -1.8, 4.05, 0.5));
    a.push(p(0.28, 0.9, 0.32, iceLight, 1.7, 4.15, 0.5));
    a.push(p(0.35, 1.4, 0.4, ice, -2.6, 4.9, 0));
    a.push(p(0.35, 1.4, 0.4, ice, 2.6, 4.9, 0));
    // Twin doors.
    a.push(p(1.35, 2.65, 0.35, door, -0.72, 2.05, 0.02));
    a.push(p(1.35, 2.65, 0.35, door, 0.72, 2.05, 0.02));
    a.push(p(1.05, 0.25, 0.16, doorLight, -0.72, 2.95, 0.24));
    a.push(p(1.05, 0.25, 0.16, doorLight, 0.72, 2.95, 0.24));
    a.push(p(0.22, 2.4, 0.18, iceDark, 0, 2.05, 0.25));
    // Aurora seal and snowflake.
    a.push(p(1.2, 1.2, 0.22, snowShade, 0, 2.25, 0.28));
    a.push(p(0.75, 0.75, 0.25, aurora, 0, 2.25, 0.42));
    a.push(p(0.3, 0.95, 0.28, glow, 0, 2.25, 0.45));
    a.push(p(0.95, 0.3, 0.28, glow, 0, 2.25, 0.45));
    a.push(p(2.3, 0.24, 0.22, iceLight, 0, 3.1, 0.36));

    join(a).scale(0.8, 0.8, 0.8).named("voute_royaume_glace")
}
