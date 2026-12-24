// BLOCK EXPRESS — Cratère de la Fournaise (voxel Monde volcanique, GeoMeshy).
// 25 boxes = 300 triangles (target 100, max 300), scaled 0.8. Obsidian vault with lava seams and magma seal.

const TITLE = "BLOCK EXPRESS — Cratère de la Fournaise (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let basalt = hx(0x4A4452);
    let basaltDark = hx(0x2E2A3A);
    let basaltLight = hx(0x6C626C);
    let obsidian = hx(0x241E2E);
    let obsidianLight = hx(0x3A3248);
    let lava = hx(0xFA7E30);
    let lavaLight = hx(0xFFBA48);
    let magma = hx(0xE84A2C);
    let glow = hx(0xFFE0A0);
    let stone = hx(0x5A505C);
    let door = hx(0x1E1A26);
    let doorLight = hx(0x342C42);
    let dark = hx(0x120E18);

    let a = [];
    // Basalt steps with lava seam.
    a.push(p(5.4, 0.35, 2.2, obsidian, 0, 0.175, 0.3));
    a.push(p(4.6, 0.35, 1.8, basaltDark, 0, 0.525, 0.2));
    a.push(p(4.9, 0.14, 0.35, magma, 0, 0.57, 1.07));
    // Pillars.
    a.push(p(0.95, 1.1, 1.0, obsidian, -2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, basalt, -2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, obsidianLight, -2.2, 3.65, 0));
    a.push(p(0.95, 1.1, 1.0, obsidian, 2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, basalt, 2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, obsidianLight, 2.2, 3.65, 0));
    // Lintel, crest and lava band.
    a.push(p(5.7, 0.85, 1.05, basaltLight, 0, 4.25, 0));
    a.push(p(3.0, 0.5, 0.95, obsidian, 0, 4.9, 0));
    a.push(p(5.0, 0.2, 1.08, lava, 0, 4.25, 0));
    // Obsidian horns and vent.
    a.push(p(0.5, 1.35, 0.6, obsidian, -2.6, 4.95, 0));
    a.push(p(0.5, 1.35, 0.6, obsidian, 2.6, 4.95, 0));
    a.push(p(1.6, 0.4, 0.9, basalt, 0, 5.38, 0));
    a.push(p(0.75, 0.45, 0.75, lavaLight, 0, 5.78, 0));
    // Twin doors.
    a.push(p(1.35, 2.65, 0.35, door, -0.72, 2.05, 0.02));
    a.push(p(1.35, 2.65, 0.35, door, 0.72, 2.05, 0.02));
    a.push(p(1.05, 0.22, 0.16, doorLight, -0.72, 2.95, 0.24));
    a.push(p(1.05, 0.22, 0.16, doorLight, 0.72, 2.95, 0.24));
    a.push(p(0.22, 2.4, 0.18, stone, 0, 2.05, 0.25));
    // Magma seal and ember.
    a.push(p(1.25, 1.25, 0.22, obsidianLight, 0, 2.25, 0.28));
    a.push(p(0.72, 0.72, 0.25, lava, 0, 2.25, 0.42));
    a.push(p(0.36, 0.72, 0.28, glow, 0, 2.25, 0.46));
    a.push(p(2.3, 0.24, 0.22, lavaLight, 0, 3.12, 0.36));

    join(a).scale(0.8, 0.8, 0.8).named("voute_monde_volcanique")
}
