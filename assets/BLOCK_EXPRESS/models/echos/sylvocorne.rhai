// Sylvocorne — Grand cerf végétal de la Forêt (Écho épique, budget 750/1000 tris).
// Voxel rebuild: tall green stag, branching wooden antlers carrying leaves and glows,
// layered leaf ruff, gold hooves and forehead gem.
import "voxel_kit" as k;

const TITLE = "Écho · Sylvocorne";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const GREEN = hx(0x5C9668);
const GREEN_LIGHT = hx(0x90C478);
const GREEN_DARK = hx(0x3E6E4C);
const CREAM = hx(0xE8E0C0);
const WOOD = hx(0xBE9C6A);
const WOOD_DARK = hx(0x8E6E46);
const LEAF = hx(0x8CD06C);
const LEAF_LIGHT = hx(0xB8E88C);
const GOLD = hx(0xF6CE70);
const INK = hx(0x243828);

fn build() {
    let p = [];

    // Body, cream belly, pale chest, leaf spots on the back.
    p.push(k::vb(1.8, 1.35, 2.8, GREEN, 0, 2.02, -0.1));
    p.push(k::vb(1.35, 0.56, 2.05, CREAM, 0, 1.62, 0.2));
    p.push(k::vb(1.2, 0.82, 0.6, GREEN_LIGHT, 0, 2.1, 1.08));
    p.push(k::vb(0.6, 0.18, 0.62, GREEN_LIGHT, -0.45, 2.74, 0.55));
    p.push(k::vb(0.56, 0.18, 0.58, LEAF, 0.38, 2.74, -0.15));
    p.push(k::vb(0.5, 0.18, 0.54, GREEN_LIGHT, -0.2, 2.74, -0.85));

    // Four long legs with gold hooves and knee tufts.
    p += k::fourLegs(0.64, 0.94, 0.44, 1.45, 0.48, GREEN, 0.25, 0.0);
    p += k::fourLegs(0.64, 0.94, 0.56, 0.28, 0.6, GOLD, 0.0, 0.0);
    p += k::pair(0.56, 0.4, 0.56, LEAF, 0.64, 1.62, 0.72);

    // Layered leaf tail.
    p.push(k::vb(0.7, 0.7, 0.85, GREEN_DARK, 0, 2.05, -1.62));
    p.push(k::vb(0.8, 0.7, 0.8, LEAF, 0, 2.25, -2.18));
    p.push(k::vb(0.56, 0.56, 0.7, LEAF_LIGHT, 0, 2.5, -2.68));
    p.push(k::vb(0.38, 0.5, 0.4, LEAF, 0.3, 2.72, -2.55));
    p.push(k::vb(0.32, 0.44, 0.38, LEAF, -0.28, 2.68, -2.58));

    // Neck, head, muzzle, nose, cheeks, eyes.
    p.push(k::vb(0.95, 1.2, 0.96, GREEN, 0, 3.02, 0.96));
    p.push(k::vb(1.46, 1.25, 1.34, GREEN, 0, 3.66, 1.38));
    p.push(k::vb(0.9, 0.64, 0.66, CREAM, 0, 3.42, 2.12));
    p.push(k::vb(0.42, 0.3, 0.22, INK, 0, 3.5, 2.48));
    p += k::pair(0.4, 0.48, 0.42, GREEN_LIGHT, 0.76, 3.46, 1.56);
    p += k::eyes(0.46, 3.86, 2.08, 0.36, INK, GOLD);
    p += k::vpair(0.1, 0.1, 0.12, LEAF_LIGHT, 0.41, 3.94, 2.18);

    // Ears and branching antlers.
    p += k::pair(0.36, 0.78, 0.3, GREEN_DARK, 0.78, 4.36, 1.18);
    p += k::pair(0.28, 1.35, 0.28, WOOD, 0.48, 4.95, 1.17);
    p += k::pair(0.24, 1.0, 0.24, WOOD, 0.78, 5.78, 1.12);
    p += k::pair(0.72, 0.24, 0.24, WOOD, 1.12, 5.35, 1.12);
    p += k::pair(0.22, 0.72, 0.22, WOOD, 1.46, 5.78, 1.12);
    p += k::pair(0.22, 0.58, 0.22, WOOD_DARK, 0.36, 5.62, 1.12);

    // Leaves and glows growing from the antlers.
    p += k::pair(0.46, 0.32, 0.42, LEAF, 0.78, 6.38, 1.12);
    p += k::pair(0.42, 0.3, 0.38, LEAF_LIGHT, 1.46, 6.26, 1.12);
    p += k::pair(0.36, 0.28, 0.34, LEAF, 1.15, 5.18, 1.38);
    p += k::vpair(0.24, 0.24, 0.24, LEAF_LIGHT, 0.48, 6.15, 1.12);

    // Layered leaf ruff around the neck.
    p += k::pair(0.7, 0.42, 0.56, LEAF, 0.66, 3.18, 1.16);
    p += k::pair(0.55, 0.42, 0.48, LEAF_LIGHT, 0.42, 2.92, 1.32);
    p += k::pair(0.5, 0.42, 0.44, GREEN_DARK, 0.86, 3.0, 0.72);
    p += k::pair(0.34, 0.3, 0.34, LEAF, 0.48, 3.48, 1.32);

    // Shoulder leaves, flank vine and forehead gem.
    p += k::pair(0.46, 0.55, 0.9, LEAF, 1.04, 2.56, 0.4);
    p += k::pair(0.22, 0.22, 1.2, WOOD_DARK, 0.94, 2.24, -0.2);
    p.push(k::vg(0.34, 0.34, 0.24, GOLD, 0, 4.28, 1.98));

    join(p).named("sylvocorne")
}
