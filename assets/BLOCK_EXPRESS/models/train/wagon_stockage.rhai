// BLOCK EXPRESS — Wagon Stockage (voxel, GeoMeshy Rhai).
// Cargo car: shelves on both walls, stacked crates, barrels, sacks and lanterns.

import "_wagon_lib" as lib;

const TITLE = "BLOCK EXPRESS wagon Stockage (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.8, 7.5], width: [7.0, 8.6], depth: [13.4, 14.6] };

fn build() {
    let primary = hx(0x8C7860);
    let secondary = hx(0x968268);
    let accent = hx(0xC8AA6E);
    let wood = hx(0x9C7652);
    let woodDark = hx(0x5E4532);
    let woodLight = hx(0xC59A6A);
    let steel = hx(0x6C7480);
    let dark = hx(0x2E323C);
    let cream = hx(0xE8D8B8);
    let lamp = hx(0xFFE08A);
    let y = 1.9;

    let p = lib::wg_shell(primary, secondary, accent);

    // Big crate stack at the rear
    p.push(box(2.1, 1.7, 2.1, woodLight).move(-1.6, y + 0.85, -4.5));
    p.push(box(2.2, 0.2, 2.2, accent).move(-1.6, y + 0.5, -4.5));
    p.push(box(2.2, 0.2, 2.2, accent).move(-1.6, y + 1.25, -4.5));
    p.push(box(1.5, 1.3, 1.5, wood).move(-1.5, y + 2.35, -4.6));
    p.push(box(1.6, 0.18, 1.6, steel).move(-1.5, y + 2.35, -4.6));
    p.push(box(1.8, 1.4, 1.8, woodLight).move(1.6, y + 0.7, -4.7));
    p.push(box(1.9, 0.18, 1.9, accent).move(1.6, y + 0.7, -4.7));

    // Left shelving unit with crates
    p.push(box(0.55, 2.8, 4.4, woodDark).move(-2.85, y + 1.4, 0.6));
    for sy in [0.5, 1.35, 2.2] {
        p.push(box(0.64, 0.14, 4.45, wood).move(-2.78, y + sy, 0.6));
        p.push(box(0.7, 0.52, 1.0, woodLight).move(-2.42, y + sy + 0.35, -0.85));
        p.push(box(0.7, 0.52, 0.8, accent).move(-2.42, y + sy + 0.35, 0.75));
    }
    p.push(box(0.72, 0.5, 0.9, secondary).move(-2.4, y + 2.72, 1.65));

    // Right shelving unit with crates and jars
    p.push(box(0.55, 2.8, 4.0, woodDark).move(2.85, y + 1.4, 1.0));
    for sy in [0.5, 1.35, 2.2] {
        p.push(box(0.64, 0.14, 4.05, wood).move(2.78, y + sy, 1.0));
        p.push(box(0.68, 0.5, 0.9, accent).move(2.42, y + sy + 0.34, 0.2));
        p.push(box(0.68, 0.5, 0.8, woodLight).move(2.42, y + sy + 0.34, 1.8));
    }

    // Barrels in the centre
    for bz in [-1.7, -0.1] {
        p.push(box(1.15, 1.35, 1.15, wood).move(1.15, y + 0.68, bz));
        p.push(box(1.25, 0.2, 1.25, steel).move(1.15, y + 0.42, bz));
        p.push(box(1.25, 0.2, 1.25, steel).move(1.15, y + 0.94, bz));
        p.push(box(0.9, 0.14, 0.9, woodDark).move(1.15, y + 1.4, bz));
    }

    // Sacks and small crate on the left-front
    p.push(box(1.0, 0.65, 1.3, cream).move(-1.9, y + 0.34, 4.4));
    p.push(box(0.75, 0.55, 1.0, cream).move(-1.85, y + 0.95, 4.4));
    p.push(box(1.2, 0.9, 1.2, woodLight).move(1.7, y + 0.46, 4.3));
    p.push(box(1.3, 0.18, 1.3, accent).move(1.7, y + 0.82, 4.3));
    p.push(box(0.9, 0.55, 0.9, secondary).move(1.7, y + 1.22, 4.3));

    // Cargo crane and chains in the middle
    p.push(box(0.32, 2.7, 0.32, steel).move(-0.4, y + 1.35, 2.2));
    p.push(box(2.6, 0.3, 0.32, steel).move(0.85, y + 2.65, 2.2));
    p.push(box(0.14, 1.3, 0.14, dark).move(1.9, y + 1.9, 2.2));
    p.push(box(0.55, 0.42, 0.55, accent).move(1.9, y + 1.18, 2.2));

    // Hanging lamps
    for lz in [-2.2, 2.6] {
        p.push(box(0.14, 0.55, 0.14, dark).move(0.2, 4.7, lz));
        p.push(box(0.62, 0.46, 0.62, dark).move(0.2, 4.36, lz));
        p.push(box(0.4, 0.36, 0.4, lamp).move(0.2, 4.34, lz));
    }

    join(p).named("wagon_stockage")
}
