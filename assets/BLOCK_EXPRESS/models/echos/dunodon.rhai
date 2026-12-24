// Dunodon — Tortue-dune du Désert de cristal (Écho épique, budget 750/1000 tris).
// Voxel rebuild: heavy domed shell with plates and rim, tall stepped crystal ridge,
// long neck and sturdy sand-colored legs.
import "voxel_kit" as k;

const TITLE = "Écho · Dunodon";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const OLIVE = hx(0x949460);
const OLIVE_DARK = hx(0x70744A);
const SHELL = hx(0x80784E);
const SHELL_MID = hx(0xA4A068);
const SHELL_LIGHT = hx(0xC4BC80);
const SAND = hx(0xE0C488);
const CREAM = hx(0xF0E0B8);
const CRYSTAL = hx(0xF6CE82);
const CRYSTAL_LIGHT = hx(0xFFE8A8);
const EYE = hx(0x78C478);
const INK = hx(0x3A3222);

fn build() {
    let p = [];

    // Sturdy legs with pale claws.
    p += k::fourLegs(0.96, 1.0, 0.66, 0.92, 0.7, OLIVE, 0.0, 0.0);
    p += k::fourLegs(0.96, 1.0, 0.84, 0.24, 0.86, SAND, 0.0, 0.0);

    // Body and cream belly.
    p.push(k::vb(2.35, 1.02, 3.0, OLIVE, 0, 1.32, 0));
    p.push(k::vb(1.9, 0.46, 2.35, CREAM, 0, 0.98, 0.16));

    // Stepped tail.
    p.push(k::vb(0.72, 0.55, 0.8, OLIVE, 0, 1.0, -1.72));
    p.push(k::vb(0.52, 0.4, 0.66, OLIVE_DARK, 0, 0.9, -2.28));
    p.push(k::vb(0.34, 0.28, 0.5, SAND, 0, 0.82, -2.72));

    // Neck, head, beak, nostrils, brows, cheeks and eyes.
    p.push(k::vb(1.02, 1.02, 1.05, OLIVE, 0, 2.02, 1.46));
    p.push(k::vb(1.48, 1.2, 1.36, OLIVE, 0, 2.42, 2.02));
    p.push(k::vb(0.9, 0.42, 0.64, CREAM, 0, 2.08, 2.66));
    p += k::pair(0.16, 0.14, 0.12, INK, 0.32, 2.2, 2.98);
    p += k::pair(0.46, 0.22, 0.42, SAND, 0.52, 2.88, 2.12);
    p += k::eyes(0.48, 2.6, 2.68, 0.34, INK, EYE);
    p += k::pair(0.36, 0.42, 0.4, SAND, 0.84, 2.36, 2.16);

    // Shell dome: four stepped tiers.
    p.push(k::vb(2.9, 0.5, 3.4, SHELL, 0, 2.12, -0.1));
    p.push(k::vb(2.62, 0.52, 3.08, SHELL_MID, 0, 2.58, -0.1));
    p.push(k::vb(2.22, 0.48, 2.68, SHELL, 0, 3.04, -0.1));
    p.push(k::vb(1.56, 0.42, 1.92, SHELL_LIGHT, 0, 3.46, -0.1));

    // Shell plates and rim trim.
    p += k::pair(0.22, 0.48, 1.1, SHELL_LIGHT, 1.38, 2.48, 0.1);
    p += k::pair(0.72, 0.4, 0.34, SHELL_LIGHT, 0.52, 2.36, 1.52);
    p.push(k::vb(0.86, 0.44, 0.34, SHELL_LIGHT, 0, 2.62, 1.38));
    p.push(k::vb(0.86, 0.4, 0.34, SHELL_MID, 0, 2.58, -1.6));
    p += k::pair(0.28, 0.24, 3.24, SHELL_LIGHT, 1.42, 1.92, -0.1);
    p += k::pair(0.28, 0.24, 3.24, SHELL_LIGHT, 1.42, 1.92, -0.1);

    // Crystal ridge: five gold crystals with glowing tips.
    p.push(k::vb(0.62, 1.35, 0.62, CRYSTAL, 0, 4.08, -0.1));
    p.push(k::vg(0.4, 0.5, 0.4, CRYSTAL_LIGHT, 0, 5.0, -0.1));
    p += k::pair(0.46, 1.05, 0.48, CRYSTAL, 0.66, 3.88, 0.34);
    p += k::vpair(0.3, 0.38, 0.32, CRYSTAL_LIGHT, 0.66, 4.58, 0.34);
    p.push(k::vb(0.44, 0.95, 0.46, CRYSTAL, 0, 3.8, -0.86));
    p.push(k::vg(0.3, 0.34, 0.3, CRYSTAL_LIGHT, 0, 4.42, -0.86));
    p.push(k::vb(0.4, 0.85, 0.42, CRYSTAL, 0, 3.72, 0.76));
    p.push(k::vg(0.26, 0.3, 0.28, CRYSTAL_LIGHT, 0, 4.28, 0.76));
    p += k::pair(0.3, 0.62, 0.32, CRYSTAL, 1.2, 3.42, -0.82);

    // Sand dusting and belly scales.
    p.push(k::vb(0.66, 0.3, 0.62, SAND, -0.86, 3.34, 0.5));
    p.push(k::vb(0.58, 0.28, 0.58, SAND, 0.82, 3.3, -0.78));
    p.push(k::vb(0.52, 0.26, 0.52, SAND, 0.16, 3.76, 0.36));
    p += k::pair(0.42, 0.2, 0.42, SAND, 0.64, 1.22, 1.02);

    join(p).named("dunodon")
}
