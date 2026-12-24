// Chantelune — Chouette-champignon de la Forêt (Écho rare, budget 500/650 tris).
// Voxel rebuild: lavender owl with wide face disks, mushroom cap hat, gold moon crest,
// layered wings and teal spore gem.
import "voxel_kit" as k;

const TITLE = "Écho · Chantelune";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const BODY = hx(0xBCB0E8);
const PALE = hx(0xEEE8FA);
const WING = hx(0xD8CEF4);
const DEEP = hx(0x8C7CC4);
const GOLD = hx(0xF6D678);
const GOLD_DARK = hx(0xD6A84C);
const TEAL = hx(0x8CE6E0);
const INK = hx(0x322848);
const WHITE = hx(0xFFFFFF);

fn build() {
    let p = [];

    // Round body, pale belly, speckles.
    p.push(k::vb(1.9, 1.9, 1.62, BODY, 0, 2.05, 0));
    p.push(k::vb(1.36, 1.3, 0.46, PALE, 0, 1.96, 0.72));
    p.push(k::vb(0.34, 0.28, 0.16, DEEP, -0.32, 2.3, 0.97));
    p.push(k::vb(0.3, 0.24, 0.16, DEEP, 0.34, 1.95, 0.97));

    // Spread wings: three stepped feathers per side + highlights.
    p += k::pair(0.36, 1.7, 1.5, WING, 1.15, 2.12, -0.15);
    p += k::pair(0.3, 1.32, 1.24, BODY, 1.48, 2.36, -0.25);
    p += k::pair(0.26, 0.85, 0.95, DEEP, 1.76, 2.62, -0.35);
    p += k::pair(0.14, 0.55, 0.8, PALE, 1.62, 2.25, 0.08);

    // Face disks, gold-ringed eyes, beak.
    p += k::pair(0.78, 0.78, 0.16, PALE, 0.48, 3.0, 0.84);
    p += k::eyes(0.48, 3.0, 0.9, 0.42, GOLD, INK);
    p += k::vpair(0.14, 0.14, 0.18, WHITE, 0.41, 3.1, 1.02);
    p.push(k::vb(0.42, 0.36, 0.48, GOLD, 0, 2.72, 1.02));
    p.push(k::vb(0.28, 0.22, 0.3, GOLD_DARK, 0, 2.56, 1.2));

    // Ear tufts, feet, tail fan.
    p += k::pair(0.34, 0.72, 0.34, DEEP, 0.64, 3.82, 0.34);
    p += k::pair(0.32, 0.88, 0.32, GOLD_DARK, 0.55, 0.6, 0.18);
    p += k::pair(0.42, 0.34, 0.52, GOLD_DARK, 0.55, 0.17, 0.18);
    p += k::pair(0.22, 0.18, 0.34, GOLD, 0.72, 0.09, 0.42);
    p.push(k::vb(0.9, 0.46, 0.72, WING, 0, 1.42, -1.05));
    p.push(k::vb(0.66, 0.34, 0.66, BODY, 0, 1.3, -1.56));
    p.push(k::vb(0.42, 0.26, 0.56, DEEP, 0, 1.22, -2.0));

    // Chest ruff.
    p += k::pair(0.56, 0.42, 0.35, PALE, 0.42, 2.68, 0.9);

    // Mushroom cap hat: three violet tiers and cream spots.
    p.push(k::vb(2.55, 0.44, 2.8, hx(0x6C5CA8), 0, 3.55, -0.1));
    p.push(k::vb(2.1, 0.46, 2.3, DEEP, 0, 3.98, -0.1));
    p.push(k::vb(1.45, 0.4, 1.6, hx(0xA494DC), 0, 4.38, -0.1));
    p.push(k::vb(0.72, 0.34, 0.74, PALE, -0.72, 4.28, 0.55));
    p.push(k::vb(0.58, 0.32, 0.62, PALE, 0.7, 4.2, 0.28));
    p.push(k::vb(0.46, 0.3, 0.5, PALE, 0.12, 4.62, -0.45));

    // Gold moon crest and teal spore gem on the front of the cap.
    p.push(k::vb(0.9, 0.22, 0.3, GOLD, 0, 3.86, 1.32));
    p.push(k::vb(0.3, 0.44, 0.3, GOLD, 0.36, 3.68, 1.32));
    p.push(k::vb(0.3, 0.3, 0.3, GOLD, -0.34, 3.74, 1.32));
    p.push(k::vg(0.3, 0.3, 0.26, TEAL, 0, 3.62, 1.38));

    join(p).named("chantelune")
}
