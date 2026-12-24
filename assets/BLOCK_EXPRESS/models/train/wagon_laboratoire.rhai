// BLOCK EXPRESS — Wagon Laboratoire (voxel, GeoMeshy Rhai).
// Research car: lab benches, glowing flasks, specimen tank, bottles and shelves.

import "_wagon_lib" as lib;

const TITLE = "BLOCK EXPRESS wagon Laboratoire (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.8, 7.5], width: [7.0, 8.6], depth: [13.4, 14.6] };

fn build() {
    let primary = hx(0x788296);
    let secondary = hx(0x6E8CA0);
    let accent = hx(0x8CC8D2);
    let steel = hx(0x9AA6B4);
    let dark = hx(0x2E323C);
    let cream = hx(0xE8EEF2);
    let teal = hx(0x78DCC6);
    let glow = hx(0x96F5E0);
    let violet = hx(0xB496E8);
    let lamp = hx(0xD8F4FF);
    let y = 1.9;

    let p = lib::wg_shell(primary, secondary, accent);

    // Left lab bench with glassware
    p.push(box(2.0, 0.22, 4.2, steel).move(-1.9, y + 1.1, -3.4));
    p.push(box(0.32, 1.1, 3.8, dark).move(-2.7, y + 0.55, -3.4));
    p.push(box(0.32, 1.1, 3.8, dark).move(-1.1, y + 0.55, -3.4));
    // glowing flasks and rack
    p.push(box(0.42, 0.7, 0.42, teal).move(-2.2, y + 1.55, -4.8));
    p.push(box(0.3, 0.95, 0.3, glow).move(-2.2, y + 1.48, -4.8));
    p.push(box(0.42, 0.55, 0.42, violet).move(-1.75, y + 1.45, -3.9));
    p.push(box(0.3, 0.8, 0.3, glow).move(-1.75, y + 1.38, -3.9));
    p.push(box(0.48, 0.45, 0.48, teal).move(-2.2, y + 1.42, -2.9));
    p.push(box(0.85, 0.16, 1.6, dark).move(-2.0, y + 1.28, -3.9));

    // Centre specimen tank
    p.push(box(2.0, 0.55, 2.0, dark).move(0.1, y + 0.28, -1.0));
    p.push(box(1.7, 2.3, 1.7, teal).move(0.1, y + 1.7, -1.0));
    p.push(box(1.35, 1.85, 1.35, glow).move(0.1, y + 1.65, -1.0));
    p.push(box(1.9, 0.32, 1.9, steel).move(0.1, y + 2.98, -1.0));
    p.push(box(0.5, 0.5, 0.5, violet).move(0.1, y + 2.6, -1.0));
    p.push(box(0.9, 0.5, 0.9, steel).move(0.1, y + 3.4, -1.0));

    // Right lab bench with microscope and samples
    p.push(box(1.9, 0.22, 7.4, steel).move(1.85, y + 1.05, -1.2));
    p.push(box(1.3, 1.05, 3.2, dark).move(1.85, y + 0.52, -3.2));
    p.push(box(1.3, 1.05, 3.2, dark).move(1.85, y + 0.52, 1.6));
    // microscope
    p.push(box(0.95, 0.25, 0.8, dark).move(1.75, y + 1.28, -3.6));
    p.push(box(0.4, 1.0, 0.4, accent).move(1.75, y + 1.85, -3.8));
    p.push(box(0.75, 0.25, 0.3, cream).move(1.75, y + 2.32, -3.6));
    p.push(box(0.3, 0.5, 0.3, violet).move(1.75, y + 2.0, -3.3));
    // racks and jars on right bench
    p.push(box(0.65, 0.72, 0.65, teal).move(1.8, y + 1.52, -1.7));
    p.push(box(0.5, 0.45, 0.5, glow).move(1.8, y + 1.5, -1.7));
    p.push(box(0.65, 0.62, 0.65, violet).move(2.0, y + 1.48, -0.7));
    p.push(box(0.85, 0.4, 1.2, cream).move(1.75, y + 1.36, 0.8));
    p.push(box(0.85, 0.4, 1.2, teal).move(1.75, y + 1.36, 2.1));

    // Rear cabinet and shelves
    p.push(box(3.0, 2.5, 0.75, dark).move(0, y + 1.25, -5.65));
    p.push(box(3.1, 0.22, 0.85, steel).move(0, y + 1.75, -5.6));
    p.push(box(3.1, 0.22, 0.85, steel).move(0, y + 0.8, -5.6));
    p.push(box(0.6, 0.8, 0.5, teal).move(-1.1, y + 1.2, -5.35));
    p.push(box(0.6, 0.8, 0.5, violet).move(-0.25, y + 1.2, -5.35));
    p.push(box(0.6, 0.8, 0.5, glow).move(0.6, y + 1.2, -5.35));
    p.push(box(0.6, 0.8, 0.5, accent).move(1.15, y + 2.15, -5.35));

    // Front desk with books and lamp
    p.push(box(2.2, 0.22, 1.8, steel).move(0.35, y + 0.95, 4.5));
    p.push(box(0.3, 0.95, 1.4, dark).move(-0.65, y + 0.47, 4.5));
    p.push(box(0.3, 0.95, 1.4, dark).move(1.35, y + 0.47, 4.5));
    p.push(box(0.9, 0.2, 1.1, accent).move(0.2, y + 1.16, 4.5));
    p.push(box(0.75, 0.16, 0.9, cream).move(0.2, y + 1.34, 4.5));
    p.push(box(0.5, 0.36, 0.5, dark).move(0.95, y + 1.4, 4.3));
    p.push(box(0.34, 0.32, 0.34, lamp).move(0.95, y + 1.42, 4.3));

    // Ceiling lamps with pipes
    p.push(box(5.6, 0.18, 0.22, steel).move(0, 4.74, 0.4));
    for lz in [-3.6, 0.4, 3.6] {
        p.push(box(0.14, 0.42, 0.14, dark).move(0, 4.5, lz));
        p.push(box(0.66, 0.4, 0.66, dark).move(0, 4.2, lz));
        p.push(box(0.42, 0.32, 0.42, lamp).move(0, 4.18, lz));
    }

    join(p).named("wagon_laboratoire")
}
