// Brindille — Faon de bois curieux de la Forêt (Écho commun, budget 300/450 tris).
// Voxel rebuild: slender wooden fawn, cream belly, layered leaf antlers, four hooves.
import "voxel_kit" as k;

const TITLE = "Écho · Brindille";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const WOOD = hx(0xA88058);
const WOOD_LIGHT = hx(0xD8B884);
const WOOD_DARK = hx(0x8C6040);
const CREAM = hx(0xF0DCC0);
const CREAM_LIGHT = hx(0xF8ECD8);
const ANTLER = hx(0xE8C88C);
const HOOF = hx(0x5A3C24);
const INK = hx(0x3C2818);
const LEAF = hx(0x7CC462);
const LEAF_LIGHT = hx(0xB4E48C);

fn build() {
    let p = [];

    // Slim body, cream belly and three back spots.
    p.push(k::vb(1.65, 1.2, 2.55, WOOD, 0, 1.9, 0));
    p.push(k::vb(1.3, 0.55, 2.05, CREAM, 0, 1.48, 0.22));
    p.push(k::vb(0.55, 0.14, 0.55, WOOD_LIGHT, -0.4, 2.53, 0.55));
    p.push(k::vb(0.45, 0.14, 0.5, WOOD_LIGHT, 0.35, 2.53, -0.25));
    p.push(k::vb(0.35, 0.14, 0.4, WOOD_LIGHT, -0.15, 2.53, -0.9));

    // Four long legs and hooves.
    p += k::fourLegs(0.6, 0.85, 0.42, 1.3, 0.44, WOOD, 0.0, 0.0);
    p += k::fourLegs(0.6, 0.85, 0.5, 0.28, 0.52, HOOF, 0.0, 0.0);

    // Tail, chest tuft and neck.
    p.push(k::vb(0.62, 0.62, 0.7, WOOD_LIGHT, 0, 2.05, -1.48));
    p.push(k::vb(0.5, 0.35, 0.35, CREAM, 0, 2.35, -1.82));
    p.push(k::vb(0.9, 0.55, 0.45, CREAM, 0, 2.25, 1.15));
    p.push(k::vb(0.85, 1.05, 0.9, WOOD, 0, 2.78, 0.95));

    // Head, cheeks, muzzle and nose.
    p.push(k::vb(1.35, 1.18, 1.3, WOOD, 0, 3.48, 1.3));
    p += k::pair(0.32, 0.4, 0.35, CREAM_LIGHT, 0.68, 3.35, 1.45);
    p.push(k::vb(0.85, 0.65, 0.62, CREAM, 0, 3.28, 2.02));
    p.push(k::vb(0.42, 0.32, 0.22, INK, 0, 3.36, 2.34));
    p += k::eyes(0.42, 3.68, 1.98, 0.34, INK, hx(0xF6C65A));

    // Ears, antlers and leaves.
    p += k::pair(0.34, 0.72, 0.28, WOOD_DARK, 0.72, 4.16, 1.12);
    p += k::pair(0.22, 1.05, 0.22, ANTLER, 0.45, 4.52, 1.28);
    p += k::pair(0.2, 0.72, 0.2, ANTLER, 0.72, 5.12, 1.28);
    p += k::pair(0.55, 0.2, 0.2, ANTLER, 1.0, 4.82, 1.28);
    p += k::pair(0.32, 0.28, 0.32, LEAF, 0.72, 5.6, 1.28);
    p.push(k::vg(0.24, 0.24, 0.24, LEAF_LIGHT, 0.45, 5.15, 1.28));

    join(p).named("brindille")
}
