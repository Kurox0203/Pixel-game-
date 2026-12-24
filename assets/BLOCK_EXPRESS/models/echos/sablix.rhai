// Sablix — Lézard des dunes du Désert de cristal (Écho commun, budget 300/450 tris).
// Voxel rebuild: low sandy lizard, cream jaw, stepped tail, glowing amber crest spikes.
import "voxel_kit" as k;

const TITLE = "Écho · Sablix";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const SAND = hx(0xE2C48A);
const SAND_DARK = hx(0xC48C54);
const SAND_LIGHT = hx(0xF6E4B8);
const CREAM = hx(0xF8EED2);
const INK = hx(0x3C2C1C);
const AMBER = hx(0xF6C65A);
const AMBER_DARK = hx(0xD68C3C);

fn build() {
    let p = [];

    // Low body and cream underbelly.
    p.push(k::vb(1.5, 0.82, 2.65, SAND, 0, 1.02, -0.15));
    p.push(k::vb(1.2, 0.36, 2.05, CREAM, 0, 0.62, 0.0));
    // Back plates.
    p.push(k::vb(1.05, 0.22, 0.75, SAND_LIGHT, 0, 1.48, 0.55));
    p.push(k::vb(1.25, 0.2, 0.7, SAND_DARK, 0, 1.46, -0.15));
    p.push(k::vb(0.95, 0.2, 0.65, SAND_LIGHT, 0, 1.44, -0.85));

    // Splayed legs with warm toes.
    p += k::pair(0.95, 0.5, 0.5, SAND_DARK, 0.95, 0.5, -0.86);
    p += k::pair(0.95, 0.5, 0.5, SAND_DARK, 0.95, 0.5, 0.72);
    p.push(k::vb(0.36, 0.22, 0.92, SAND_LIGHT, 1.08, 0.11, -0.86));
    p.push(k::vb(0.36, 0.22, 0.92, SAND_LIGHT, -1.08, 0.11, -0.86));
    p.push(k::vb(0.36, 0.22, 0.92, SAND_LIGHT, 1.08, 0.11, 0.72));
    p.push(k::vb(0.36, 0.22, 0.92, SAND_LIGHT, -1.08, 0.11, 0.72));

    // Head, cream jaw, nostrils.
    p.push(k::vb(1.28, 0.88, 1.3, SAND, 0, 1.42, 1.38));
    p.push(k::vb(0.98, 0.34, 0.98, CREAM, 0, 1.02, 1.52));
    p += k::pair(0.16, 0.14, 0.12, INK, 0.34, 1.58, 2.04);
    p += k::eyes(0.43, 1.68, 1.96, 0.3, INK, AMBER);

    // Stepped tail and tip.
    p.push(k::vb(0.95, 0.58, 0.95, SAND, 0, 1.02, -1.95));
    p.push(k::vb(0.68, 0.44, 0.82, SAND_DARK, 0, 0.95, -2.62));
    p.push(k::vb(0.42, 0.32, 0.7, AMBER_DARK, 0, 0.9, -3.22));
    p.push(k::vg(0.3, 0.26, 0.38, AMBER, 0, 0.92, -3.62));

    // Amber crest spikes down the back.
    p.push(k::vg(0.24, 0.5, 0.5, AMBER, 0, 1.76, 0.82));
    p.push(k::vg(0.22, 0.46, 0.42, AMBER, 0, 1.74, 0.1));
    p.push(k::vg(0.22, 0.4, 0.42, AMBER, 0, 1.7, -0.62));
    p.push(k::vg(0.22, 0.36, 0.38, AMBER, 0, 1.56, -1.25));
    // Warm side stripes.
    p += k::pair(0.12, 0.22, 1.7, AMBER_DARK, 0.76, 1.14, -0.05);

    join(p).named("sablix")
}
