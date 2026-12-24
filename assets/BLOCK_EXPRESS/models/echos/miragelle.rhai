// Miragelle — Renard-fennec du Désert de cristal (Écho rare, budget 500/650 tris).
// Voxel rebuild: huge stepped quartz-tipped ears, fluffy ringed tail, gold amulet.
import "voxel_kit" as k;

const TITLE = "Écho · Miragelle";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const SAND = hx(0xE8B896);
const SAND_LIGHT = hx(0xF8D8BC);
const SAND_DARK = hx(0xC08460);
const CREAM = hx(0xF8ECD8);
const QUARTZ = hx(0xD4E8FA);
const QUARTZ_LIGHT = hx(0xECF6FF);
const GOLD = hx(0xF6BE60);
const INK = hx(0x3A2A24);
const GLOW = hx(0x9CF2F6);

fn build() {
    let p = [];

    // Slim body, cream belly, warm back stripes.
    p.push(k::vb(1.5, 1.12, 2.4, SAND, 0, 1.85, -0.1));
    p.push(k::vb(1.15, 0.58, 1.75, CREAM, 0, 1.55, 0.32));
    p.push(k::vb(0.85, 0.16, 0.55, SAND_DARK, 0, 2.41, 0.5));
    p.push(k::vb(0.72, 0.16, 0.5, SAND_LIGHT, 0, 2.41, -0.35));

    // Four legs with darker paws.
    p += k::fourLegs(0.55, 0.8, 0.4, 1.15, 0.42, SAND, 0.14, 0.0);
    p += k::fourLegs(0.55, 0.8, 0.48, 0.28, 0.5, SAND_DARK, 0.0, 0.0);

    // Big layered tail: sand, cream ring, quartz tip.
    p.push(k::vb(0.72, 0.78, 0.95, SAND_DARK, 0, 1.72, -1.56));
    p.push(k::vb(0.88, 0.92, 0.92, SAND, 0, 1.92, -2.2));
    p.push(k::vb(0.72, 0.74, 0.8, CREAM, 0, 2.12, -2.78));
    p.push(k::vb(0.48, 0.46, 0.56, QUARTZ, 0, 2.3, -3.24));

    // Neck, head, muzzle, nose, cheeks, eyes.
    p.push(k::vb(0.82, 1.0, 0.86, SAND, 0, 2.78, 0.9));
    p.push(k::vb(1.36, 1.18, 1.25, SAND, 0, 3.38, 1.25));
    p.push(k::vb(0.78, 0.56, 0.62, CREAM, 0, 3.18, 1.94));
    p.push(k::vb(0.36, 0.28, 0.22, INK, 0, 3.27, 2.28));
    p += k::pair(0.36, 0.46, 0.42, SAND_LIGHT, 0.72, 3.22, 1.45);
    p += k::eyes(0.43, 3.62, 1.94, 0.34, INK, hx(0xF6C65A));
    p += k::vpair(0.1, 0.1, 0.12, QUARTZ_LIGHT, 0.38, 3.7, 2.04);

    // Huge fennec ears with quartz tips and pale inner ear.
    p += k::pair(0.52, 1.3, 0.34, SAND_DARK, 0.68, 4.28, 1.05);
    p += k::pair(0.42, 1.0, 0.3, SAND, 0.88, 5.02, 1.0);
    p += k::vpair(0.32, 0.68, 0.26, QUARTZ, 1.02, 5.62, 0.95);
    p += k::pair(0.28, 0.78, 0.14, CREAM, 0.68, 4.36, 1.24);

    // Quartz crest between the ears.
    p.push(k::vb(0.42, 0.42, 0.42, QUARTZ, 0, 4.06, 1.4));
    p.push(k::vg(0.3, 0.48, 0.3, QUARTZ_LIGHT, 0, 4.36, 1.38));
    p.push(k::vg(0.22, 0.32, 0.22, GLOW, 0, 3.9, 1.62));

    // Gold amulet and side neck fur.
    p += k::pair(0.2, 0.7, 0.3, GOLD, 0.48, 2.86, 1.16);
    p.push(k::vg(0.42, 0.42, 0.24, QUARTZ_LIGHT, 0, 2.72, 1.3));
    p.push(k::vb(0.44, 0.28, 0.26, GOLD, 0, 2.56, 1.24));

    join(p).named("miragelle")
}
