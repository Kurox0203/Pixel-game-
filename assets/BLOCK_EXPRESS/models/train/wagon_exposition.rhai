// BLOCK EXPRESS — Wagon Exposition (voxel, GeoMeshy Rhai).
// Gallery car: carpet, three echo pedestals with figures, banner, ropes and spotlights.

import "_wagon_lib" as lib;

const TITLE = "BLOCK EXPRESS wagon Exposition (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.8, 7.5], width: [7.0, 8.6], depth: [13.4, 14.6] };

fn build() {
    let primary = hx(0x8C7882);
    let secondary = hx(0x96788C);
    let accent = hx(0xDCBEA0);
    let cream = hx(0xF6ECD2);
    let dark = hx(0x2E323C);
    let steel = hx(0x7A8494);
    let gold = hx(0xF0C86A);
    let teal = hx(0x70C8B8);
    let coral = hx(0xE08874);
    let violet = hx(0xB49AE8);
    let carpet = hx(0x8A4A58);
    let lamp = hx(0xFFE08A);
    let y = 1.9;

    let p = lib::wg_shell(primary, secondary, accent);

    // Carpet with gold border
    p.push(box(4.4, 0.07, 9.0, carpet).move(0, y + 0.04, 0.2));
    p.push(box(3.6, 0.09, 8.2, secondary).move(0, y + 0.06, 0.2));
    p.push(box(2.6, 0.11, 7.2, carpet).move(0, y + 0.08, 0.2));

    // Three pedestals with echo figures
    for pz in [-4.0, 0.2, 4.2] {
        p.push(box(1.5, 0.8, 1.5, dark).move(-1.1, y + 0.4, pz));
        p.push(box(1.75, 0.2, 1.75, accent).move(-1.1, y + 0.88, pz));
        p.push(box(1.2, 0.34, 1.2, cream).move(-1.1, y + 1.12, pz));
    }
    // figure 1: round teal echo
    p.push(box(0.8, 0.7, 0.9, teal).move(-1.1, y + 1.62, -4.0));
    p.push(box(0.65, 0.55, 0.65, cream).move(-1.1, y + 2.2, -3.85));
    p.push(box(0.22, 0.4, 0.22, teal).move(-1.35, y + 2.58, -3.9));
    p.push(box(0.22, 0.4, 0.22, teal).move(-0.85, y + 2.58, -3.9));
    p.push(box(0.22, 0.2, 0.12, coral).move(-1.1, y + 2.32, -3.5));
    // figure 2: tall violet echo
    p.push(box(0.75, 1.0, 0.75, violet).move(-1.1, y + 1.78, 0.2));
    p.push(box(0.65, 0.55, 0.65, cream).move(-1.1, y + 2.5, 0.2));
    p.push(box(0.2, 0.5, 0.2, violet).move(-1.34, y + 2.92, 0.2));
    p.push(box(0.2, 0.5, 0.2, violet).move(-0.86, y + 2.92, 0.2));
    p.push(box(0.16, 0.16, 0.16, gold).move(-1.1, y + 3.0, 0.2));
    // figure 3: coral quadruped echo
    p.push(box(1.0, 0.65, 0.7, coral).move(-1.1, y + 1.6, 4.2));
    p.push(box(0.62, 0.55, 0.62, cream).move(-1.1, y + 2.15, 4.0));
    p.push(box(0.22, 0.48, 0.22, coral).move(-1.35, y + 2.55, 3.8));
    p.push(box(0.22, 0.48, 0.22, coral).move(-0.85, y + 2.55, 3.8));
    p.push(box(0.28, 0.28, 0.35, gold).move(-1.1, y + 2.18, 3.58));

    // Banner on the right wall
    p.push(box(0.16, 2.5, 3.6, dark).move(2.92, y + 1.85, 0.2));
    p.push(box(0.12, 2.1, 3.0, secondary).move(2.84, y + 1.85, 0.2));
    p.push(box(0.14, 0.9, 0.9, gold).move(2.78, y + 2.15, 0.2));
    p.push(box(0.14, 0.36, 2.2, accent).move(2.78, y + 1.6, 0.2));
    p.push(box(0.7, 0.15, 3.7, gold).move(2.85, y + 3.12, 0.2));

    // Velvet rope barrier and posts on the right-front
    for rz in [1.2, 4.4] {
        p.push(box(0.32, 1.15, 0.32, gold).move(2.15, y + 0.58, rz));
        p.push(box(0.48, 0.18, 0.48, gold).move(2.15, y + 0.1, rz));
    }
    p.push(box(0.14, 0.14, 3.2, coral).move(2.15, y + 0.98, 2.8));

    // Trophy case at the front-left
    p.push(box(1.8, 1.7, 1.3, dark).move(-1.65, y + 0.85, 4.8));
    p.push(box(1.55, 1.05, 0.14, hx(0x74C4DC)).move(-1.65, y + 1.12, 4.12));
    p.push(box(1.9, 0.2, 1.4, accent).move(-1.65, y + 1.78, 4.8));
    p.push(box(0.5, 0.75, 0.45, gold).move(-1.8, y + 1.15, 4.7));

    // Spotlights on the ceiling pointing at the pedestals
    for lz in [-4.0, 0.2, 4.2] {
        p.push(box(0.7, 0.36, 0.7, dark).move(-0.1, 4.5, lz));
        p.push(box(0.48, 0.28, 0.48, lamp).move(-0.1, 4.36, lz));
    }

    // Corner display plinth with ornate vase
    p.push(box(1.1, 1.3, 1.1, hx(0x5E4532)).move(2.0, y + 0.65, -4.6));
    p.push(box(0.65, 1.2, 0.65, violet).move(2.0, y + 1.75, -4.6));

    join(p).named("wagon_exposition")
}
