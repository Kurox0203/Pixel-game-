// Sporrin — Champignon à pattes de la Forêt de Sylve (Écho commun, budget 300/450 tris).
// Voxel rebuild: stepped mushroom cap with cream spots, cream body, orange haunches,
// little smiling snout, stubby paws and a leaf collar.
import "voxel_kit" as k;

const TITLE = "Écho · Sporrin";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const CREAM = hx(0xE8D6BC);
const CREAM_DARK = hx(0xC9B496);
const CREAM_LIGHT = hx(0xF8ECD8);
const ORANGE = hx(0xEB8C48);
const ORANGE_DARK = hx(0xC96C30);
const ORANGE_LIGHT = hx(0xFFB26A);
const SPOT = hx(0xFFECD2);
const INK = hx(0x463024);
const SPROUT = hx(0x7CC462);

fn build() {
    let p = [];

    // Body, belly and chest.
    p.push(k::vb(2.0, 1.3, 2.6, CREAM, 0, 1.55, -0.1));
    p.push(k::vb(1.7, 0.55, 2.2, CREAM_DARK, 0, 1.05, 0.0));
    p.push(k::vb(1.5, 0.9, 1.9, CREAM_LIGHT, 0, 1.7, 0.45));
    // Orange haunches and four paws.
    p += k::pair(0.95, 0.95, 1.15, ORANGE, 0.95, 1.35, 0.55);
    p += k::fourLegs(0.72, 0.85, 0.52, 0.9, 0.55, CREAM_DARK, 0.0, 0.1);
    // Little tail.
    p.push(k::vb(0.62, 0.62, 0.75, ORANGE, 0, 1.6, -1.78));

    // Head, cheeks, snout and smile.
    p.push(k::vb(1.65, 1.35, 1.35, CREAM, 0, 2.55, 1.35));
    p += k::pair(0.5, 0.55, 0.42, CREAM_LIGHT, 0.95, 2.45, 1.5);
    p.push(k::vb(0.95, 0.62, 0.55, ORANGE, 0, 2.38, 2.2));
    p.push(k::vb(0.52, 0.36, 0.18, INK, 0, 2.52, 2.5));
    p.push(k::vb(0.62, 0.14, 0.16, CREAM_DARK, 0, 2.08, 2.44));
    p += k::eyes(0.5, 2.82, 2.03, 0.34, INK, ORANGE_LIGHT);

    // Ears / cap stem and leaf collar.
    p.push(k::vb(1.1, 0.55, 0.8, ORANGE_DARK, 0, 3.22, 0.9));
    p += k::pair(0.6, 0.26, 0.85, SPROUT, 0.62, 2.02, 0.96);

    // Giant mushroom cap: stepped voxel rings.
    p.push(k::vb(3.7, 0.42, 3.5, ORANGE_DARK, 0, 3.48, 0.55));
    p.push(k::vb(3.35, 0.55, 3.2, ORANGE, 0, 3.9, 0.55));
    p.push(k::vb(2.75, 0.55, 2.65, ORANGE, 0, 4.38, 0.55));
    p.push(k::vb(2.05, 0.5, 1.95, ORANGE_LIGHT, 0, 4.86, 0.55));
    p.push(k::vb(1.25, 0.42, 1.2, ORANGE_LIGHT, 0, 5.28, 0.55));
    p.push(k::vb(3.4, 0.18, 3.25, ORANGE_LIGHT, 0, 3.68, 0.55));
    p.push(k::vb(2.9, 0.18, 2.75, CREAM_DARK, 0, 3.25, 0.55));

    // Cream spots on top and sides.
    let spots = [
        [0.9, 0.24, 0.9, -0.95, 4.68, 1.25],
        [0.8, 0.24, 0.85, 0.85, 4.68, 0.1],
        [0.65, 0.22, 0.7, 0.15, 5.02, -0.6],
        [0.6, 0.24, 0.62, 1.4, 4.1, 1.0]
    ];
    for s in spots {
        p.push(k::vb(s[0], s[1], s[2], SPOT, s[3], s[4], s[5]));
    }
    // Tiny gold dew-drop under the cap front.
    p.push(k::vg(0.28, 0.28, 0.28, hx(0xF2C14E), 1.18, 3.3, 1.72));

    join(p).named("sporrin")
}
