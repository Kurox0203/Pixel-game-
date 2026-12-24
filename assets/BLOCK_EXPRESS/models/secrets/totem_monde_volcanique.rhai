// BLOCK EXPRESS — Vanne de lave (voxel Monde volcanique, GeoMeshy).
// 22 boxes = 264 triangles (target 100, max 300), scaled 0.75. Basalt totem with obsidian horns and lava seams.

const TITLE = "BLOCK EXPRESS — Vanne de lave (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let basalt = hx(0x4A4452);
    let basaltDark = hx(0x2E2A3A);
    let basaltLight = hx(0x6C626C);
    let obsidian = hx(0x241E2E);
    let lava = hx(0xFA7E30);
    let lavaLight = hx(0xFFBA48);
    let magma = hx(0xE84A2C);
    let sulfur = hx(0xE8D656);
    let ash = hx(0x806E7E);
    let glow = hx(0xFFA046);

    let a = [];
    // Basalt base and magma seam.
    a.push(p(2.4, 0.5, 2.4, basaltDark, 0, 0.25, 0));
    a.push(p(1.95, 0.35, 1.95, basalt, 0, 0.675, 0));
    a.push(p(1.9, 0.18, 0.36, lava, 0, 0.28, 1.03));
    a.push(p(1.05, 1.85, 1.05, basalt, 0, 1.75, 0));
    // Body and belt.
    a.push(p(1.5, 1.5, 1.4, basaltLight, 0, 3.42, 0));
    a.push(p(1.68, 0.28, 1.58, obsidian, 0, 4.26, 0));
    // Head and obsidian horns.
    a.push(p(1.9, 1.45, 1.78, basalt, 0, 5.05, 0));
    a.push(p(0.42, 1.6, 0.62, obsidian, -1.14, 5.35, 0.05));
    a.push(p(0.42, 1.6, 0.62, obsidian, 1.14, 5.35, 0.05));
    a.push(p(0.28, 0.65, 0.42, lava, -1.14, 6.25, 0.1));
    a.push(p(0.28, 0.65, 0.42, lava, 1.14, 6.25, 0.1));
    // Magma crown and vent.
    a.push(p(2.1, 0.35, 2.0, basaltDark, 0, 5.92, 0));
    a.push(p(1.15, 0.4, 1.1, lava, 0, 6.3, 0));
    a.push(p(0.6, 0.6, 0.6, lavaLight, 0, 6.76, 0));
    // Face.
    a.push(p(0.38, 0.3, 0.18, glow, -0.45, 5.2, 0.92));
    a.push(p(0.38, 0.3, 0.18, glow, 0.45, 5.2, 0.92));
    a.push(p(1.15, 0.26, 0.2, basaltDark, 0, 5.6, 0.9));
    a.push(p(0.6, 0.3, 0.2, magma, 0, 4.74, 0.91));
    // Chest core, cracks and sulfur.
    a.push(p(0.85, 0.85, 0.18, obsidian, 0, 3.42, 0.77));
    a.push(p(0.48, 0.48, 0.22, lavaLight, 0, 3.42, 0.9));
    a.push(p(0.3, 0.9, 0.16, lava, 0.9, 2.1, 0.56));
    a.push(p(0.32, 0.32, 0.24, sulfur, -0.8, 1.0, 0.7));

    join(a).scale(0.75, 0.75, 0.75).named("totem_monde_volcanique")
}
