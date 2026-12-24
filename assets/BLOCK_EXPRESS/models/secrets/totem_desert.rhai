// BLOCK EXPRESS — Cristal résonant du Désert (voxel, GeoMeshy).
// 22 boxes = 264 triangles (target 100, max 300), scaled 0.75. Sandstone totem, sun disc and quartz shards.

const TITLE = "BLOCK EXPRESS — Cristal résonant du Désert (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let sand = hx(0xE8CC8A);
    let sandDark = hx(0xB88A54);
    let sandLight = hx(0xF6E2AE);
    let stone = hx(0xBA9670);
    let stoneDark = hx(0x7C5E48);
    let amber = hx(0xE89A40);
    let gold = hx(0xFFD05A);
    let quartz = hx(0x74D8E2);
    let quartzLight = hx(0xB8F2F4);
    let glow = hx(0xFFE8A4);
    let dark = hx(0x4E3A2A);

    let a = [];
    // Sandstone base with turquoise inlay.
    a.push(p(2.4, 0.5, 2.4, sand, 0, 0.25, 0));
    a.push(p(1.95, 0.35, 1.95, sandDark, 0, 0.675, 0));
    a.push(p(1.35, 0.28, 2.05, quartz, 0, 0.25, 0));
    a.push(p(1.05, 1.9, 1.05, stone, 0, 1.75, 0));
    // Shaft and head.
    a.push(p(1.5, 1.55, 1.4, amber, 0, 3.45, 0));
    a.push(p(1.68, 0.28, 1.58, gold, 0, 4.28, 0));
    a.push(p(1.9, 1.45, 1.75, sandLight, 0, 5.08, 0));
    // Sun crest on top.
    a.push(p(2.15, 0.32, 2.0, gold, 0, 5.9, 0));
    a.push(p(0.95, 0.65, 0.95, gold, 0, 6.36, 0));
    a.push(p(0.38, 0.8, 0.38, amber, 0, 7.02, 0));
    // Quartz shards flanking the head.
    a.push(p(0.38, 1.5, 0.55, quartz, -1.14, 5.05, 0.1));
    a.push(p(0.38, 1.5, 0.55, quartz, 1.14, 5.05, 0.1));
    a.push(p(0.5, 0.3, 0.65, quartzLight, -1.14, 5.88, 0.1));
    a.push(p(0.5, 0.3, 0.65, quartzLight, 1.14, 5.88, 0.1));
    // Face.
    a.push(p(0.36, 0.3, 0.18, glow, -0.45, 5.22, 0.89));
    a.push(p(0.36, 0.3, 0.18, glow, 0.45, 5.22, 0.89));
    a.push(p(1.15, 0.26, 0.2, stoneDark, 0, 5.62, 0.87));
    a.push(p(0.55, 0.26, 0.2, dark, 0, 4.8, 0.88));
    // Sun emblem and chest gem.
    a.push(p(0.86, 0.86, 0.18, gold, 0, 3.45, 0.77));
    a.push(p(0.42, 0.42, 0.22, amber, 0, 3.45, 0.9));
    a.push(p(0.6, 0.6, 0.18, quartzLight, 0, 4.5, 0.74));
    a.push(p(0.75, 0.35, 0.5, stoneDark, 0.85, 0.95, 0.6));

    join(a).scale(0.75, 0.75, 0.75).named("totem_desert")
}
