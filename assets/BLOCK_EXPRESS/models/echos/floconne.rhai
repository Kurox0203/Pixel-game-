// Floconne — Petit renne de neige du Royaume glacé (Écho commun, budget 300/450 tris).
// Voxel rebuild: fluffy white reindeer with ice-blue belly, snow crest, crystal antlers.
import "voxel_kit" as k;

const TITLE = "Écho · Floconne";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const SNOW = hx(0xECF4FC);
const ICE = hx(0xA8D6F0);
const ICE_LIGHT = hx(0xD0EEF8);
const ICE_DARK = hx(0x6FA8D6);
const HOOF = hx(0x406898);
const INK = hx(0x243C5C);
const GLOW = hx(0x9CF2F6);

fn build() {
    let p = [];

    // Fluffy body, ice belly and snow humps.
    p.push(k::vb(1.65, 1.28, 2.35, SNOW, 0, 1.92, 0));
    p.push(k::vb(1.3, 0.52, 1.9, ICE, 0, 1.52, 0.1));
    p.push(k::vb(1.4, 0.35, 1.1, ICE_LIGHT, 0, 2.62, -0.25));
    p.push(k::vb(0.9, 0.36, 0.7, hx(0xFFFFFF), 0, 2.92, -0.35));
    p.push(k::vb(0.75, 0.32, 0.65, ICE, 0.38, 2.63, 0.5));

    // Four legs with dark hooves.
    p += k::fourLegs(0.58, 0.78, 0.44, 1.05, 0.46, ICE_LIGHT, 0.25, 0.0);
    p += k::fourLegs(0.58, 0.78, 0.52, 0.25, 0.54, HOOF, 0.0, 0.0);

    // Fluffy tail.
    p.push(k::vb(0.72, 0.72, 0.72, SNOW, 0, 2.02, -1.42));
    p.push(k::vb(0.46, 0.46, 0.46, ICE_LIGHT, 0, 2.28, -1.74));

    // Neck and chest fluff.
    p.push(k::vb(0.9, 1.02, 0.9, SNOW, 0, 2.82, 0.92));
    p.push(k::vb(0.72, 0.5, 0.42, ICE_LIGHT, 0, 2.52, 1.28));

    // Head, muzzle, nose, cheeks.
    p.push(k::vb(1.28, 1.12, 1.25, SNOW, 0, 3.48, 1.3));
    p.push(k::vb(0.82, 0.62, 0.62, ICE_LIGHT, 0, 3.28, 2.0));
    p.push(k::vb(0.38, 0.3, 0.2, INK, 0, 3.36, 2.34));
    p += k::pair(0.34, 0.42, 0.42, ICE_LIGHT, 0.7, 3.32, 1.42);
    p += k::eyes(0.42, 3.68, 1.94, 0.32, INK, hx(0x7CD8F0));

    // Ears and small antlers with frost tips.
    p += k::pair(0.32, 0.62, 0.28, ICE_DARK, 0.72, 4.16, 1.1);
    p += k::pair(0.2, 0.85, 0.2, ICE_LIGHT, 0.45, 4.55, 1.25);
    p += k::pair(0.18, 0.55, 0.18, ICE_LIGHT, 0.68, 5.0, 1.25);
    p += k::pair(0.42, 0.18, 0.18, ICE_LIGHT, 0.9, 4.78, 1.25);
    p += k::vpair(0.26, 0.26, 0.26, GLOW, 0.68, 5.35, 1.25);

    // Snow crest between the antlers.
    p.push(k::vb(0.48, 0.34, 0.5, hx(0xFFFFFF), 0, 4.15, 1.42));

    join(p).named("floconne")
}
