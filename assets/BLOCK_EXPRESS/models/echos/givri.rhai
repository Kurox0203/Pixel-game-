// Givri — Oiseau de glace du Royaume glacé (Écho commun, budget 300/450 tris).
// Voxel rebuild: plump frost bird, stepped spread wings, gold beak, ice crest and tail fan.
import "voxel_kit" as k;

const TITLE = "Écho · Givri";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const ICE = hx(0xC4E2F6);
const ICE_MID = hx(0x78B2E4);
const ICE_DARK = hx(0x345480);
const WHITE = hx(0xE8F6FF);
const ICE_LIGHT = hx(0xDAF0FC);
const BEAK = hx(0xFAD278);
const BEAK_DARK = hx(0xD6A04A);
const INK = hx(0x243850);
const GLOW = hx(0xA8F4F8);

fn build() {
    let p = [];

    // Plump body, pale chest and darker back.
    p.push(k::vb(1.5, 1.32, 1.95, ICE, 0, 1.72, 0));
    p.push(k::vb(1.12, 0.92, 1.15, WHITE, 0, 1.64, 0.62));
    p.push(k::vb(1.3, 0.42, 1.5, ICE_MID, 0, 2.25, -0.18));
    p.push(k::vb(0.95, 0.3, 0.95, ICE_MID, 0, 1.18, -0.15));

    // Head and stepped ice crest.
    p.push(k::vb(1.24, 1.1, 1.16, ICE, 0, 2.86, 0.55));
    p.push(k::vb(0.92, 0.38, 0.85, WHITE, 0, 2.44, 1.12));
    p.push(k::vb(0.44, 0.55, 0.42, ICE_MID, 0, 3.58, 0.42));
    p.push(k::vb(0.3, 0.42, 0.34, GLOW, 0, 3.98, 0.3));
    p.push(k::vb(0.28, 0.34, 0.34, ICE_MID, 0.34, 3.48, 0.18));

    // Beak and eyes.
    p.push(k::vb(0.46, 0.3, 0.58, BEAK, 0, 2.82, 1.4));
    p.push(k::vb(0.34, 0.16, 0.4, BEAK_DARK, 0, 2.62, 1.34));
    p += k::eyes(0.42, 3.06, 1.14, 0.3, INK, hx(0xF6D46A));

    // Spread wings: three stepped feather blocks per side.
    p += k::pair(0.36, 1.15, 1.35, ICE_MID, 0.98, 2.12, -0.1);
    p += k::pair(0.3, 0.92, 1.1, ICE_LIGHT, 1.32, 2.3, -0.22);
    p += k::pair(0.24, 0.62, 0.82, WHITE, 1.6, 2.52, -0.34);
    p += k::pair(0.14, 0.34, 0.55, GLOW, 1.82, 2.68, -0.44);

    // Tail fan: three stepped feathers.
    p.push(k::vb(0.85, 0.5, 0.75, ICE_MID, 0, 1.62, -1.24));
    p.push(k::vb(0.62, 0.36, 0.68, ICE, 0, 1.7, -1.72));
    p.push(k::vb(0.42, 0.26, 0.58, WHITE, 0, 1.85, -2.12));

    // Legs and feet.
    p += k::pair(0.32, 1.05, 0.32, ICE_DARK, 0.38, 0.56, 0.1);
    p += k::pair(0.42, 0.16, 0.56, hx(0x284060), 0.38, 0.08, 0.26);

    // Frost belly spots.
    p.push(k::vb(0.3, 0.2, 0.3, ICE_LIGHT, -0.22, 1.42, 1.08));
    p.push(k::vb(0.24, 0.18, 0.24, ICE_LIGHT, 0.26, 1.82, 1.1));

    join(p).named("givri")
}
