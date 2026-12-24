// Cristou — Scarabée pousseur de bille de verre du Désert (Écho commun, budget 300/450 tris).
// Voxel rebuild: stepped teal shell with gold ridge, six legs, antennae and a big glass orb.
import "voxel_kit" as k;

const TITLE = "Écho · Cristou";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const TEAL = hx(0x48A8A8);
const TEAL_LIGHT = hx(0x96E6E6);
const TEAL_DARK = hx(0x327C84);
const SHELL = hx(0x3A8C92);
const GOLD = hx(0xF6D678);
const GLASS = hx(0xBEEFF4);
const GLASS_LIGHT = hx(0xF2FFFF);
const WHITE = hx(0xFFFFFF);
const INK = hx(0x223840);

fn build() {
    let p = [];

    // Big glass ball pushed in front with bright facets.
    p.push(k::vb(1.22, 1.22, 1.22, GLASS, 0, 1.36, 2.26));
    p.push(k::vb(0.62, 0.62, 0.62, GLASS_LIGHT, -0.22, 1.62, 2.62));
    p.push(k::vb(0.34, 0.34, 0.34, WHITE, -0.34, 1.76, 2.84));
    p.push(k::vb(0.46, 0.46, 0.46, TEAL_LIGHT, 0.36, 1.08, 2.48));

    // Underbody and cream-teal belly.
    p.push(k::vb(1.85, 0.95, 2.2, TEAL, 0, 1.22, -0.2));
    p.push(k::vb(1.42, 0.42, 1.72, TEAL_DARK, 0, 0.78, -0.16));

    // Stepped shell dome and gold ridge.
    p.push(k::vb(2.42, 0.5, 2.72, SHELL, 0, 1.76, -0.22));
    p.push(k::vb(2.12, 0.52, 2.4, TEAL, 0, 2.22, -0.22));
    p.push(k::vb(1.62, 0.44, 1.88, TEAL_LIGHT, 0, 2.66, -0.22));
    p.push(k::vb(0.24, 0.2, 2.35, TEAL_DARK, 0, 2.44, -0.22));
    p.push(k::vb(0.3, 0.22, 1.45, GOLD, 0, 2.86, -0.24));

    // Head, eyes, horn and mandibles.
    p.push(k::vb(1.22, 0.9, 1.02, TEAL_DARK, 0, 1.46, 1.06));
    p += k::eyes(0.38, 1.64, 1.58, 0.3, INK, GOLD);
    p.push(k::vb(0.38, 0.62, 0.38, GOLD, 0, 2.04, 1.3));
    p.push(k::vb(0.26, 0.42, 0.26, GOLD, 0, 2.5, 1.5));
    p += k::pair(0.32, 0.2, 0.42, TEAL_LIGHT, 0.34, 1.08, 1.68);

    // Antennae: two blocks per side.
    p += k::pair(0.16, 0.5, 0.16, TEAL_LIGHT, 0.62, 2.1, 1.28);
    p += k::pair(0.2, 0.2, 0.38, GOLD, 0.74, 2.38, 1.42);

    // Six legs and six feet.
    p += k::pair(0.36, 0.78, 0.38, TEAL_DARK, 1.06, 0.52, 0.46);
    p += k::pair(0.36, 0.78, 0.38, TEAL_DARK, 1.14, 0.52, -0.18);
    p += k::pair(0.36, 0.78, 0.38, TEAL_DARK, 1.06, 0.52, -0.82);
    p += k::pair(0.56, 0.22, 0.46, TEAL_LIGHT, 1.28, 0.11, 0.54);
    p += k::pair(0.56, 0.22, 0.46, TEAL_LIGHT, 1.36, 0.11, -0.18);
    p += k::pair(0.56, 0.22, 0.46, TEAL_LIGHT, 1.28, 0.11, -0.9);

    join(p).named("cristou")
}
