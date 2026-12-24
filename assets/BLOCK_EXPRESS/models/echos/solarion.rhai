// Solarion — Colosse de quartz solaire du Désert (Écho légendaire, budget 1100/1500 tris).
// Voxel rebuild: golden lion-like colossus, radiant stepped mane, floating sun halo,
// chest sun disk, crystal crown and massive paws.
import "voxel_kit" as k;

const TITLE = "Écho · Solarion";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const GOLD = hx(0xF4C454);
const GOLD_LIGHT = hx(0xFFE08C);
const PALE = hx(0xFFF4D8);
const ORANGE = hx(0xE89038);
const ORANGE_DARK = hx(0xA86824);
const BRONZE = hx(0x9C6424);
const QUARTZ = hx(0xFFD678);
const GLOW = hx(0xFFF0B8);
const INK = hx(0x3C2810);

fn build() {
    let p = [];

    // Massive legs, paws and gold cuffs.
    p += k::fourLegs(1.02, 1.22, 0.82, 1.55, 0.86, GOLD, 0.4, 0.0);
    p += k::fourLegs(1.02, 1.22, 1.04, 0.4, 1.08, PALE, 0.0, 0.0);
    p += k::fourLegs(1.02, 1.22, 0.94, 0.34, 0.98, ORANGE, 0.4, 0.0);
    p += k::fourLegs(1.02, 1.22, 0.3, 0.24, 0.38, BRONZE, 0.0, 0.12);

    // Torso, pale belly, chest and back sun plates.
    p.push(k::vb(3.2, 2.0, 3.8, GOLD, 0, 2.75, -0.15));
    p.push(k::vb(1.9, 0.62, 2.5, PALE, 0, 2.02, 0.32));
    p.push(k::vb(2.4, 1.15, 0.65, GOLD_LIGHT, 0, 2.92, 1.72));
    p.push(k::vb(2.2, 0.34, 1.15, ORANGE, 0, 3.78, 0.55));
    p.push(k::vb(1.75, 0.3, 1.0, GOLD_LIGHT, 0, 3.74, -0.72));
    p.push(k::vb(1.2, 0.28, 0.8, ORANGE_DARK, 0, 3.18, -1.9));
    p += k::pair(0.28, 0.52, 1.7, ORANGE, 1.64, 2.58, -0.35);

    // Head, face plate, muzzle, brows, eyes and cheek mane.
    p.push(k::vb(2.1, 1.86, 2.0, GOLD, 0, 4.62, 1.78));
    p.push(k::vb(1.5, 1.16, 0.36, PALE, 0, 4.54, 2.78));
    p.push(k::vb(1.08, 0.66, 0.62, GOLD_LIGHT, 0, 4.28, 3.06));
    p.push(k::vb(0.5, 0.32, 0.22, INK, 0, 4.4, 3.4));
    p += k::pair(0.66, 0.22, 0.32, ORANGE_DARK, 0.52, 5.06, 2.86);
    p += k::eyes(0.48, 4.68, 2.98, 0.38, INK, hx(0xFFE07A));
    p += k::vpair(0.12, 0.12, 0.14, PALE, 0.43, 4.78, 3.08);
    p += k::pair(0.42, 0.56, 0.44, ORANGE, 0.98, 4.28, 2.62);
    p += k::pair(0.52, 0.7, 0.62, ORANGE, 1.22, 4.76, 1.98);

    // Radiant mane: stepped sun-ray blocks around the neck.
    p.push(k::vb(2.8, 0.56, 0.72, ORANGE, 0, 3.86, 1.92));
    p.push(k::vb(2.4, 0.52, 0.62, GOLD_LIGHT, 0, 5.58, 1.72));
    p += k::pair(0.56, 1.5, 0.62, ORANGE, 1.28, 4.72, 1.7);
    p += k::pair(0.56, 0.9, 0.6, GOLD_LIGHT, 1.52, 5.3, 1.62);
    p += k::pair(0.46, 1.05, 0.6, ORANGE_DARK, 1.86, 4.12, 1.46);

    // Crystal crown between the mane rays.
    p.push(k::vb(0.58, 1.35, 0.58, QUARTZ, 0, 5.86, 2.0));
    p.push(k::vg(0.4, 0.42, 0.4, GLOW, 0, 6.62, 2.0));
    p += k::pair(0.42, 0.95, 0.44, QUARTZ, 0.58, 5.62, 1.96);
    p += k::vpair(0.28, 0.34, 0.3, GLOW, 0.58, 6.24, 1.96);
    p += k::pair(0.34, 0.68, 0.36, ORANGE, 1.08, 5.38, 1.9);

    // Floating sun halo: stepped golden ring with glowing quartz nodes.
    let hx0 = 0.0;
    let hy = 6.86;
    let hz = 1.35;
    p.push(k::vb(1.8, 0.24, 0.38, GOLD, 0, hy + 1.0, hz));
    p.push(k::vb(1.8, 0.24, 0.38, GOLD, 0, hy - 1.0, hz));
    p += k::pair(0.38, 0.24, 1.9, GOLD, 1.72, hy + 0.98, hz);
    p += k::pair(0.38, 0.24, 1.9, GOLD, 1.72, hy - 0.98, hz);
    p.push(k::vb(0.38, 0.5, 0.5, GOLD_LIGHT, 2.1, hy, hz));
    p.push(k::vb(0.38, 0.5, 0.5, GOLD_LIGHT, -2.1, hy, hz));
    p.push(k::vb(0.5, 0.44, 0.38, GOLD_LIGHT, 0, hy + 1.28, hz));
    p.push(k::vg(0.5, 0.5, 0.44, GLOW, 0, hy, hz + 1.0));
    p += k::vpair(0.3, 0.3, 0.32, GLOW, 1.22, hy + 0.8, hz + 0.2);
    p += k::vpair(0.3, 0.3, 0.32, GLOW, 1.22, hy - 0.8, hz + 0.2);

    // Tail: stepped golden segments with a blazing sun tuft.
    p.push(k::vb(0.72, 0.72, 0.9, GOLD, 0, 2.86, -2.28));
    p.push(k::vb(0.78, 0.78, 0.85, ORANGE, 0, 3.1, -2.92));
    p.push(k::vb(0.72, 0.72, 0.8, GOLD_LIGHT, 0, 3.42, -3.5));
    p.push(k::vb(0.64, 0.64, 0.72, GOLD, 0, 3.84, -4.02));
    p.push(k::vb(0.62, 0.62, 0.66, ORANGE, 0, 4.32, -4.48));
    p.push(k::vg(0.54, 0.54, 0.54, QUARTZ, 0, 4.76, -4.78));
    p.push(k::vg(0.3, 0.44, 0.3, GLOW, 0, 5.14, -4.92));

    // Chest sun disk with glowing core.
    p.push(k::vb(1.18, 1.18, 0.26, ORANGE_DARK, 0, 3.02, 1.9));
    p.push(k::vb(0.88, 0.88, 0.28, QUARTZ, 0, 3.02, 1.96));
    p.push(k::vg(0.48, 0.48, 0.3, GLOW, 0, 3.02, 2.04));

    // Shoulder pauldrons, back crystals and quartz accents.
    p += k::pair(0.84, 0.64, 0.94, ORANGE, 1.62, 3.42, 0.18);
    p += k::vpair(0.34, 0.34, 0.36, QUARTZ, 1.62, 3.8, 0.4);
    p += k::pair(0.42, 1.1, 0.46, QUARTZ, 0.78, 3.86, -1.18);
    p.push(k::vb(0.46, 1.35, 0.5, QUARTZ, 0, 3.94, -1.62));
    p.push(k::vg(0.3, 0.36, 0.3, GLOW, 0, 4.5, -1.62));
    p += k::vpair(0.24, 0.34, 0.26, GLOW, 0.78, 4.42, -1.18);

    // Forehead crest jewel and flank markings.
    p.push(k::vg(0.36, 0.36, 0.24, GLOW, 0, 5.18, 2.94));
    p += k::pair(0.42, 0.2, 1.35, ORANGE, 1.58, 3.06, -1.02);
    p.push(k::vb(0.66, 0.22, 0.55, GOLD_LIGHT, -0.56, 3.56, -0.92));

    join(p).named("solarion")
}
