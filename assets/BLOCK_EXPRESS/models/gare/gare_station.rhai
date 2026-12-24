// BLOCK EXPRESS — Gare centrale (voxel, GeoMeshy Rhai).
// Stone-and-wood platform with a cream/coral station hall, layered teal roof,
// clock, canopy, departure board, benches, lamps, planters, luggage and spawn pad.

const TITLE = "BLOCK EXPRESS gare centrale (voxel)";
const STYLE = "studio";
const EXPECT = #{ height: [11.5, 15.0], width: [35.0, 39.0], depth: [63.0, 67.0] };

fn blk(w, h, d, c, x, y, z) {
    box(w, h, d, c).move(x, y, z)
}

fn build() {
    let p = [];
    let stone = hx(0x8A8E98);
    let steel = hx(0x6A7280);
    let stoneDark = hx(0x5E626E);
    let stoneLight = hx(0xB2B6BE);
    let wood = hx(0xA88A64);
    let woodDark = hx(0x5E4532);
    let woodLight = hx(0xC6A478);
    let cream = hx(0xF6ECD2);
    let plaster = hx(0xEADCC2);
    let coral = hx(0xE86A4A);
    let coralDark = hx(0xB84A3A);
    let roof = hx(0x3E6068);
    let roofDark = hx(0x2A4650);
    let roofLight = hx(0x5E8890);
    let glass = hx(0x74C4DC);
    let dark = hx(0x2E323C);
    let lamp = hx(0xFFE08A);
    let gold = hx(0xE6B45C);
    let leaf = hx(0x68A868);
    let leafLight = hx(0x9AD08A);
    let soil = hx(0x5C4230);

    // ===================== platform ==========================================
    p.push(blk(36, 1.4, 64, stone, 0, 0.7, 0));
    p.push(blk(32, 0.18, 58, wood, 0, 1.49, 0));
    // coral platform edges
    p.push(blk(36.4, 0.24, 0.5, coral, 0, 1.46, 31.9));
    p.push(blk(36.4, 0.24, 0.5, coral, 0, 1.46, -31.9));
    p.push(blk(0.5, 0.24, 64, coral, 18.0, 1.46, 0));
    p.push(blk(0.5, 0.24, 64, coral, -18.0, 1.46, 0));
    // stone side bands and seams
    for sz in [-28, -20, -12, -4, 4, 12, 20, 28] {
        p.push(blk(36.15, 0.5, 0.28, stoneDark, 0, 0.72, sz));
    }
    for sx in [-15, -9, -3, 3, 9, 15] {
        p.push(blk(0.3, 0.95, 0.7, stoneLight, sx, 0.66, 32.1));
        p.push(blk(0.3, 0.95, 0.7, stoneLight, sx, 0.66, -32.1));
    }
    // front steps
    p.push(blk(14, 0.34, 1.0, stoneDark, 0, 0.17, 32.75));
    p.push(blk(12, 0.34, 0.8, stone, 0, 0.5, 32.45));
    p.push(blk(10, 0.34, 0.6, stoneLight, 0, 0.84, 32.15));
    // wood plank strips on the deck
    for z in [-24, -16, -8, 0, 8, 16, 24] {
        p.push(blk(30, 0.06, 0.3, woodLight, 0, 1.61, z));
    }

    // ===================== station hall ======================================
    // foundation and floor
    p.push(blk(20.4, 0.85, 14.4, stoneDark, 0, 2.12, -18.5));
    p.push(blk(20.0, 0.15, 14.0, wood, 0, 2.58, -18.5));

    // walls: cream upper panels, wood wainscot
    p.push(blk(20.0, 4.9, 0.45, plaster, 0, 6.35, -11.25));
    p.push(blk(20.0, 4.9, 0.45, plaster, 0, 6.35, -25.75));
    p.push(blk(0.45, 4.9, 14.0, plaster, -9.78, 6.35, -18.5));
    p.push(blk(0.45, 4.9, 14.0, plaster, 9.78, 6.35, -18.5));
    p.push(blk(20.2, 1.85, 0.55, woodDark, 0, 3.5, -11.25));
    p.push(blk(20.2, 1.85, 0.55, woodDark, 0, 3.5, -25.75));
    p.push(blk(0.55, 1.85, 14.1, woodDark, -9.78, 3.5, -18.5));
    p.push(blk(0.55, 1.85, 14.1, woodDark, 9.78, 3.5, -18.5));

    // timber frame: corner posts, beams, braces
    for sx in [-1, 1] {
        for sz in [-1, 1] {
            p.push(blk(0.75, 7.5, 0.75, woodDark, sx * 9.7, 6.0, -18.5 + sz * 6.9));
            p.push(blk(0.88, 0.32, 0.88, gold, sx * 9.7, 9.55, -18.5 + sz * 6.9));
        }
    }
    p.push(blk(20.2, 0.42, 0.62, woodDark, 0, 8.7, -11.22));
    p.push(blk(20.2, 0.42, 0.62, woodDark, 0, 8.7, -25.78));
    p.push(blk(0.62, 0.42, 14.1, woodDark, -9.76, 8.7, -18.5));
    p.push(blk(0.62, 0.42, 14.1, woodDark, 9.76, 8.7, -18.5));
    for bx in [-7.2, -4.4, 4.4, 7.2] {
        p.push(blk(0.32, 4.7, 0.58, woodDark, bx, 6.4, -11.18));
    }
    for bz in [-22.5, -14.5] {
        p.push(blk(0.58, 4.7, 0.32, woodDark, -9.7, 6.4, bz));
        p.push(blk(0.58, 4.7, 0.32, woodDark, 9.7, 6.4, bz));
    }
    // diagonal braces suggested with stepped beams
    for sx in [-1, 1] {
        p.push(blk(1.5, 0.34, 0.56, woodDark, sx * 8.5, 8.35, -11.18));
        p.push(blk(1.2, 0.34, 0.56, woodDark, sx * 8.9, 8.0, -11.18));
    }

    // double door, frame, steps and panels
    p.push(blk(3.1, 4.3, 0.3, coral, 0, 4.35, -11.02));
    p.push(blk(2.65, 3.9, 0.28, woodDark, 0, 4.25, -10.86));
    p.push(blk(0.16, 3.9, 0.34, gold, 0, 4.25, -10.7));
    for sx in [-1, 1] {
        p.push(blk(0.9, 1.3, 0.18, hx(0x4E3828), sx * 0.65, 5.25, -10.68));
        p.push(blk(0.9, 1.3, 0.18, hx(0x4E3828), sx * 0.65, 3.25, -10.68));
        p.push(blk(0.2, 0.42, 0.24, gold, sx * 0.32, 4.1, -10.62));
        // door lamps
        p.push(blk(0.45, 0.55, 0.35, lamp, sx * 2.15, 6.25, -10.85));
        p.push(blk(0.55, 0.18, 0.42, dark, sx * 2.15, 6.6, -10.85));
    }
    p.push(blk(4.4, 0.42, 0.5, woodDark, 0, 6.65, -10.85));
    p.push(blk(4.3, 0.3, 1.1, stone, 0, 2.35, -10.4));
    p.push(blk(4.9, 0.3, 0.8, stoneLight, 0, 2.68, -10.2));

    // front windows (two on each side of the door)
    for wx in [-7.2, -4.4, 4.4, 7.2] {
        p.push(blk(2.15, 2.55, 0.2, woodDark, wx, 6.1, -10.98));
        p.push(blk(1.75, 2.15, 0.14, glass, wx, 6.1, -10.86));
        p.push(blk(0.18, 2.15, 0.18, cream, wx, 6.1, -10.76));
        p.push(blk(1.75, 0.18, 0.18, cream, wx, 6.1, -10.76));
        p.push(blk(2.45, 0.25, 0.46, coral, wx, 4.72, -10.9));
    }
    // side windows (two per side)
    for sx in [-1, 1] {
        for wz in [-22.6, -14.4] {
            p.push(blk(0.2, 2.55, 2.15, woodDark, sx * 9.98, 6.1, wz));
            p.push(blk(0.14, 2.15, 1.75, glass, sx * 10.06, 6.1, wz));
            p.push(blk(0.18, 2.15, 0.18, cream, sx * 10.14, 6.1, wz));
            p.push(blk(0.18, 0.18, 1.75, cream, sx * 10.14, 6.1, wz));
            p.push(blk(0.46, 0.25, 2.45, coral, sx * 10.0, 4.72, wz));
        }
    }
    // rear windows (two)
    for wx in [-5.2, 5.2] {
        p.push(blk(2.2, 2.5, 0.2, woodDark, wx, 6.1, -25.98));
        p.push(blk(1.8, 2.1, 0.14, glass, wx, 6.1, -26.08));
    }

    // sign over the entrance
    p.push(blk(7.0, 1.35, 0.34, woodDark, 0, 7.95, -11.2));
    p.push(blk(6.2, 0.9, 0.16, coral, 0, 7.95, -11.0));
    p.push(blk(4.6, 0.18, 0.2, cream, 0, 7.95, -10.9));
    for tx in [-2.3, 2.3] {
        p.push(blk(0.3, 0.3, 0.22, gold, tx, 7.95, -10.86));
    }

    // roof: layered teal gable with cream fascia
    p.push(blk(22.0, 0.5, 16.0, roofDark, 0, 9.1, -18.5));
    p.push(blk(21.4, 0.34, 15.4, cream, 0, 9.42, -18.5));
    p.push(blk(19.0, 0.55, 15.0, roof, 0, 9.76, -18.5));
    p.push(blk(15.4, 0.55, 14.2, roof, 0, 10.3, -18.5));
    p.push(blk(11.4, 0.55, 13.4, roofLight, 0, 10.84, -18.5));
    p.push(blk(7.4, 0.55, 12.6, roof, 0, 11.38, -18.5));
    p.push(blk(3.6, 0.5, 11.8, roofDark, 0, 11.9, -18.5));
    p.push(blk(1.0, 0.36, 11.8, coral, 0, 12.28, -18.5));
    // roof tile strips
    for z in [-24, -20, -16, -12] {
        p.push(blk(15.2, 0.14, 0.35, roofDark, 0, 10.62, z));
        p.push(blk(7.2, 0.14, 0.35, roofDark, 0, 11.7, z));
    }
    // gable end fills
    for sz in [-1, 1] {
        p.push(blk(17.4, 1.0, 0.45, plaster, 0, 9.85, -18.5 + sz * 7.15));
        p.push(blk(13.0, 0.9, 0.45, plaster, 0, 10.55, -18.5 + sz * 7.05));
        p.push(blk(7.6, 0.85, 0.45, plaster, 0, 11.2, -18.5 + sz * 6.95));
        p.push(blk(3.0, 0.75, 0.45, plaster, 0, 11.78, -18.5 + sz * 6.85));
    }
    // chimneys
    for cx in [-6.6, 6.6] {
        p.push(blk(1.5, 2.3, 1.5, stoneDark, cx, 11.7, -21.5));
        p.push(blk(1.8, 0.35, 1.8, stone, cx, 12.9, -21.5));
        p.push(blk(1.1, 0.4, 1.1, dark, cx, 13.2, -21.5));
    }
    // front clock and small pediment
    p.push(blk(4.0, 4.0, 0.5, woodDark, 0, 9.55, -11.05));
    p.push(blk(3.1, 3.1, 0.22, cream, 0, 9.55, -10.72));
    p.push(blk(0.28, 1.0, 0.2, gold, 0, 9.8, -10.58));
    p.push(blk(0.8, 0.24, 0.2, gold, 0.32, 9.55, -10.58));
    p.push(blk(0.25, 0.25, 0.22, coral, 0, 9.55, -10.54));
    p.push(blk(4.6, 0.42, 0.7, coral, 0, 11.72, -10.95));
    p.push(blk(3.0, 0.38, 0.6, roofDark, 0, 12.08, -10.95));
    // roof finial and flag
    p.push(blk(0.34, 1.8, 0.34, steel, 0, 13.25, -18.5));
    p.push(blk(2.4, 1.5, 0.18, coral, 1.25, 13.85, -18.5));
    p.push(blk(0.48, 0.48, 0.48, gold, 0, 14.25, -18.5));

    // ===================== canopy ============================================
    p.push(blk(24.0, 0.42, 9.0, roofDark, 0, 7.25, -6.2));
    p.push(blk(24.2, 0.24, 0.55, coral, 0, 7.05, -1.78));
    p.push(blk(21.0, 0.34, 7.4, roof, 0, 7.6, -6.4));
    p.push(blk(16.0, 0.32, 5.6, roofLight, 0, 7.92, -6.6));
    for sx in [-1, 1] {
        for px in [3.2, 9.2] {
            p.push(blk(0.55, 5.3, 0.55, woodDark, sx * px, 4.3, -2.5));
            p.push(blk(0.85, 0.32, 0.85, stone, sx * px, 1.78, -2.5));
            p.push(blk(0.78, 0.28, 0.78, gold, sx * px, 6.95, -2.5));
            p.push(blk(0.3, 1.3, 0.45, woodDark, sx * (px - 0.55), 6.25, -2.5));
        }
    }
    // canopy lamps
    for lx in [-10.5, -6.2, 6.2, 10.5] {
        p.push(blk(0.16, 0.65, 0.16, dark, lx, 6.72, -5.2));
        p.push(blk(0.72, 0.46, 0.72, dark, lx, 6.28, -5.2));
        p.push(blk(0.44, 0.34, 0.44, lamp, lx, 6.24, -5.2));
    }

    // ===================== departure board ====================================
    p.push(blk(0.55, 2.4, 0.55, dark, 12.4, 2.8, 8.0));
    p.push(blk(0.55, 2.4, 0.55, dark, 16.0, 2.8, 8.0));
    p.push(blk(5.2, 4.8, 0.55, woodDark, 14.2, 5.9, 8.0));
    p.push(blk(4.5, 4.1, 0.16, coral, 14.2, 5.9, 7.7));
    p.push(blk(4.7, 0.42, 0.34, gold, 14.2, 8.15, 7.75));
    p.push(blk(3.4, 0.4, 0.16, cream, 14.2, 6.5, 7.58));
    for rz in [5.9, 5.3, 4.7] {
        p.push(blk(3.0, 0.32, 0.16, cream, 14.2, rz, 7.58));
    }
    p.push(blk(4.9, 0.35, 0.65, coral, 14.2, 8.55, 8.0));
    p.push(blk(1.4, 0.55, 0.35, lamp, 14.2, 8.95, 8.0));

    // ===================== benches ============================================
    for bench in [[-13.2, -6.0, 1], [-13.2, 8.0, 1], [13.2, -12.0, -1], [9.0, 20.0, 1]] {
        let bx = bench[0];
        let bz = bench[1];
        let dir = bench[2];
        p.push(blk(2.5, 0.42, 4.5, woodLight, bx, 2.5, bz));
        p.push(blk(0.34, 1.75, 4.5, wood, bx + dir * 1.08, 3.4, bz));
        p.push(blk(2.0, 0.72, 0.45, dark, bx, 1.88, bz - 1.6));
        p.push(blk(2.0, 0.72, 0.45, dark, bx, 1.88, bz + 1.6));
        p.push(blk(0.28, 0.28, 4.3, coral, bx + dir * 0.35, 2.74, bz));
    }

    // ===================== lamp posts =========================================
    for post in [[-15.4, -14.0], [-15.4, 12.0], [15.4, -2.0], [15.4, 24.0]] {
        let lx = post[0];
        let lz = post[1];
        p.push(blk(1.0, 0.45, 1.0, dark, lx, 1.8, lz));
        p.push(blk(0.42, 6.4, 0.42, dark, lx, 5.2, lz));
        p.push(blk(1.5, 0.36, 0.36, dark, lx, 7.9, lz));
        p.push(blk(0.95, 0.85, 0.95, lamp, lx, 8.45, lz));
        p.push(blk(1.15, 0.22, 1.15, coral, lx, 8.98, lz));
        p.push(blk(0.7, 0.12, 0.7, dark, lx, 9.12, lz));
    }

    // ===================== planters ===========================================
    for planter in [[-8.5, 24.0], [-2.5, 24.0], [8.5, 13.0], [-8.0, 4.0]] {
        let px = planter[0];
        let pz = planter[1];
        p.push(blk(2.4, 0.9, 1.5, wood, px, 2.08, pz));
        p.push(blk(2.15, 0.16, 1.25, soil, px, 2.58, pz));
        p.push(blk(0.9, 0.85, 0.9, leaf, px - 0.45, 3.05, pz));
        p.push(blk(0.85, 0.95, 0.85, leafLight, px + 0.5, 3.1, pz + 0.1));
        p.push(blk(0.38, 0.38, 0.38, coral, px - 0.45, 3.58, pz));
        p.push(blk(0.34, 0.34, 0.34, lamp, px + 0.5, 3.68, pz + 0.1));
    }

    // ===================== luggage and cart ===================================
    p.push(blk(1.6, 1.25, 1.6, woodLight, -15.0, 2.28, 22.0));
    p.push(blk(1.7, 0.2, 1.7, gold, -15.0, 2.28, 22.0));
    p.push(blk(1.35, 1.0, 1.35, coral, -15.0, 3.45, 22.0));
    p.push(blk(0.8, 1.1, 0.8, woodDark, -13.2, 2.2, 24.7));
    // handcart
    p.push(blk(3.0, 0.3, 1.7, wood, 5.0, 2.55, 25.5));
    p.push(blk(2.8, 0.55, 0.16, dark, 5.0, 2.2, 24.7));
    p.push(blk(2.8, 0.55, 0.16, dark, 5.0, 2.2, 26.3));
    p.push(blk(0.25, 1.4, 0.25, woodDark, 3.4, 3.15, 25.5));
    p.push(blk(1.1, 0.8, 1.0, coral, 5.3, 3.1, 25.5));

    // ===================== spawn pad ==========================================
    p.push(blk(7.2, 0.16, 7.2, coral, -9.0, 1.66, 15.0));
    p.push(blk(5.6, 0.18, 5.6, cream, -9.0, 1.68, 15.0));
    p.push(blk(3.4, 0.2, 3.4, gold, -9.0, 1.7, 15.0));
    for gx in [-1, 1] {
        for gz in [-1, 1] {
            p.push(blk(0.5, 0.5, 0.5, lamp, -9.0 + gx * 3.0, 1.85, 15.0 + gz * 3.0));
        }
    }

    // ===================== fences and details =================================
    for fz in [-27, -21, 27, 21] {
        p.push(blk(0.5, 1.35, 0.5, woodDark, 17.2, 2.28, fz));
        p.push(blk(0.5, 1.35, 0.5, woodDark, -17.2, 2.28, fz));
    }
    for sx in [-1, 1] {
        p.push(blk(0.18, 0.18, 6.2, coral, sx * 17.2, 2.75, -24));
        p.push(blk(0.18, 0.18, 6.2, coral, sx * 17.2, 2.75, 24));
    }
    // luggage crates near the entrance
    p.push(blk(1.3, 1.0, 1.3, woodLight, 6.8, 2.2, 4.0));
    p.push(blk(1.4, 0.18, 1.4, gold, 6.8, 2.5, 4.0));
    p.push(blk(1.1, 0.85, 1.1, wood, 6.8, 3.2, 4.0));
    // platform flower boxes along the front edge
    for fx in [-13.5, -10.5, 10.5, 13.5] {
        p.push(blk(2.2, 0.6, 0.7, woodDark, fx, 1.95, 30.2));
        p.push(blk(1.9, 0.32, 0.55, leaf, fx, 2.38, 30.2));
        p.push(blk(1.3, 0.3, 0.45, leafLight, fx, 2.62, 30.2));
    }
    // station name plates on the sides
    for sx in [-1, 1] {
        p.push(blk(0.16, 1.2, 4.8, woodDark, sx * 10.15, 7.85, -18.5));
        p.push(blk(0.12, 0.7, 3.8, cream, sx * 10.24, 7.85, -18.5));
    }

    join(p).named("gare_station")
}
