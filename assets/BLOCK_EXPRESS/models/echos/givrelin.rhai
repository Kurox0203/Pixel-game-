// Givrelin — Renard argenté du Royaume glacé (Écho rare, budget 500/650 tris).
// Voxel rebuild: silver fox with crystal ear tips, aurora ruff and glowing layered tail.
import "voxel_kit" as k;

const TITLE = "Écho · Givrelin";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const SILVER = hx(0xDCE8F6);
const SILVER_LIGHT = hx(0xF4F8FF);
const BLUE = hx(0x96C0EC);
const DEEP = hx(0x5A74C4);
const AURORA = hx(0xA0ECD6);
const AURORA_LIGHT = hx(0xD0FAF0);
const WHITE = hx(0xFFFFFF);
const INK = hx(0x2C3A5C);
const GLOW = hx(0x8CF6E2);

fn build() {
    let p = [];

    // Silver body, pale belly, blue back highlight.
    p.push(k::vb(1.5, 1.12, 2.38, SILVER, 0, 1.86, -0.1));
    p.push(k::vb(1.15, 0.56, 1.72, SILVER_LIGHT, 0, 1.56, 0.3));
    p.push(k::vb(1.1, 0.2, 1.35, BLUE, 0, 2.42, -0.26));

    // Four legs with deep-blue paws.
    p += k::fourLegs(0.55, 0.8, 0.4, 1.15, 0.42, BLUE, 0.14, 0.0);
    p += k::fourLegs(0.55, 0.8, 0.48, 0.28, 0.5, DEEP, 0.0, 0.0);

    // Aurora tail: blue base, fluffy silver sweep, glowing tip.
    p.push(k::vb(0.72, 0.78, 0.92, BLUE, 0, 1.74, -1.56));
    p.push(k::vb(0.9, 0.94, 0.92, SILVER, 0, 1.96, -2.18));
    p.push(k::vb(0.76, 0.78, 0.8, SILVER_LIGHT, 0, 2.18, -2.78));
    p.push(k::vg(0.56, 0.56, 0.64, AURORA, 0, 2.42, -3.26));
    p.push(k::vg(0.3, 0.3, 0.44, AURORA_LIGHT, 0, 2.68, -3.64));
    p += k::vpair(0.12, 0.42, 0.62, AURORA, 0.36, 2.08, -2.44);

    // Neck, head, muzzle, nose, cheek fluff and eyes.
    p.push(k::vb(0.84, 1.0, 0.86, SILVER, 0, 2.78, 0.9));
    p.push(k::vb(1.36, 1.18, 1.25, SILVER, 0, 3.38, 1.26));
    p.push(k::vb(0.78, 0.54, 0.62, SILVER_LIGHT, 0, 3.18, 1.95));
    p.push(k::vb(0.34, 0.28, 0.22, INK, 0, 3.27, 2.29));
    p += k::pair(0.4, 0.48, 0.44, WHITE, 0.74, 3.2, 1.44);
    p += k::eyes(0.43, 3.62, 1.94, 0.34, INK, hx(0x7CE6E0));
    p += k::vpair(0.1, 0.1, 0.12, WHITE, 0.38, 3.7, 2.04);

    // Crystal-tipped ears with bright inner fur.
    p += k::pair(0.48, 1.15, 0.34, BLUE, 0.64, 4.22, 1.05);
    p += k::pair(0.36, 0.82, 0.28, SILVER, 0.82, 4.86, 1.02);
    p += k::vpair(0.26, 0.62, 0.24, AURORA, 0.94, 5.36, 0.98);
    p += k::pair(0.26, 0.72, 0.14, WHITE, 0.64, 4.3, 1.23);

    // Aurora ruff around the chest.
    p.push(k::vb(1.2, 0.5, 0.46, SILVER_LIGHT, 0, 2.68, 1.28));
    p.push(k::vb(0.72, 0.34, 0.36, AURORA_LIGHT, 0, 2.42, 1.42));
    p += k::pair(0.42, 0.42, 0.38, AURORA, 0.82, 2.86, 1.14);

    // Glowing crystal patches on the back and forehead.
    p.push(k::vg(0.32, 0.24, 0.42, AURORA, 0, 2.58, 0.2));
    p.push(k::vg(0.24, 0.3, 0.2, GLOW, 0, 3.98, 1.56));

    join(p).named("givrelin")
}
