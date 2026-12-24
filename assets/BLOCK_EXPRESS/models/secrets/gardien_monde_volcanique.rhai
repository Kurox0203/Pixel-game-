// BLOCK EXPRESS — Volkanos (voxel Monde volcanique, GeoMeshy).
// 25 boxes = 300 triangles (target 100, max 300), scaled 0.88. Magma titan with obsidian horns and glowing core.

const TITLE = "BLOCK EXPRESS — Volkanos (voxel)";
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
    let sulfur = hx(0xE8D656);
    let ash = hx(0x806E7E);

    let a = [];
    // Feet and legs.
    a.push(p(1.5, 0.75, 1.9, obsidian, -1.05, 0.375, 0.15));
    a.push(p(1.5, 0.75, 1.9, obsidian, 1.05, 0.375, 0.15));
    a.push(p(1.15, 1.9, 1.3, basalt, -1.0, 1.55, 0));
    a.push(p(1.15, 1.9, 1.3, basalt, 1.0, 1.55, 0));
    // Torso and obsidian plates.
    a.push(p(3.3, 2.6, 2.3, basaltLight, 0, 3.6, 0));
    a.push(p(2.0, 1.8, 0.3, obsidianLight, 0, 3.7, 1.22));
    a.push(p(1.05, 0.95, 0.25, lavaLight, 0, 3.7, 1.42));
    a.push(p(0.6, 0.5, 0.25, magma, 0, 2.65, 1.18));
    a.push(p(1.2, 0.7, 1.5, obsidian, -1.45, 4.95, 0));
    a.push(p(1.2, 0.7, 1.5, obsidian, 1.45, 4.95, 0));
    // Arms, fists and lava cuffs.
    a.push(p(0.95, 2.7, 0.95, basalt, -2.25, 3.7, 0));
    a.push(p(0.95, 2.7, 0.95, basalt, 2.25, 3.7, 0));
    a.push(p(1.3, 1.05, 1.3, basaltDark, -2.25, 2.15, 0.15));
    a.push(p(1.3, 1.05, 1.3, basaltDark, 2.25, 2.15, 0.15));
    a.push(p(1.0, 0.2, 1.0, lava, -2.25, 3.15, 0));
    a.push(p(1.0, 0.2, 1.0, lava, 2.25, 3.15, 0));
    // Head, jaw and eyes.
    a.push(p(1.95, 1.55, 1.8, basalt, 0, 5.65, 0));
    a.push(p(1.3, 0.5, 1.2, basaltDark, 0, 5.0, 0.65));
    a.push(p(0.4, 0.3, 0.2, glow, -0.46, 5.8, 0.93));
    a.push(p(0.4, 0.3, 0.2, glow, 0.46, 5.8, 0.93));
    // Obsidian horns.
    a.push(p(0.38, 1.45, 0.55, obsidian, -0.98, 6.95, 0.05));
    a.push(p(0.38, 1.45, 0.55, obsidian, 0.98, 6.95, 0.05));
    // Back ridge, seam and magma plume.
    a.push(p(1.2, 1.4, 0.6, obsidian, 0, 4.9, -1.15));
    a.push(p(0.7, 0.9, 0.2, lava, 0, 3.8, -1.2));
    a.push(p(0.7, 0.7, 0.7, lavaLight, 0, 6.75, 0.1));

    join(a).scale(0.88, 0.88, 0.88).named("gardien_monde_volcanique")
}
