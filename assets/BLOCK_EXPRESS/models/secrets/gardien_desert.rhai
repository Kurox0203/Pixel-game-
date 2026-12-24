// BLOCK EXPRESS — Solarion (voxel Désert, GeoMeshy).
// 25 boxes = 300 triangles (target 100, max 300), scaled 0.95. Sun-lion guardian with mane and quartz horns.

const TITLE = "BLOCK EXPRESS — Solarion (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let sand = hx(0xE6C27E);
    let sandDark = hx(0xA87848);
    let sandLight = hx(0xF6E2AE);
    let stone = hx(0xC09264);
    let gold = hx(0xFFC84E);
    let goldLight = hx(0xFFE88E);
    let amber = hx(0xE88A38);
    let quartz = hx(0x74D8E2);
    let quartzLight = hx(0xB8F2F4);
    let glow = hx(0xFFE8A4);
    let dark = hx(0x4E3A2A);

    let a = [];
    // Paws and legs.
    a.push(p(1.15, 0.7, 1.5, gold, -1.05, 0.35, 1.35));
    a.push(p(1.15, 0.7, 1.5, gold, 1.05, 0.35, 1.35));
    a.push(p(1.15, 1.4, 1.4, sandDark, -1.05, 0.7, -1.4));
    a.push(p(1.15, 1.4, 1.4, sandDark, 1.05, 0.7, -1.4));
    a.push(p(0.85, 1.5, 0.85, sand, -1.05, 1.35, 1.2));
    a.push(p(0.85, 1.5, 0.85, sand, 1.05, 1.35, 1.2));
    // Body and haunch.
    a.push(p(2.7, 2.4, 3.2, sand, 0, 2.4, 0));
    a.push(p(2.9, 1.8, 1.5, stone, 0, 2.1, -1.2));
    // Golden chest plate and sun gem.
    a.push(p(2.0, 1.7, 0.32, gold, 0, 2.6, 1.65));
    a.push(p(0.7, 0.7, 0.24, amber, 0, 2.6, 1.88));
    // Head, snout and nose.
    a.push(p(2.2, 1.8, 2.0, sandLight, 0, 4.35, 1.35));
    a.push(p(1.05, 0.75, 0.85, sand, 0, 4.0, 2.55));
    a.push(p(0.45, 0.3, 0.25, dark, 0, 4.15, 3.02));
    // Eyes.
    a.push(p(0.38, 0.3, 0.2, glow, -0.55, 4.65, 2.38));
    a.push(p(0.38, 0.3, 0.2, glow, 0.55, 4.65, 2.38));
    // Sun mane.
    a.push(p(2.8, 0.55, 1.3, gold, 0, 5.45, 1.25));
    a.push(p(0.5, 1.9, 1.4, amber, -1.5, 4.45, 1.2));
    a.push(p(0.5, 1.9, 1.4, amber, 1.5, 4.45, 1.2));
    a.push(p(0.9, 0.5, 0.5, gold, 0, 3.25, 2.0));
    // Quartz horns.
    a.push(p(0.38, 1.05, 0.4, quartz, -0.72, 5.55, 1.55));
    a.push(p(0.38, 1.05, 0.4, quartz, 0.72, 5.55, 1.55));
    // Tail and crystals.
    a.push(p(0.6, 0.6, 2.1, sandDark, 0, 2.7, -2.45));
    a.push(p(0.85, 0.85, 0.55, quartzLight, 0, 2.7, -3.6));
    a.push(p(0.55, 1.0, 0.6, quartz, 0, 3.95, -0.9));
    // Flank guard plate.
    a.push(p(0.3, 1.0, 1.3, amber, -1.48, 2.0, 0.2));

    join(a).scale(0.95, 0.95, 0.95).named("gardien_desert")
}
