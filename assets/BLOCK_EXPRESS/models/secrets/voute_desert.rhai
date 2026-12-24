// BLOCK EXPRESS — Grotte du Cœur (voxel Désert, GeoMeshy).
// 23 boxes = 276 triangles (target 100, max 300), scaled 0.8. Sandstone vault with sun seal and quartz shards.

const TITLE = "BLOCK EXPRESS — Grotte du Coeur (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let sand = hx(0xE0B874);
    let sandDark = hx(0xA87848);
    let sandLight = hx(0xF4DCA4);
    let stone = hx(0xC09264);
    let stoneDark = hx(0x7C5A3E);
    let door = hx(0x4C3626);
    let doorLight = hx(0x6A4C32);
    let gold = hx(0xFFC84E);
    let goldLight = hx(0xFFE88E);
    let amber = hx(0xE88A38);
    let quartz = hx(0x74D8E2);
    let quartzLight = hx(0xB8F2F4);
    let glow = hx(0xFFE8A4);
    let dark = hx(0x3A281E);

    let a = [];
    // Steps.
    a.push(p(5.4, 0.35, 2.2, stoneDark, 0, 0.175, 0.3));
    a.push(p(4.6, 0.35, 1.8, sand, 0, 0.525, 0.2));
    // Pillars with banded sandstone.
    a.push(p(0.95, 1.1, 1.0, stoneDark, -2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, sand, -2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, gold, -2.2, 3.65, 0));
    a.push(p(0.95, 1.1, 1.0, stoneDark, 2.2, 1.15, 0));
    a.push(p(0.8, 1.7, 0.85, sand, 2.2, 2.55, 0));
    a.push(p(1.05, 0.5, 1.05, gold, 2.2, 3.65, 0));
    // Lintel and stepped crest.
    a.push(p(5.7, 0.85, 1.05, sandLight, 0, 4.25, 0));
    a.push(p(2.9, 0.45, 0.9, stone, 0, 4.9, 0));
    a.push(p(2.0, 0.4, 0.8, stoneDark, 0, 5.32, 0));
    // Sun crest and quartz shards.
    a.push(p(1.1, 0.35, 1.1, gold, 0, 4.25, 0.42));
    a.push(p(0.55, 1.15, 0.45, quartz, -2.6, 4.35, 0));
    a.push(p(0.55, 1.15, 0.45, quartz, 2.6, 4.35, 0));
    // Twin doors and carved panels.
    a.push(p(1.35, 2.65, 0.35, door, -0.72, 2.05, 0.02));
    a.push(p(1.35, 2.65, 0.35, door, 0.72, 2.05, 0.02));
    a.push(p(1.05, 0.25, 0.16, doorLight, -0.72, 2.95, 0.24));
    a.push(p(1.05, 0.25, 0.16, doorLight, 0.72, 2.95, 0.24));
    // Sun seal, turquoise inlay and lock bar.
    a.push(p(1.25, 1.25, 0.22, gold, 0, 2.25, 0.28));
    a.push(p(0.72, 0.72, 0.25, amber, 0, 2.25, 0.42));
    a.push(p(0.34, 0.9, 0.25, quartzLight, 0, 2.25, 0.46));
    a.push(p(2.3, 0.24, 0.22, goldLight, 0, 2.25, 0.36));
    a.push(p(0.42, 0.5, 0.25, dark, 0, 3.1, 0.44));

    join(a).scale(0.8, 0.8, 0.8).named("voute_desert")
}
