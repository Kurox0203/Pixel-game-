// BLOCK EXPRESS — Wagon Jardin (voxel, GeoMeshy Rhai).
// Garden car: raised planters, crops, a potted tree, trellis, bench and watering can.

import "_wagon_lib" as lib;

const TITLE = "BLOCK EXPRESS wagon Jardin (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.8, 7.5], width: [7.0, 8.6], depth: [13.4, 14.6] };

fn build() {
    let primary = hx(0x788254);
    let secondary = hx(0x789660);
    let accent = hx(0xB4D278);
    let wood = hx(0x9C7652);
    let woodDark = hx(0x5E4532);
    let woodLight = hx(0xC59A6A);
    let soil = hx(0x5C4230);
    let soilLight = hx(0x76583C);
    let leaf = hx(0x5E9E58);
    let leafLight = hx(0x98D07C);
    let leafDark = hx(0x3E7448);
    let gold = hx(0xF0D070);
    let lamp = hx(0xFFE08A);
    let y = 1.9;

    let p = lib::wg_shell(primary, secondary, accent);

    // Two raised planters at the rear
    for bz in [-4.6, -2.0] {
        p.push(box(3.6, 0.7, 1.9, woodDark).move(-0.9, y + 0.35, bz));
        p.push(box(3.3, 0.16, 1.6, soil).move(-0.9, y + 0.74, bz));
        p.push(box(3.7, 0.16, 2.0, accent).move(-0.9, y + 0.56, bz));
        // two crops per planter
        for cx in [-1.9, 0.1] {
            p.push(box(0.2, 0.8, 0.2, leafDark).move(cx, y + 1.2, bz));
            p.push(box(0.72, 0.32, 0.5, leaf).move(cx, y + 1.56, bz));
            let bloom = if cx < -1 { gold } else { leafLight };
            p.push(box(0.42, 0.34, 0.42, bloom).move(cx, y + 1.84, bz));
        }
    }

    // Third planter on the right with glowing blooms
    p.push(box(2.1, 0.7, 4.0, woodDark).move(2.0, y + 0.35, 0.2));
    p.push(box(1.8, 0.16, 3.7, soilLight).move(2.0, y + 0.74, 0.2));
    for cz in [-1.2, 1.4] {
        p.push(box(0.22, 0.95, 0.22, leafDark).move(2.0, y + 1.28, cz));
        p.push(box(0.7, 0.36, 0.7, leaf).move(2.0, y + 1.74, cz));
        p.push(box(0.42, 0.42, 0.42, lamp).move(2.0, y + 2.06, cz));
    }

    // Potted tree in the rear-left corner
    p.push(box(1.35, 1.05, 1.35, woodLight).move(-2.1, y + 0.52, -4.9));
    p.push(box(1.1, 0.18, 1.1, soil).move(-2.1, y + 1.06, -4.9));
    p.push(box(0.45, 2.0, 0.45, woodDark).move(-2.1, y + 2.0, -4.9));
    p.push(box(1.8, 0.7, 1.5, leafDark).move(-2.1, y + 2.9, -4.9));
    p.push(box(2.2, 0.65, 1.8, leaf).move(-2.1, y + 3.4, -4.9));
    p.push(box(0.34, 0.34, 0.34, gold).move(-1.6, y + 3.6, -4.5));

    // Trellis on the left wall with climbing vines
    p.push(box(0.2, 2.4, 3.2, wood).move(-2.86, y + 1.45, 0.8));
    p.push(box(0.26, 0.16, 3.2, woodLight).move(-2.78, y + 1.9, 0.8));
    for vz in [0.0, 1.5] {
        p.push(box(0.32, 0.75, 0.5, leaf).move(-2.66, y + 2.35, vz));
        p.push(box(0.28, 0.42, 0.42, leafLight).move(-2.58, y + 1.55, vz + 0.2));
    }

    // Garden bench in the middle-left
    p.push(box(1.9, 0.18, 0.75, woodLight).move(-0.9, y + 0.68, 2.2));
    p.push(box(1.9, 0.7, 0.16, wood).move(-0.9, y + 1.05, 2.58));
    p.push(box(0.24, 0.65, 0.65, woodDark).move(-1.65, y + 0.34, 2.2));
    p.push(box(0.24, 0.65, 0.65, woodDark).move(-0.15, y + 0.34, 2.2));

    // Watering can, seed sacks and crate in the front
    p.push(box(1.0, 0.8, 1.0, secondary).move(1.7, y + 0.42, 3.9));
    p.push(box(0.24, 0.7, 0.24, accent).move(2.3, y + 0.95, 3.9));
    p.push(box(0.7, 0.18, 0.24, accent).move(1.1, y + 0.9, 3.9));
    p.push(box(1.25, 0.72, 1.15, woodLight).move(-1.6, y + 0.38, 4.6));
    p.push(box(1.35, 0.16, 1.25, accent).move(-1.6, y + 0.7, 4.6));

    // Hanging lanterns under the roof
    for lz in [-2.2, 2.2] {
        p.push(box(0.5, 0.42, 0.5, hx(0x2E323C)).move(0.95, 4.4, lz));
        p.push(box(0.32, 0.32, 0.32, lamp).move(0.95, 4.38, lz));
    }

    join(p).named("wagon_jardin")
}
