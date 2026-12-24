// Moussarbre — Esprit-arbre de la clairière cachée (Écho légendaire, budget 1100/1500 tris).
// Voxel rebuild: ancient rooted trunk with a carved face, glowing teal spirit core,
// branch arms, layered moss canopy, hanging vines and gold blossoms.
import "voxel_kit" as k;

const TITLE = "Écho · Moussarbre";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const TRUNK = hx(0x705C48);
const TRUNK_LIGHT = hx(0x947C5E);
const TRUNK_DARK = hx(0x4E3E30);
const MOSS = hx(0x70B068);
const LEAF = hx(0x8CC878);
const LEAF_LIGHT = hx(0xB4E894);
const LEAF_DARK = hx(0x4C8450);
const TEAL = hx(0x78E6C8);
const TEAL_LIGHT = hx(0xC4FAEC);
const GOLD = hx(0xF8D890);
const INK = hx(0x2A2018);

fn build() {
    let p = [];

    // Spreading roots: four large buttresses and two footholds.
    p.push(k::vb(1.1, 1.0, 1.5, TRUNK_DARK, 0.95, 0.5, 1.05));
    p.push(k::vb(1.1, 1.0, 1.5, TRUNK_DARK, -0.95, 0.5, 1.05));
    p.push(k::vb(1.5, 0.92, 1.0, TRUNK_DARK, 1.15, 0.46, -0.78));
    p.push(k::vb(1.5, 0.92, 1.0, TRUNK_DARK, -1.15, 0.46, -0.78));
    p.push(k::vb(0.62, 0.62, 0.78, TRUNK, 1.62, 0.31, 1.32));
    p.push(k::vb(0.62, 0.62, 0.78, TRUNK, -1.62, 0.31, 1.32));

    // Stepped trunk.
    p.push(k::vb(2.75, 1.85, 2.55, TRUNK, 0, 1.42, 0));
    p.push(k::vb(2.35, 1.65, 2.18, TRUNK, 0, 3.08, 0));
    p.push(k::vb(1.95, 1.35, 1.85, TRUNK_LIGHT, 0, 4.42, -0.04));
    p.push(k::vb(2.5, 0.34, 2.32, TRUNK_DARK, 0, 0.38, 0));

    // Carved face: dark hollow, brows, teal eyes, mouth, cheek knots and moss beard.
    p.push(k::vb(1.62, 0.92, 0.22, INK, 0, 3.38, 1.12));
    p += k::pair(0.76, 0.24, 0.3, TRUNK_DARK, 0.58, 3.84, 1.16);
    p += k::eyes(0.5, 3.52, 1.22, 0.38, hx(0x243E36), TEAL);
    p += k::vpair(0.14, 0.14, 0.16, TEAL_LIGHT, 0.43, 3.62, 1.32);
    p.push(k::vb(0.66, 0.24, 0.24, hx(0x1E2E28), 0, 3.02, 1.2));
    p += k::pair(0.4, 0.36, 0.34, TRUNK_LIGHT, 0.98, 3.14, 1.08);
    p.push(k::vb(0.62, 0.42, 0.4, MOSS, -0.42, 2.92, 1.16));
    p.push(k::vb(0.56, 0.38, 0.38, MOSS, 0.38, 2.86, 1.14));
    p.push(k::vb(0.44, 0.46, 0.34, LEAF_DARK, 0, 2.62, 1.14));

    // Glowing spirit core set in the chest.
    p.push(k::vb(0.82, 0.82, 0.2, TRUNK_DARK, 0, 2.22, 1.16));
    p.push(k::vg(0.54, 0.54, 0.22, TEAL, 0, 2.22, 1.22));
    p.push(k::vg(0.28, 0.28, 0.24, TEAL_LIGHT, 0, 2.22, 1.28));

    // Branch arms with twig fingers and leaf clusters.
    p += k::pair(0.86, 0.86, 0.86, TRUNK, 1.62, 4.08, 0.12);
    p += k::pair(0.7, 1.45, 0.7, TRUNK_LIGHT, 2.18, 3.38, 0.2);
    p += k::pair(0.58, 1.15, 0.58, TRUNK, 2.62, 2.42, 0.38);
    p += k::pair(0.34, 0.78, 0.34, TRUNK_DARK, 2.94, 1.74, 0.52);
    p += k::pair(0.34, 0.68, 0.34, TRUNK_DARK, 2.72, 1.68, 0.88);
    p += k::pair(0.34, 0.62, 0.34, TRUNK_DARK, 2.62, 1.72, 0.12);
    p += k::pair(0.72, 0.5, 0.72, MOSS, 2.22, 4.36, 0.18);
    p += k::pair(0.6, 0.42, 0.6, LEAF, 2.68, 4.62, 0.12);
    p += k::pair(0.68, 0.42, 0.56, LEAF_LIGHT, 2.72, 1.18, 0.56);

    // Layered canopy: five broad tiers plus side clumps.
    p.push(k::vb(4.4, 0.8, 4.2, LEAF_DARK, 0, 5.18, -0.1));
    p.push(k::vb(4.0, 0.82, 3.8, MOSS, 0, 5.88, -0.1));
    p.push(k::vb(3.3, 0.8, 3.15, LEAF, 0, 6.56, -0.1));
    p.push(k::vb(2.55, 0.74, 2.45, LEAF, 0, 7.18, -0.1));
    p.push(k::vb(1.65, 0.66, 1.6, LEAF_LIGHT, 0, 7.72, -0.1));
    p += k::pair(0.9, 0.7, 1.1, MOSS, 1.78, 5.56, 0.65);
    p += k::pair(0.8, 0.65, 1.0, LEAF, 1.48, 6.38, -0.86);
    p += k::pair(0.7, 0.58, 0.8, LEAF_LIGHT, 1.52, 7.06, 0.42);
    p.push(k::vb(1.0, 0.62, 0.96, LEAF, -0.66, 7.82, -0.92));
    p.push(k::vb(0.86, 0.56, 0.86, LEAF_LIGHT, 0.72, 8.06, 0.42));

    // Moss patches on the trunk.
    p += k::pair(0.3, 0.85, 0.9, MOSS, 1.24, 4.48, 0.28);
    p += k::pair(0.34, 0.62, 0.78, MOSS, 1.18, 2.02, -0.32);
    p.push(k::vb(1.28, 0.34, 0.3, MOSS, 0, 4.02, -1.02));
    p.push(k::vb(0.9, 0.28, 0.28, LEAF_DARK, 0, 5.02, 1.0));

    // Hanging vines under the canopy.
    p += k::pair(0.26, 1.35, 0.26, LEAF_DARK, 1.86, 4.9, 1.24);
    p += k::pair(0.22, 1.0, 0.22, MOSS, 1.52, 4.7, -1.26);
    p += k::pair(0.2, 0.78, 0.2, LEAF, 2.02, 5.86, -0.82);
    p += k::vpair(0.26, 0.3, 0.26, TEAL, 1.86, 4.16, 1.24);

    // Gold blossoms and spirit dew on the crown.
    p.push(k::vb(0.7, 0.46, 0.7, GOLD, 0, 8.26, -0.1));
    p.push(k::vg(0.42, 0.44, 0.42, TEAL_LIGHT, 0, 8.68, -0.1));
    p += k::vpair(0.36, 0.36, 0.36, GOLD, 0.9, 6.62, 0.86);
    p += k::vpair(0.28, 0.3, 0.28, TEAL, 0.64, 5.42, 1.56);
    p.push(k::vg(0.34, 0.34, 0.34, GOLD, -0.86, 7.36, -0.72));
    p.push(k::vg(0.28, 0.28, 0.28, TEAL_LIGHT, 0.96, 7.26, 0.2));

    // Extra root knots and bark ridges.
    p.push(k::vb(0.36, 0.72, 0.32, TRUNK_LIGHT, -0.94, 2.0, 1.02));
    p.push(k::vb(0.34, 0.62, 0.3, TRUNK_DARK, 0.92, 1.34, 1.04));
    p.push(k::vb(0.36, 0.5, 0.32, TRUNK, -0.78, 4.14, 0.98));

    join(p).named("moussarbre")
}
