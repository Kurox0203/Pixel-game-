// BLOCK EXPRESS — Wagon Maison (voxel, GeoMeshy Rhai).
// Cozy home car: bed, nightstand, table with lamp, rug, armchair, shelf and plants.

import "_wagon_lib" as lib;

const TITLE = "BLOCK EXPRESS wagon Maison (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [5.8, 7.5], width: [6.8, 8.2] };

fn build() {
    let primary = hx(0xA68058);
    let secondary = hx(0xD47A5C);
    let accent = hx(0xF0C46E);
    let wood = hx(0x9C7652);
    let woodDark = hx(0x5E4532);
    let woodLight = hx(0xC59A6A);
    let cream = hx(0xF6ECD2);
    let coral = hx(0xE0866C);
    let rug = hx(0xC87058);
    let leaf = hx(0x68A868);
    let leafLight = hx(0x9AD08A);
    let lamp = hx(0xFFE08A);
    let soil = hx(0x5C4230);

    let p = lib::wg_shell(primary, secondary, accent);
    let y = 1.9;

    // Bed in the rear-left corner
    p.push(box(2.3, 0.45, 3.4, woodDark).move(-1.55, y + 0.22, -4.0));
    p.push(box(2.1, 0.3, 3.2, cream).move(-1.55, y + 0.6, -4.0));
    p.push(box(2.2, 1.15, 0.22, wood).move(-1.55, y + 0.8, -5.72));
    p.push(box(0.28, 1.3, 0.28, woodDark).move(-2.62, y + 0.85, -5.7));
    p.push(box(0.28, 1.3, 0.28, woodDark).move(-0.48, y + 0.85, -5.7));
    p.push(box(1.65, 0.2, 0.62, cream).move(-1.55, y + 0.85, -5.25));
    p.push(box(1.95, 0.17, 1.55, coral).move(-1.55, y + 0.84, -3.55));
    p.push(box(1.95, 0.1, 0.3, accent).move(-1.55, y + 0.93, -2.8));
    // bedside chest with lamp
    p.push(box(0.95, 1.0, 0.95, wood).move(-0.15, y + 0.5, -5.2));
    p.push(box(0.55, 0.5, 0.55, cream).move(-0.15, y + 1.22, -5.2));
    p.push(box(0.34, 0.34, 0.34, lamp).move(-0.15, y + 1.28, -5.2));

    // Table and lamp on the right side
    p.push(box(1.6, 0.18, 2.2, woodLight).move(1.65, y + 1.05, -3.7));
    for sz in [-4.4, -3.0] {
        p.push(box(1.3, 1.0, 0.22, woodDark).move(1.65, y + 0.52, sz));
    }
    p.push(box(0.46, 0.62, 0.46, accent).move(1.65, y + 1.45, -3.7));
    p.push(box(0.62, 0.18, 0.62, cream).move(1.65, y + 1.82, -3.7));
    p.push(box(0.34, 0.34, 0.34, lamp).move(1.65, y + 1.6, -3.7));
    // cup on the table
    p.push(box(0.3, 0.24, 0.3, cream).move(1.2, y + 1.26, -3.1));

    // Coral rug in the middle
    p.push(box(2.6, 0.07, 3.6, rug).move(0.2, y + 0.04, 2.4));
    p.push(box(2.0, 0.09, 3.0, coral).move(0.2, y + 0.06, 2.4));
    p.push(box(1.2, 0.11, 2.2, accent).move(0.2, y + 0.08, 2.4));

    // Armchair near the front
    p.push(box(1.6, 0.5, 1.5, coral).move(2.05, y + 0.3, 3.8));
    p.push(box(1.6, 1.2, 0.35, coral).move(2.05, y + 0.95, 4.5));
    p.push(box(0.3, 0.85, 1.5, rug).move(1.32, y + 0.72, 3.8));
    p.push(box(1.6, 0.85, 0.3, rug).move(2.05, y + 0.72, 3.15));

    // Shelf on the left wall near the front
    p.push(box(0.5, 2.4, 2.2, woodDark).move(-2.85, y + 1.2, 3.3));
    p.push(box(0.58, 0.12, 2.25, wood).move(-2.78, y + 1.0, 3.3));
    p.push(box(0.58, 0.12, 2.25, wood).move(-2.78, y + 1.85, 3.3));
    p.push(box(0.15, 0.46, 0.5, accent).move(-2.6, y + 1.26, 2.8));
    p.push(box(0.15, 0.4, 0.42, coral).move(-2.6, y + 2.1, 3.55));
    // Potted plant near the doorway
    p.push(box(0.8, 0.75, 0.8, woodDark).move(-2.15, y + 0.4, 1.9));
    p.push(box(0.22, 1.25, 0.22, leaf).move(-2.15, y + 1.4, 1.9));
    p.push(box(0.8, 0.3, 0.35, leafLight).move(-2.15, y + 1.75, 1.9));
    p.push(box(0.36, 0.36, 0.36, lamp).move(-2.15, y + 1.98, 1.9));

    // Hooked lantern at the centre
    p.push(box(0.14, 0.6, 0.14, hx(0x1E222B)).move(0.2, 4.65, 2.0));
    p.push(box(0.68, 0.52, 0.68, hx(0x3A3F4A)).move(0.2, 4.3, 2.0));
    p.push(box(0.44, 0.4, 0.44, lamp).move(0.2, 4.28, 2.0));

    join(p).named("wagon_maison")
}
