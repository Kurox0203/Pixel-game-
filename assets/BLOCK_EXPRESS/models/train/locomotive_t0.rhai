// BLOCK EXPRESS — Locomotive T0 "Vapeur de Bois" (voxel, GeoMeshy Rhai).
// Classic steam locomotive rebuilt from boxes: octagonal boiler with brass
// bands, full cab with windows, stepped chimney, domes, headlamp, cowcatcher,
// voxel drive wheels and coupling rods. 1 unit = 1 stud, base at y = 0.

const TITLE = "BLOCK EXPRESS locomotive T0 (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [8.5, 11.0], width: [6.8, 8.8], depth: [13.4, 14.8] };

fn blk(w, h, d, c, x, y, z) {
    box(w, h, d, c).move(x, y, z)
}

fn build() {
    let p = [];
    let body = hx(0x3A485E);
    let bodyDark = hx(0x2A3446);
    let bodyLight = hx(0x4E5E78);
    let accent = hx(0xC48E4A);
    let brass = hx(0xE6B45C);
    let dark = hx(0x1E222B);
    let steel = hx(0x4E5460);
    let steelLight = hx(0x8A94A4);
    let glass = hx(0x74C4DC);
    let cream = hx(0xF6ECD2);
    let lamp = hx(0xFFE08A);
    let red = hx(0xB84A3A);
    let wood = hx(0x9C7652);

    // --- chassis, buffers and running gear -----------------------------------
    p.push(blk(6.2, 0.75, 12.8, dark, 0, 1.35, 0));
    p.push(blk(6.8, 0.28, 13.0, steel, 0, 1.84, 0));
    p.push(blk(7.2, 0.8, 0.5, dark, 0, 2.2, 6.38));
    p.push(blk(7.2, 0.8, 0.5, dark, 0, 2.2, -6.38));
    p.push(blk(6.6, 0.22, 0.3, accent, 0, 2.48, 6.58));
    p.push(blk(6.6, 0.22, 0.3, accent, 0, 2.48, -6.58));
    p.push(blk(0.9, 0.55, 0.7, steel, 0, 1.25, 6.85));
    p.push(blk(0.9, 0.55, 0.7, steel, 0, 1.25, -6.85));

    // drive wheels (3 axles per side) and pilot wheels (2 per side)
    for wz in [-3.6, -0.8, 2.0] {
        for sx in [-1, 1] {
            p.push(blk(0.42, 2.25, 2.25, dark, sx * 3.28, 1.2, wz));
            p.push(blk(0.46, 1.45, 1.45, accent, sx * 3.36, 1.2, wz));
            p.push(blk(0.5, 0.62, 0.62, dark, sx * 3.42, 1.2, wz));
        }
        p.push(blk(6.7, 0.26, 0.3, steel, 0, 1.2, wz));
    }
    for wz in [4.15, 5.45] {
        for sx in [-1, 1] {
            p.push(blk(0.36, 1.35, 1.35, dark, sx * 3.1, 0.72, wz));
            p.push(blk(0.42, 0.72, 0.72, accent, sx * 3.6, 0.72, wz));
        }
    }
    // coupling and connecting rods
    for sx in [-1, 1] {
        p.push(blk(0.2, 0.28, 7.0, steelLight, sx * 3.68, 0.86, -0.9));
        p.push(blk(0.28, 0.5, 0.55, brass, sx * 3.7, 1.15, 2.0));
        p.push(blk(0.24, 0.34, 2.4, steelLight, sx * 3.68, 1.45, 3.4));
    }
    // foot boards and support brackets
    for sx in [-1, 1] {
        p.push(blk(1.15, 0.22, 6.6, wood, sx * 2.92, 2.72, 1.7));
        p.push(blk(1.22, 0.12, 6.7, accent, sx * 3.1, 2.58, 1.7));
        for bz in [-1.2, 1.7, 4.6] {
            p.push(blk(0.3, 0.6, 0.22, dark, sx * 2.55, 2.4, bz));
        }
        // cab steps
        p.push(blk(0.9, 0.18, 0.9, steel, sx * 3.7, 1.1, -4.9));
        p.push(blk(0.9, 0.18, 0.9, steel, sx * 3.7, 1.75, -4.9));
    }

    // --- boiler: octagonal voxel barrel + brass bands ------------------------
    p.push(blk(4.4, 4.0, 7.8, body, 0, 5.3, 1.7));
    p.push(blk(3.5, 0.55, 7.8, bodyLight, 0, 7.48, 1.7));
    p.push(blk(3.3, 0.55, 7.8, bodyDark, 0, 3.08, 1.7));
    for sx in [-1, 1] {
        p.push(blk(0.55, 1.15, 7.8, bodyLight, sx * 2.1, 6.85, 1.7));
        p.push(blk(0.55, 1.05, 7.8, bodyDark, sx * 2.12, 4.15, 1.7));
        // boiler handrails and stanchions
        p.push(blk(0.14, 5.4, 0.14, steelLight, sx * 2.72, 5.5, 1.7));
        for hz in [-0.8, 1.2, 3.2, 5.0] {
            p.push(blk(0.16, 0.62, 0.16, steelLight, sx * 2.6, 5.5, hz));
        }
    }
    // brass barrel bands
    for bz in [-1.45, 0.55, 2.75] {
        p.push(blk(4.55, 4.15, 0.42, accent, 0, 5.3, bz));
        p.push(blk(3.65, 0.18, 0.55, brass, 0, 7.52, bz));
        p.push(blk(3.45, 0.16, 0.55, brass, 0, 3.08, bz));
    }
    // rivet accents along the sides
    for sx in [-1, 1] {
        for rz in [-2.2, -0.5, 1.5, 3.5, 5.0] {
            p.push(blk(0.1, 0.44, 0.44, brass, sx * 2.42, 5.55, rz));
        }
    }

    // --- smokebox, front door and headlamp -----------------------------------
    p.push(blk(4.9, 4.45, 0.95, dark, 0, 5.25, 5.6));
    p.push(blk(5.06, 0.34, 1.1, steel, 0, 7.3, 5.6));
    p.push(blk(5.06, 0.34, 1.1, steel, 0, 3.2, 5.6));
    p.push(blk(2.7, 2.7, 0.22, bodyDark, 0, 5.25, 6.13));
    p.push(blk(1.9, 1.9, 0.18, steel, 0, 5.25, 6.26));
    p.push(blk(0.9, 0.9, 0.22, accent, 0, 5.25, 6.38));
    p.push(blk(0.3, 0.7, 0.2, dark, 0, 5.25, 6.5));
    p.push(blk(0.26, 0.26, 0.3, cream, -0.7, 6.1, 6.42));
    p.push(blk(0.26, 0.26, 0.3, cream, 0.7, 6.1, 6.42));
    // headlamp on a bracket above the smokebox
    p.push(blk(0.6, 0.45, 0.85, dark, 0, 7.62, 5.45));
    p.push(blk(1.5, 1.35, 0.85, dark, 0, 8.35, 5.5));
    p.push(blk(1.62, 0.22, 0.95, accent, 0, 9.1, 5.5));
    p.push(blk(1.0, 0.95, 0.16, lamp, 0, 8.35, 5.99));
    p.push(blk(0.68, 0.68, 0.1, cream, 0, 8.35, 6.09));

    // --- chimney, steam dome, sand dome, whistle -----------------------------
    p.push(blk(1.8, 0.65, 1.8, dark, 0, 7.72, 4.15));
    p.push(blk(1.3, 1.7, 1.3, dark, 0, 8.72, 4.15));
    p.push(blk(1.52, 0.38, 1.52, accent, 0, 9.38, 4.15));
    p.push(blk(2.05, 0.5, 2.05, dark, 0, 9.83, 4.15));
    p.push(blk(1.55, 0.28, 1.55, steel, 0, 10.12, 4.15));
    p.push(blk(1.0, 0.16, 1.0, dark, 0, 10.28, 4.15));

    p.push(blk(2.0, 0.55, 2.0, bodyDark, 0, 7.95, 1.35));
    p.push(blk(1.5, 1.15, 1.65, brass, 0, 8.62, 1.35));
    p.push(blk(1.05, 0.38, 1.15, accent, 0, 9.24, 1.35));
    p.push(blk(0.66, 0.24, 0.7, cream, 0, 9.46, 1.35));

    p.push(blk(1.5, 0.42, 1.5, bodyDark, 0, 7.8, -0.55));
    p.push(blk(1.05, 0.7, 1.1, accent, 0, 8.28, -0.55));
    p.push(blk(0.7, 0.22, 0.75, brass, 0, 8.68, -0.55));

    p.push(blk(0.34, 0.8, 0.34, brass, 0.85, 8.05, -1.8));
    p.push(blk(0.52, 0.22, 0.52, accent, 0.85, 8.5, -1.8));
    p.push(blk(0.26, 0.6, 0.26, brass, -0.85, 7.95, -1.8));
    p.push(blk(0.42, 0.18, 0.42, accent, -0.85, 8.3, -1.8));

    // --- cab -----------------------------------------------------------------
    p.push(blk(6.8, 0.35, 4.3, steel, 0, 3.18, -4.55));
    p.push(blk(6.6, 4.65, 0.42, body, 0, 5.55, -6.35));
    for sx in [-1, 1] {
        p.push(blk(0.45, 4.65, 4.0, body, sx * 3.2, 5.55, -4.55));
        // side window frame + glass
        p.push(blk(0.18, 2.0, 2.55, dark, sx * 3.44, 6.35, -4.75));
        p.push(blk(0.12, 1.6, 2.15, glass, sx * 3.52, 6.35, -4.75));
        // window mullion and lower panel stripe
        p.push(blk(0.16, 1.66, 0.18, cream, sx * 3.58, 6.35, -4.75));
        p.push(blk(0.1, 0.34, 3.0, accent, sx * 3.45, 4.55, -4.55));
        p.push(blk(0.1, 0.28, 3.2, bodyDark, sx * 3.45, 7.72, -4.55));
        // cab doorway outline and grab rail
        p.push(blk(0.15, 2.75, 0.28, accent, sx * 3.46, 5.38, -2.82));
        p.push(blk(0.14, 1.85, 0.14, steelLight, sx * 3.63, 5.75, -2.55));
    }
    // cab front wall around the boiler with two windows
    p.push(blk(6.6, 1.25, 0.42, body, 0, 4.02, -2.82));
    p.push(blk(6.6, 0.85, 0.42, body, 0, 7.45, -2.82));
    for sx in [-1, 1] {
        p.push(blk(1.15, 2.2, 0.42, body, sx * 2.6, 5.5, -2.82));
        p.push(blk(1.35, 1.45, 0.16, dark, sx * 1.75, 6.25, -2.56));
        p.push(blk(1.05, 1.15, 0.1, glass, sx * 1.75, 6.25, -2.46));
    }
    // rear cab window and lamp
    p.push(blk(2.2, 1.7, 0.18, dark, 0, 6.35, -6.6));
    p.push(blk(1.82, 1.32, 0.1, glass, 0, 6.35, -6.7));
    p.push(blk(0.34, 0.34, 0.2, lamp, 0, 7.8, -6.62));
    // cab roof layers
    p.push(blk(7.25, 0.4, 4.9, dark, 0, 8.02, -4.55));
    p.push(blk(6.7, 0.34, 4.3, bodyDark, 0, 8.35, -4.55));
    p.push(blk(5.2, 0.32, 3.7, body, 0, 8.66, -4.55));
    p.push(blk(3.2, 0.3, 3.2, accent, 0, 8.95, -4.55));
    for sz in [-5.9, -3.2] {
        p.push(blk(0.8, 0.3, 0.8, steel, 0, 9.2, sz));
    }
    // roof lamps and brass horn
    p.push(blk(0.55, 0.42, 0.55, lamp, -1.3, 8.55, -6.0));
    p.push(blk(0.55, 0.42, 0.55, lamp, 1.3, 8.55, -6.0));
    p.push(blk(0.36, 0.36, 0.9, brass, 0, 9.25, -3.1));

    // --- cowcatcher and front buffers ---------------------------------------
    for step in 0..4 {
        let w = 6.4 - step * 1.35;
        p.push(blk(w, 0.42, 0.72, steel, 0, 0.78 + step * 0.44, 6.72 - step * 0.12));
    }
    for sx in [-1, 1] {
        p.push(blk(0.18, 1.75, 0.22, steelLight, sx * 2.35, 1.15, 6.92));
        p.push(blk(0.18, 1.35, 0.22, dark, sx * 1.45, 1.0, 6.72));
        p.push(blk(0.18, 0.95, 0.22, steelLight, sx * 0.55, 0.85, 6.52));
        // buffers
        p.push(blk(0.75, 0.75, 0.55, steel, sx * 2.35, 2.25, 6.78));
        p.push(blk(0.5, 0.5, 0.18, accent, sx * 2.35, 2.25, 7.14));
    }
    // front number plate and red marker lights
    p.push(blk(1.8, 0.72, 0.16, cream, 0, 2.72, 6.56));
    p.push(blk(0.32, 0.32, 0.2, red, -2.6, 2.95, 6.6));
    p.push(blk(0.32, 0.32, 0.2, red, 2.6, 2.95, 6.6));

    // --- firebox glow under the cab and coal bunker hint ---------------------
    p.push(blk(2.6, 0.9, 0.35, accent, 0, 2.05, -6.58));
    p.push(blk(1.4, 0.5, 0.16, lamp, 0, 1.95, -6.78));
    p.push(blk(6.4, 0.7, 0.5, bodyDark, 0, 3.0, -6.85));

    join(p).named("locomotive_t0")
}
