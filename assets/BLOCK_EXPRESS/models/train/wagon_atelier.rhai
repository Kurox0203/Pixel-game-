// BLOCK EXPRESS — Wagon Atelier (voxel, GeoMeshy Rhai).
// Workshop car: workbench, vise, tool board, anvil, crate, barrel and shelves.

import "_wagon_lib" as lib;

const TITLE = "BLOCK EXPRESS wagon Atelier (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.8, 7.5], width: [7.0, 8.6], depth: [13.4, 14.6] };

fn build() {
    let primary = hx(0x967054);
    let secondary = hx(0xBE7056);
    let accent = hx(0xE6B460);
    let wood = hx(0x9C7652);
    let woodDark = hx(0x5E4532);
    let woodLight = hx(0xC59A6A);
    let steel = hx(0x7A8494);
    let dark = hx(0x2E323C);
    let cream = hx(0xF6ECD2);
    let lamp = hx(0xFFE08A);
    let y = 1.9;

    let p = lib::wg_shell(primary, secondary, accent);

    // Workbench along the left wall
    p.push(box(2.0, 0.22, 4.0, wood).move(-1.9, y + 1.1, -3.6));
    p.push(box(0.28, 1.1, 3.6, woodDark).move(-2.75, y + 0.55, -3.6));
    p.push(box(0.28, 1.1, 3.6, woodDark).move(-1.05, y + 0.55, -3.6));
    p.push(box(1.7, 0.42, 0.8, steel).move(-1.9, y + 0.72, -3.0));
    // vise
    p.push(box(0.7, 0.36, 0.6, dark).move(-1.9, y + 1.4, -5.2));
    p.push(box(1.0, 0.2, 0.22, steel).move(-1.9, y + 1.62, -5.2));
    // tool board + hanging tools
    p.push(box(0.16, 1.7, 3.4, woodLight).move(-2.92, y + 2.0, -3.6));
    for tz in [-4.7, -4.0, -3.3, -2.5] {
        p.push(box(0.14, 0.9, 0.16, steel).move(-2.78, y + 2.0, tz));
        p.push(box(0.14, 0.26, 0.42, accent).move(-2.78, y + 2.5, tz));
    }

    // Anvil in the rear-right corner
    p.push(box(1.1, 0.55, 1.1, woodDark).move(1.85, y + 0.28, -4.8));
    p.push(box(0.55, 0.6, 0.55, steel).move(1.85, y + 0.85, -4.8));
    p.push(box(1.5, 0.34, 0.7, dark).move(1.85, y + 1.3, -4.8));
    p.push(box(0.5, 0.28, 0.4, steel).move(2.7, y + 1.3, -4.8));

    // Supply crate and barrel on the right
    p.push(box(1.5, 1.15, 1.5, woodLight).move(2.0, y + 0.58, -1.6));
    p.push(box(1.6, 0.18, 1.6, accent).move(2.0, y + 0.62, -1.6));
    p.push(box(1.6, 0.18, 1.6, accent).move(2.0, y + 1.0, -1.6));
    p.push(box(1.1, 1.25, 1.1, wood).move(2.15, y + 0.62, 0.8));
    p.push(box(1.2, 0.18, 1.2, steel).move(2.15, y + 0.45, 0.8));
    p.push(box(1.2, 0.18, 1.2, steel).move(2.15, y + 0.95, 0.8));

    // Stool in the middle
    p.push(box(0.8, 0.18, 0.8, accent).move(0.5, y + 0.75, -1.2));
    p.push(box(0.3, 0.72, 0.3, woodDark).move(0.5, y + 0.36, -1.2));

    // Shelf and toolbox on the front-left
    p.push(box(0.52, 2.2, 2.6, woodDark).move(-2.85, y + 1.1, 3.3));
    p.push(box(0.6, 0.14, 2.65, wood).move(-2.78, y + 1.1, 3.3));
    p.push(box(0.6, 0.14, 2.65, wood).move(-2.78, y + 1.95, 3.3));
    p.push(box(0.45, 0.55, 1.1, secondary).move(-2.55, y + 1.45, 3.2));
    p.push(box(0.48, 0.16, 0.4, accent).move(-2.52, y + 1.6, 3.2));

    // Front worktable with lantern and crate
    p.push(box(1.8, 0.2, 1.7, woodLight).move(1.65, y + 0.95, 3.7));
    p.push(box(0.28, 0.95, 1.3, woodDark).move(1.65, y + 0.47, 3.7));
    p.push(box(0.9, 0.65, 0.9, wood).move(1.65, y + 1.38, 3.7));
    p.push(box(0.52, 0.5, 0.52, dark).move(0.95, y + 1.32, 3.7));
    p.push(box(0.36, 0.38, 0.36, lamp).move(0.95, y + 1.34, 3.7));
    p.push(box(0.6, 0.5, 0.6, cream).move(1.65, y + 1.42, 2.8));

    // Hanging lamps
    p.push(box(0.14, 0.55, 0.14, dark).move(0.1, 4.7, 1.5));
    p.push(box(0.66, 0.46, 0.66, dark).move(0.1, 4.36, 1.5));
    p.push(box(0.42, 0.36, 0.42, lamp).move(0.1, 4.34, 1.5));

    join(p).named("wagon_atelier")
}
