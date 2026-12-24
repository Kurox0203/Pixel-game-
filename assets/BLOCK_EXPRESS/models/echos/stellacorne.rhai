// Stellacorne — Cerf légendaire des Cimes du Royaume glacé (Écho légendaire, budget 1100/1500 tris).
// Voxel rebuild: tall snow stag with towering branching crystal antlers, frost mane,
// purple star markings, aurora gems and flowing ice tail.
import "voxel_kit" as k;

const TITLE = "Écho · Stellacorne";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const SNOW = hx(0xE4F4FC);
const SNOW_LIGHT = hx(0xFFFFFF);
const ICE = hx(0x94E2D4);
const ICE_LIGHT = hx(0xC8FAF0);
const PURPLE = hx(0x786CDA);
const DEEP = hx(0x4A589C);
const GOLD = hx(0xFAF0AA);
const GLOW = hx(0x9CF6F0);
const INK = hx(0x243A62);

fn build() {
    let p = [];

    // Slender body, pale belly, chest fluff, star spots on the back.
    p.push(k::vb(1.9, 1.5, 3.1, SNOW, 0, 2.58, -0.12));
    p.push(k::vb(1.45, 0.6, 2.4, SNOW_LIGHT, 0, 2.14, 0.22));
    p.push(k::vb(1.42, 0.62, 0.5, SNOW_LIGHT, 0, 2.56, 1.56));
    p.push(k::vb(0.62, 0.2, 0.66, PURPLE, -0.48, 3.36, 0.56));
    p.push(k::vb(0.58, 0.2, 0.62, ICE, 0.42, 3.36, -0.18));
    p.push(k::vb(0.5, 0.2, 0.54, DEEP, -0.22, 3.36, -0.92));
    p.push(k::vg(0.3, 0.22, 0.34, GLOW, 0.22, 3.38, 0.95));

    // Four long legs, gold hooves, ice knee tufts.
    p += k::fourLegs(0.7, 1.04, 0.46, 2.0, 0.5, SNOW, 0.0, 0.0);
    p += k::fourLegs(0.7, 1.04, 0.58, 0.3, 0.62, GOLD, 0.0, 0.0);
    p += k::pair(0.6, 0.42, 0.58, ICE, 0.7, 1.68, 0.82);
    p += k::pair(0.44, 0.3, 0.42, PURPLE, 0.7, 1.72, -0.6);

    // Flowing ice tail with glowing tip.
    p.push(k::vb(0.74, 0.74, 0.9, ICE, 0, 2.74, -1.86));
    p.push(k::vb(0.86, 0.82, 0.88, SNOW, 0, 3.0, -2.46));
    p.push(k::vb(0.76, 0.74, 0.82, ICE_LIGHT, 0, 3.28, -3.04));
    p.push(k::vb(0.62, 0.62, 0.7, PURPLE, 0, 3.58, -3.56));
    p.push(k::vg(0.5, 0.5, 0.6, GLOW, 0, 3.9, -4.0));
    p.push(k::vg(0.28, 0.42, 0.36, ICE_LIGHT, 0, 4.24, -4.24));
    p += k::vpair(0.14, 0.38, 0.54, GLOW, 0.46, 3.2, -2.86);

    // Neck and layered frost mane.
    p.push(k::vb(1.06, 1.5, 1.06, SNOW, 0, 3.82, 1.24));
    p += k::pair(0.62, 0.78, 0.56, ICE_LIGHT, 0.72, 3.72, 1.16);
    p += k::pair(0.56, 0.68, 0.5, ICE, 0.52, 4.22, 1.4);
    p += k::pair(0.46, 0.56, 0.46, SNOW_LIGHT, 0.38, 3.46, 1.78);
    p += k::pair(0.5, 0.62, 0.46, PURPLE, 0.82, 3.3, 0.86);

    // Head, cheeks, muzzle, nose, eyes and glints.
    p.push(k::vb(1.56, 1.36, 1.46, SNOW, 0, 4.74, 1.84));
    p.push(k::vb(0.96, 0.64, 0.68, SNOW_LIGHT, 0, 4.52, 2.56));
    p.push(k::vb(0.42, 0.3, 0.22, INK, 0, 4.62, 2.92));
    p += k::pair(0.44, 0.5, 0.46, SNOW_LIGHT, 0.86, 4.52, 2.02);
    p += k::eyes(0.5, 4.94, 2.54, 0.38, INK, hx(0x84EEF2));
    p += k::vpair(0.12, 0.12, 0.14, SNOW_LIGHT, 0.44, 5.04, 2.64);

    // Ears with inner frost.
    p += k::pair(0.38, 0.82, 0.32, SNOW, 0.86, 5.48, 1.58);
    p += k::pair(0.22, 0.56, 0.16, ICE_LIGHT, 0.86, 5.5, 1.78);

    // Towering branching crystal antlers: 12 blocks per side.
    // Main beams.
    p += k::pair(0.3, 1.55, 0.3, ICE_LIGHT, 0.56, 5.86, 1.52);
    p += k::pair(0.26, 1.25, 0.26, SNOW, 0.8, 7.02, 1.5);
    // Outward branch and its upward tine.
    p += k::pair(0.82, 0.26, 0.26, SNOW, 1.2, 6.36, 1.5);
    p += k::pair(0.24, 1.05, 0.24, ICE_LIGHT, 1.58, 6.86, 1.5);
    // Second outer branch and its tine.
    p += k::pair(0.74, 0.24, 0.24, SNOW, 1.14, 7.62, 1.5);
    p += k::pair(0.22, 0.76, 0.22, ICE_LIGHT, 1.48, 8.0, 1.5);
    // Inner branch and tine.
    p += k::pair(0.6, 0.24, 0.24, SNOW, 0.4, 6.56, 1.5);
    p += k::pair(0.22, 0.75, 0.22, ICE_LIGHT, 0.3, 7.02, 1.5);
    // Glowing crystal tips on each antler.
    p += k::vpair(0.38, 0.64, 0.38, GLOW, 0.8, 7.94, 1.5);
    p += k::vpair(0.32, 0.44, 0.32, GLOW, 1.58, 7.54, 1.5);
    p += k::vpair(0.3, 0.42, 0.3, ICE, 1.48, 8.52, 1.5);
    p += k::vpair(0.28, 0.4, 0.28, ICE, 0.3, 7.52, 1.5);

    // Star gems on the branches and forehead.
    p.push(k::vg(0.38, 0.38, 0.3, GOLD, 0, 5.5, 2.6));
    p += k::vpair(0.3, 0.3, 0.28, GOLD, 0.82, 7.02, 1.76);
    p.push(k::vg(0.32, 0.32, 0.3, GLOW, 0, 8.12, 1.5));

    // Ice crystal shoulder shards and flank markings.
    p += k::pair(0.4, 0.95, 0.44, ICE, 1.06, 3.18, -0.52);
    p += k::vpair(0.26, 0.34, 0.28, GLOW, 1.06, 3.74, -0.52);
    p += k::pair(0.32, 0.22, 1.12, PURPLE, 0.98, 2.74, -0.16);
    p += k::pair(0.24, 0.22, 0.72, ICE, 0.94, 3.14, -0.9);
    p += k::pair(0.24, 0.24, 0.54, GOLD, 0.96, 2.36, 1.0);

    // Chest star crystal and frost sparkles.
    p.push(k::vb(0.72, 0.72, 0.24, DEEP, 0, 3.0, 1.72));
    p.push(k::vg(0.46, 0.46, 0.26, GLOW, 0, 3.0, 1.78));
    p.push(k::vg(0.28, 0.28, 0.26, GOLD, 0, 3.0, 1.86));
    p += k::vpair(0.2, 0.26, 0.22, GLOW, 2.04, 6.22, 1.2);
    p += k::vpair(0.22, 0.22, 0.22, ICE_LIGHT, 1.2, 5.42, 1.08);

    join(p).named("stellacorne")
}
