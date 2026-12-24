// BLOCK EXPRESS — Île Monde volcanique, voxel terrain rebuilt with GeoMeshy (Rhai).
// 20 x 20 grid, cell 8 studs, 1 unit = 1 stud, Y up, base y=0; silhouette from BiomeDefs.heightPlan.
const TITLE = "BLOCK EXPRESS — Île Monde volcanique";
const STYLE = "studio";
const EXPECT = #{ width: [150, 175], depth: [150, 175], height: [10, 26] };
const LEVELS = [2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 0, 0, 0, 0, 0, 1, 1, 2, 2, 1, 1, 0, 2, 2, 2, 2, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 1, 2, 2, 1, 1, 0, 2, 2, 2, 2, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 2, 2, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2];
const ID = "ile_monde_volcanique";

fn build() {
    let parts = [];
    let lowA = hx(0x4A424A);
    let lowB = hx(0x403A44);
    let high = hx(0x605254);
    let high2 = hx(0x36303A);
    let rim = hx(0x262230);
    let dock = hx(0x6E5852);
    let dockDark = hx(0x6A5038);
    let water = hx(0xFA8234);
    // Ground columns: top at 4 + 4*level, bottom at 0.
    for row in 0..20 {
        for col in 0..20 {
            let level = LEVELS[row * 20 + col];
            let x = -76 + col * 8;
            let z = -76 + row * 8;
            let top = 4 + level * 4;
            let height = 4 * (level + 1);
            let color = if level == 0 { if (row + col) % 2 == 0 { lowA } else { lowB } } else if level == 1 { high } else { high2 };
            parts.push(box(8, height, 8, color).move(x, top - height / 2, z));
            if row == 0 || row == 19 || col == 0 || col == 19 {
                parts.push(box(8.8, 1.2, 8.8, rim).move(x, 0.6, z));
            }
        }
    }
    // West dock: deck, planks, posts, ramp, bollards.
    parts.push(box(10, 1, 40, dock).move(-84, 3.5, -20));
    parts.push(box(10.1, 0.12, 0.55, dockDark).move(-84, 4.06, -38));
    parts.push(box(10.1, 0.12, 0.55, dockDark).move(-84, 4.06, -32));
    parts.push(box(10.1, 0.12, 0.55, dockDark).move(-84, 4.06, -26));
    parts.push(box(10.1, 0.12, 0.55, dockDark).move(-84, 4.06, -20));
    parts.push(box(10.1, 0.12, 0.55, dockDark).move(-84, 4.06, -14));
    parts.push(box(10.1, 0.12, 0.55, dockDark).move(-84, 4.06, -8));
    parts.push(box(10.1, 0.12, 0.55, dockDark).move(-84, 4.06, -2));
    parts.push(box(1, 4, 1, dockDark).move(-88.5, 2, -38));
    parts.push(box(1, 4, 1, dockDark).move(-88.5, 2, -2));
    parts.push(box(1, 4, 1, dockDark).move(-79.5, 2, -38));
    parts.push(box(1, 4, 1, dockDark).move(-79.5, 2, -2));
    parts.push(box(2.4, 0.6, 8, dock).move(-78.2, 3.85, -20));
    parts.push(box(0.7, 1.2, 0.7, dockDark).move(-79.2, 4.6, -36));
    parts.push(box(0.7, 1.2, 0.7, dockDark).move(-79.2, 4.6, -4));
    parts.push(box(7.5, 0.5, 1.2, dock).move(-84, 4.25, -40));
    // Stream and waterfall (voxel water strip).
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, -20.0));
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, -12.0));
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, -4.0));
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, 4.0));
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, 12.0));
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, 20.0));
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, 28.0));
    parts.push(box(6, 0.3, 7.5, water).move(44, 4.09, 36.0));
    parts.push(box(6, 7, 0.8, water).move(44, 7.3, 28));
    parts.push(box(2, 0.25, 5, water).move(48, 4.1, 24));
    parts.push(box(1.1, 0.7, 1.4, rim).move(39.8, 4.35, -20.0));
    parts.push(box(1.1, 0.7, 1.4, rim).move(48.2, 4.35, -12.0));
    parts.push(box(1.1, 0.7, 1.4, rim).move(39.8, 4.35, -4.0));
    parts.push(box(1.1, 0.7, 1.4, rim).move(48.2, 4.35, 4.0));
    parts.push(box(1.1, 0.7, 1.4, rim).move(39.8, 4.35, 12.0));
    parts.push(box(1.1, 0.7, 1.4, rim).move(48.2, 4.35, 20.0));
    // Palette for the large voxel landmarks and ground accents.
    let cMain = hx(0x3A343E);
    let cDark = hx(0x2E2834);
    let cMid = hx(0x4E4652);
    let cLight = hx(0x625866);
    let cCharcoal = hx(0x262230);
    let cObsidianBase = hx(0x2E2838);
    let cObsidian = hx(0x262030);
    let cObsidianMid = hx(0x443A5C);
    let cGlint = hx(0x9A78E0);
    let cLavaA = hx(0xFA7E30);
    let cLavaB = hx(0xFFAE3C);
    let cHot = hx(0xFFE06A);
    let cEmber = hx(0xD84A24);
    let cSulfurDeep = hx(0xBFA43A);
    let cSulfur = hx(0xE8D656);
    let cSulfurLight = hx(0xFFF08A);
    let cSulfurTip = hx(0xFFF8C8);
    let cAsh = hx(0x6E6670);
    let cAshLight = hx(0x8C8494);
    let cTrunk = hx(0x3E3034);
    let cBranch = hx(0x554448);
    let cRim = hx(0x2A2630);
    let cRim2 = hx(0x463C4A);
    let cCrack = hx(0xFA7E30);
    let cPath = hx(0x5A4E56);
    let cPathDark = hx(0x3E3642);
    let cSlab = hx(0x4E4652);
    // Path from the west dock toward the central clearing.
    // lava pool (cell 4,7, top y=4)
    parts.push(box(1.6, 0.55, 1.3, cRim).move(-46.5, 4.28, -21.7));
    parts.push(box(1.5, 0.6, 1.4, cRim2).move(-41.6, 4.3, -21.6));
    parts.push(box(1.6, 0.55, 1.2, cRim).move(-46.3, 4.28, -18.2));
    parts.push(box(1.7, 0.6, 1.2, cRim2).move(-41.5, 4.3, -18.3));
    parts.push(box(1.2, 0.5, 1.1, cRim).move(-43.8, 4.25, -22.4));
    parts.push(box(1.1, 0.5, 1.1, cRim2).move(-44.2, 4.25, -17.6));
    parts.push(box(4.4, 0.24, 3.8, cLavaA).move(-44.0, 4.18, -19.95));
    parts.push(box(2.4, 0.28, 2.0, cLavaB).move(-44.4, 4.24, -20.3));
    parts.push(box(1.2, 0.3, 1.0, cHot).move(-43.4, 4.29, -19.5));
    parts.push(box(0.7, 0.34, 0.7, cHot).move(-45.1, 4.33, -19.2));
    parts.push(box(0.9, 0.5, 0.9, cRim2).move(-45.2, 4.35, -21.0));
    // lava pool (cell 3,11, top y=4)
    parts.push(box(1.6, 0.55, 1.3, cRim).move(-54.5, 4.28, 10.3));
    parts.push(box(1.5, 0.6, 1.4, cRim2).move(-49.6, 4.3, 10.4));
    parts.push(box(1.6, 0.55, 1.2, cRim).move(-54.3, 4.28, 13.8));
    parts.push(box(1.7, 0.6, 1.2, cRim2).move(-49.5, 4.3, 13.7));
    parts.push(box(1.2, 0.5, 1.1, cRim).move(-51.8, 4.25, 9.6));
    parts.push(box(1.1, 0.5, 1.1, cRim2).move(-52.2, 4.25, 14.4));
    parts.push(box(4.4, 0.24, 3.8, cLavaA).move(-52.0, 4.18, 12.05));
    parts.push(box(2.4, 0.28, 2.0, cLavaB).move(-52.4, 4.24, 11.7));
    parts.push(box(1.2, 0.3, 1.0, cHot).move(-51.4, 4.29, 12.5));
    parts.push(box(0.7, 0.34, 0.7, cHot).move(-53.1, 4.33, 12.8));
    parts.push(box(0.9, 0.5, 0.9, cRim2).move(-53.2, 4.35, 11.0));
    // lava pool (cell 5,13, top y=4)
    parts.push(box(1.6, 0.55, 1.3, cRim).move(-38.5, 4.28, 26.3));
    parts.push(box(1.5, 0.6, 1.4, cRim2).move(-33.6, 4.3, 26.4));
    parts.push(box(1.6, 0.55, 1.2, cRim).move(-38.3, 4.28, 29.8));
    parts.push(box(1.7, 0.6, 1.2, cRim2).move(-33.5, 4.3, 29.7));
    parts.push(box(1.2, 0.5, 1.1, cRim).move(-35.8, 4.25, 25.6));
    parts.push(box(1.1, 0.5, 1.1, cRim2).move(-36.2, 4.25, 30.4));
    parts.push(box(4.4, 0.24, 3.8, cLavaA).move(-36.0, 4.18, 28.05));
    parts.push(box(2.4, 0.28, 2.0, cLavaB).move(-36.4, 4.24, 27.7));
    parts.push(box(1.2, 0.3, 1.0, cHot).move(-35.4, 4.29, 28.5));
    parts.push(box(0.7, 0.34, 0.7, cHot).move(-37.1, 4.33, 28.8));
    parts.push(box(0.9, 0.5, 0.9, cRim2).move(-37.2, 4.35, 27.0));
    // lava pool (cell 11,15, top y=4)
    parts.push(box(1.6, 0.55, 1.3, cRim).move(9.5, 4.28, 42.3));
    parts.push(box(1.5, 0.6, 1.4, cRim2).move(14.4, 4.3, 42.4));
    parts.push(box(1.6, 0.55, 1.2, cRim).move(9.7, 4.28, 45.8));
    parts.push(box(1.7, 0.6, 1.2, cRim2).move(14.5, 4.3, 45.7));
    parts.push(box(1.2, 0.5, 1.1, cRim).move(12.2, 4.25, 41.6));
    parts.push(box(1.1, 0.5, 1.1, cRim2).move(11.8, 4.25, 46.4));
    parts.push(box(4.4, 0.24, 3.8, cLavaA).move(12.0, 4.18, 44.05));
    parts.push(box(2.4, 0.28, 2.0, cLavaB).move(11.6, 4.24, 43.7));
    parts.push(box(1.2, 0.3, 1.0, cHot).move(12.6, 4.29, 44.5));
    parts.push(box(0.7, 0.34, 0.7, cHot).move(10.9, 4.33, 44.8));
    parts.push(box(0.9, 0.5, 0.9, cRim2).move(10.8, 4.35, 43.0));
    // lava pool (cell 12,3, top y=4)
    parts.push(box(1.6, 0.55, 1.3, cRim).move(17.5, 4.28, -53.7));
    parts.push(box(1.5, 0.6, 1.4, cRim2).move(22.4, 4.3, -53.6));
    parts.push(box(1.6, 0.55, 1.2, cRim).move(17.7, 4.28, -50.2));
    parts.push(box(1.7, 0.6, 1.2, cRim2).move(22.5, 4.3, -50.3));
    parts.push(box(1.2, 0.5, 1.1, cRim).move(20.2, 4.25, -54.4));
    parts.push(box(1.1, 0.5, 1.1, cRim2).move(19.8, 4.25, -49.6));
    parts.push(box(4.4, 0.24, 3.8, cLavaA).move(20.0, 4.18, -51.95));
    parts.push(box(2.4, 0.28, 2.0, cLavaB).move(19.6, 4.24, -52.3));
    parts.push(box(1.2, 0.3, 1.0, cHot).move(20.6, 4.29, -51.5));
    parts.push(box(0.7, 0.34, 0.7, cHot).move(18.9, 4.33, -51.2));
    parts.push(box(0.9, 0.5, 0.9, cRim2).move(18.8, 4.35, -53.0));
    // lava pool (cell 9,14, top y=4)
    parts.push(box(1.6, 0.55, 1.3, cRim).move(-6.5, 4.28, 34.3));
    parts.push(box(1.5, 0.6, 1.4, cRim2).move(-1.6, 4.3, 34.4));
    parts.push(box(1.6, 0.55, 1.2, cRim).move(-6.3, 4.28, 37.8));
    parts.push(box(1.7, 0.6, 1.2, cRim2).move(-1.5, 4.3, 37.7));
    parts.push(box(1.2, 0.5, 1.1, cRim).move(-3.8, 4.25, 33.6));
    parts.push(box(1.1, 0.5, 1.1, cRim2).move(-4.2, 4.25, 38.4));
    parts.push(box(4.4, 0.24, 3.8, cLavaA).move(-4.0, 4.18, 36.05));
    parts.push(box(2.4, 0.28, 2.0, cLavaB).move(-4.4, 4.24, 35.7));
    parts.push(box(1.2, 0.3, 1.0, cHot).move(-3.4, 4.29, 36.5));
    parts.push(box(0.7, 0.34, 0.7, cHot).move(-5.1, 4.33, 36.8));
    parts.push(box(0.9, 0.5, 0.9, cRim2).move(-5.2, 4.35, 35.0));
    // basalt spire (cell 0,0, top y=12)
    parts.push(box(3.15, 1.26, 3.15, cDark).move(-76.0, 12.63, -76.0));
    parts.push(box(2.31, 2.52, 2.31, cMain).move(-76.0, 14.31, -76.0));
    parts.push(box(1.89, 2.31, 1.89, cMid).move(-75.87, 16.52, -76.0));
    parts.push(box(1.37, 1.89, 1.37, cMain).move(-76.11, 18.41, -76.0));
    parts.push(box(0.89, 1.37, 0.89, cLight).move(-75.95, 19.82, -76.0));
    parts.push(box(2.47, 0.38, 2.47, cEmber).move(-76.0, 14.39, -76.0));
    parts.push(box(1.31, 0.34, 1.31, cHot).move(-75.89, 17.1, -76.0));
    // basalt spire (cell 19,0, top y=12)
    parts.push(box(3.15, 1.26, 3.15, cDark).move(76.0, 12.63, -76.0));
    parts.push(box(2.31, 2.52, 2.31, cMain).move(76.0, 14.31, -76.0));
    parts.push(box(1.89, 2.31, 1.89, cMid).move(76.13, 16.52, -76.0));
    parts.push(box(1.37, 1.89, 1.37, cMain).move(75.89, 18.41, -76.0));
    parts.push(box(0.89, 1.37, 0.89, cLight).move(76.05, 19.82, -76.0));
    parts.push(box(2.47, 0.38, 2.47, cEmber).move(76.0, 14.39, -76.0));
    parts.push(box(1.31, 0.34, 1.31, cHot).move(76.11, 17.1, -76.0));
    // basalt spire (cell 0,19, top y=12)
    parts.push(box(3.15, 1.26, 3.15, cDark).move(-76.0, 12.63, 76.0));
    parts.push(box(2.31, 2.52, 2.31, cMain).move(-76.0, 14.31, 76.0));
    parts.push(box(1.89, 2.31, 1.89, cMid).move(-75.87, 16.52, 76.0));
    parts.push(box(1.37, 1.89, 1.37, cMain).move(-76.11, 18.41, 76.0));
    parts.push(box(0.89, 1.37, 0.89, cLight).move(-75.95, 19.82, 76.0));
    parts.push(box(2.47, 0.38, 2.47, cEmber).move(-76.0, 14.39, 76.0));
    parts.push(box(1.31, 0.34, 1.31, cHot).move(-75.89, 17.1, 76.0));
    // basalt spire (cell 19,19, top y=12)
    parts.push(box(3.15, 1.26, 3.15, cDark).move(76.0, 12.63, 76.0));
    parts.push(box(2.31, 2.52, 2.31, cMain).move(76.0, 14.31, 76.0));
    parts.push(box(1.89, 2.31, 1.89, cMid).move(76.13, 16.52, 76.0));
    parts.push(box(1.37, 1.89, 1.37, cMain).move(75.89, 18.41, 76.0));
    parts.push(box(0.89, 1.37, 0.89, cLight).move(76.05, 19.82, 76.0));
    parts.push(box(2.47, 0.38, 2.47, cEmber).move(76.0, 14.39, 76.0));
    parts.push(box(1.31, 0.34, 1.31, cHot).move(76.11, 17.1, 76.0));
    // basalt spire (cell 4,0, top y=8)
    parts.push(box(2.85, 1.14, 2.85, cDark).move(-44.0, 8.57, -76.0));
    parts.push(box(2.09, 2.28, 2.09, cMain).move(-44.0, 10.09, -76.0));
    parts.push(box(1.71, 2.09, 1.71, cMid).move(-43.89, 12.08, -76.0));
    parts.push(box(1.23, 1.71, 1.23, cMain).move(-44.09, 13.79, -76.0));
    parts.push(box(0.81, 1.23, 0.81, cLight).move(-43.95, 15.08, -76.0));
    parts.push(box(2.23, 0.34, 2.23, cEmber).move(-44.0, 10.17, -76.0));
    parts.push(box(1.19, 0.3, 1.19, cHot).move(-43.91, 12.62, -76.0));
    // basalt spire (cell 14,0, top y=8)
    parts.push(box(2.85, 1.14, 2.85, cDark).move(36.0, 8.57, -76.0));
    parts.push(box(2.09, 2.28, 2.09, cMain).move(36.0, 10.09, -76.0));
    parts.push(box(1.71, 2.09, 1.71, cMid).move(36.11, 12.08, -76.0));
    parts.push(box(1.23, 1.71, 1.23, cMain).move(35.91, 13.79, -76.0));
    parts.push(box(0.81, 1.23, 0.81, cLight).move(36.05, 15.08, -76.0));
    parts.push(box(2.23, 0.34, 2.23, cEmber).move(36.0, 10.17, -76.0));
    parts.push(box(1.19, 0.3, 1.19, cHot).move(36.09, 12.62, -76.0));
    // basalt spire (cell 0,5, top y=8)
    parts.push(box(2.76, 1.1, 2.76, cDark).move(-76.0, 8.55, -36.0));
    parts.push(box(2.02, 2.21, 2.02, cMain).move(-76.0, 10.02, -36.0));
    parts.push(box(1.66, 2.02, 1.66, cMid).move(-75.89, 11.96, -36.0));
    parts.push(box(1.2, 1.66, 1.2, cMain).move(-76.09, 13.61, -36.0));
    parts.push(box(0.78, 1.2, 0.78, cLight).move(-75.95, 14.85, -36.0));
    parts.push(box(2.16, 0.33, 2.16, cEmber).move(-76.0, 10.1, -36.0));
    parts.push(box(1.15, 0.29, 1.15, cHot).move(-75.91, 12.47, -36.0));
    // basalt spire (cell 0,16, top y=8)
    parts.push(box(2.7, 1.08, 2.7, cDark).move(-76.0, 8.54, 52.0));
    parts.push(box(1.98, 2.16, 1.98, cMain).move(-76.0, 9.98, 52.0));
    parts.push(box(1.62, 1.98, 1.62, cMid).move(-75.89, 11.87, 52.0));
    parts.push(box(1.17, 1.62, 1.17, cMain).move(-76.09, 13.49, 52.0));
    parts.push(box(0.77, 1.17, 0.77, cLight).move(-75.95, 14.71, 52.0));
    parts.push(box(2.12, 0.32, 2.12, cEmber).move(-76.0, 10.05, 52.0));
    parts.push(box(1.13, 0.29, 1.13, cHot).move(-75.91, 12.37, 52.0));
    // basalt spire (cell 19,5, top y=8)
    parts.push(box(2.76, 1.1, 2.76, cDark).move(76.0, 8.55, -36.0));
    parts.push(box(2.02, 2.21, 2.02, cMain).move(76.0, 10.02, -36.0));
    parts.push(box(1.66, 2.02, 1.66, cMid).move(76.11, 11.96, -36.0));
    parts.push(box(1.2, 1.66, 1.2, cMain).move(75.91, 13.61, -36.0));
    parts.push(box(0.78, 1.2, 0.78, cLight).move(76.05, 14.85, -36.0));
    parts.push(box(2.16, 0.33, 2.16, cEmber).move(76.0, 10.1, -36.0));
    parts.push(box(1.15, 0.29, 1.15, cHot).move(76.09, 12.47, -36.0));
    // basalt spire (cell 19,16, top y=8)
    parts.push(box(2.7, 1.08, 2.7, cDark).move(76.0, 8.54, 52.0));
    parts.push(box(1.98, 2.16, 1.98, cMain).move(76.0, 9.98, 52.0));
    parts.push(box(1.62, 1.98, 1.62, cMid).move(76.11, 11.87, 52.0));
    parts.push(box(1.17, 1.62, 1.17, cMain).move(75.91, 13.49, 52.0));
    parts.push(box(0.77, 1.17, 0.77, cLight).move(76.05, 14.71, 52.0));
    parts.push(box(2.12, 0.32, 2.12, cEmber).move(76.0, 10.05, 52.0));
    parts.push(box(1.13, 0.29, 1.13, cHot).move(76.09, 12.37, 52.0));
    // basalt spire (cell 7,2, top y=8)
    parts.push(box(2.55, 1.02, 2.55, cDark).move(-20.0, 8.51, -60.0));
    parts.push(box(1.87, 2.04, 1.87, cMain).move(-20.0, 9.87, -60.0));
    parts.push(box(1.53, 1.87, 1.53, cMid).move(-19.9, 11.66, -60.0));
    parts.push(box(1.1, 1.53, 1.1, cMain).move(-20.09, 13.19, -60.0));
    parts.push(box(0.72, 1.1, 0.72, cLight).move(-19.96, 14.33, -60.0));
    parts.push(box(2.0, 0.31, 2.0, cEmber).move(-20.0, 9.94, -60.0));
    parts.push(box(1.06, 0.27, 1.06, cHot).move(-19.91, 12.13, -60.0));
    // basalt spire (cell 13,2, top y=12)
    parts.push(box(2.58, 1.03, 2.58, cDark).move(28.0, 12.52, -60.0));
    parts.push(box(1.89, 2.06, 1.89, cMain).move(28.0, 13.89, -60.0));
    parts.push(box(1.55, 1.89, 1.55, cMid).move(28.1, 15.7, -60.0));
    parts.push(box(1.12, 1.55, 1.12, cMain).move(27.91, 17.25, -60.0));
    parts.push(box(0.73, 1.12, 0.73, cLight).move(28.04, 18.41, -60.0));
    parts.push(box(2.02, 0.31, 2.02, cEmber).move(28.0, 13.96, -60.0));
    parts.push(box(1.07, 0.28, 1.07, cHot).move(28.09, 16.18, -60.0));
    // basalt spire (cell 15,3, top y=12)
    parts.push(box(2.55, 1.02, 2.55, cDark).move(44.0, 12.51, -52.0));
    parts.push(box(1.87, 2.04, 1.87, cMain).move(44.0, 13.87, -52.0));
    parts.push(box(1.53, 1.87, 1.53, cMid).move(44.1, 15.66, -52.0));
    parts.push(box(1.1, 1.53, 1.1, cMain).move(43.91, 17.19, -52.0));
    parts.push(box(0.72, 1.1, 0.72, cLight).move(44.04, 18.33, -52.0));
    parts.push(box(2.0, 0.31, 2.0, cEmber).move(44.0, 13.94, -52.0));
    parts.push(box(1.06, 0.27, 1.06, cHot).move(44.09, 16.13, -52.0));
    // basalt spire (cell 8,16, top y=12)
    parts.push(box(2.52, 1.01, 2.52, cDark).move(-12.0, 12.5, 52.0));
    parts.push(box(1.85, 2.02, 1.85, cMain).move(-12.0, 13.85, 52.0));
    parts.push(box(1.51, 1.85, 1.51, cMid).move(-11.9, 15.61, 52.0));
    parts.push(box(1.09, 1.51, 1.09, cMain).move(-12.08, 17.12, 52.0));
    parts.push(box(0.71, 1.09, 0.71, cLight).move(-11.96, 18.26, 52.0));
    parts.push(box(1.97, 0.3, 1.97, cEmber).move(-12.0, 13.92, 52.0));
    parts.push(box(1.05, 0.27, 1.05, cHot).move(-11.92, 16.08, 52.0));
    // basalt spire (cell 2,8, top y=12)
    parts.push(box(2.55, 1.02, 2.55, cDark).move(-60.0, 12.51, -12.0));
    parts.push(box(1.87, 2.04, 1.87, cMain).move(-60.0, 13.87, -12.0));
    parts.push(box(1.53, 1.87, 1.53, cMid).move(-59.9, 15.66, -12.0));
    parts.push(box(1.1, 1.53, 1.1, cMain).move(-60.09, 17.19, -12.0));
    parts.push(box(0.72, 1.1, 0.72, cLight).move(-59.96, 18.33, -12.0));
    parts.push(box(2.0, 0.31, 2.0, cEmber).move(-60.0, 13.94, -12.0));
    parts.push(box(1.06, 0.27, 1.06, cHot).move(-59.91, 16.13, -12.0));
    // basalt spire (cell 7,17, top y=8)
    parts.push(box(2.55, 1.02, 2.55, cDark).move(-20.0, 8.51, 60.0));
    parts.push(box(1.87, 2.04, 1.87, cMain).move(-20.0, 9.87, 60.0));
    parts.push(box(1.53, 1.87, 1.53, cMid).move(-19.9, 11.66, 60.0));
    parts.push(box(1.1, 1.53, 1.1, cMain).move(-20.09, 13.19, 60.0));
    parts.push(box(0.72, 1.1, 0.72, cLight).move(-19.96, 14.33, 60.0));
    parts.push(box(2.0, 0.31, 2.0, cEmber).move(-20.0, 9.94, 60.0));
    parts.push(box(1.06, 0.27, 1.06, cHot).move(-19.91, 12.13, 60.0));
    // obsidian shards (cell 2,3, top y=4)
    parts.push(box(2.28, 0.76, 2.09, cObsidianBase).move(-60.0, 4.38, -52.0));
    parts.push(box(0.95, 3.61, 0.85, cObsidian).move(-60.48, 6.28, -51.81));
    parts.push(box(0.76, 2.75, 0.76, cObsidianMid).move(-59.34, 5.8, -52.19));
    parts.push(box(0.62, 1.9, 0.62, cObsidian).move(-59.91, 5.42, -51.15));
    parts.push(box(0.33, 0.47, 0.33, cGlint).move(-60.48, 8.13, -51.81));
    parts.push(box(0.28, 0.4, 0.28, cGlint).move(-59.34, 7.19, -52.19));
    // obsidian shards (cell 5,1, top y=8)
    parts.push(box(2.16, 0.72, 1.98, cObsidianBase).move(-36.0, 8.36, -68.0));
    parts.push(box(0.9, 3.42, 0.81, cObsidian).move(-36.45, 10.16, -67.82));
    parts.push(box(0.72, 2.61, 0.72, cObsidianMid).move(-35.37, 9.71, -68.18));
    parts.push(box(0.59, 1.8, 0.59, cObsidian).move(-35.91, 9.35, -67.19));
    parts.push(box(0.32, 0.45, 0.32, cGlint).move(-36.45, 11.91, -67.82));
    parts.push(box(0.27, 0.38, 0.27, cGlint).move(-35.37, 11.02, -68.18));
    // obsidian shards (cell 13,1, top y=8)
    parts.push(box(2.28, 0.76, 2.09, cObsidianBase).move(28.0, 8.38, -68.0));
    parts.push(box(0.95, 3.61, 0.85, cObsidian).move(27.52, 10.28, -67.81));
    parts.push(box(0.76, 2.75, 0.76, cObsidianMid).move(28.66, 9.8, -68.19));
    parts.push(box(0.62, 1.9, 0.62, cObsidian).move(28.09, 9.42, -67.14));
    parts.push(box(0.33, 0.47, 0.33, cGlint).move(27.52, 12.13, -67.81));
    parts.push(box(0.28, 0.4, 0.28, cGlint).move(28.66, 11.19, -68.19));
    // obsidian shards (cell 17,2, top y=4)
    parts.push(box(2.28, 0.76, 2.09, cObsidianBase).move(60.0, 4.38, -60.0));
    parts.push(box(0.95, 3.61, 0.85, cObsidian).move(59.52, 6.28, -59.81));
    parts.push(box(0.76, 2.75, 0.76, cObsidianMid).move(60.66, 5.8, -60.19));
    parts.push(box(0.62, 1.9, 0.62, cObsidian).move(60.09, 5.42, -59.15));
    parts.push(box(0.33, 0.47, 0.33, cGlint).move(59.52, 8.13, -59.81));
    parts.push(box(0.28, 0.4, 0.28, cGlint).move(60.66, 7.19, -60.19));
    // obsidian shards (cell 17,6, top y=4)
    parts.push(box(2.16, 0.72, 1.98, cObsidianBase).move(60.0, 4.36, -28.0));
    parts.push(box(0.9, 3.42, 0.81, cObsidian).move(59.55, 6.16, -27.82));
    parts.push(box(0.72, 2.61, 0.72, cObsidianMid).move(60.63, 5.71, -28.18));
    parts.push(box(0.59, 1.8, 0.59, cObsidian).move(60.09, 5.35, -27.19));
    parts.push(box(0.32, 0.45, 0.32, cGlint).move(59.55, 7.91, -27.82));
    parts.push(box(0.27, 0.38, 0.27, cGlint).move(60.63, 7.02, -28.18));
    // obsidian shards (cell 17,17, top y=4)
    parts.push(box(2.28, 0.76, 2.09, cObsidianBase).move(60.0, 4.38, 60.0));
    parts.push(box(0.95, 3.61, 0.85, cObsidian).move(59.52, 6.28, 60.19));
    parts.push(box(0.76, 2.75, 0.76, cObsidianMid).move(60.66, 5.8, 59.81));
    parts.push(box(0.62, 1.9, 0.62, cObsidian).move(60.09, 5.42, 60.85));
    parts.push(box(0.33, 0.47, 0.33, cGlint).move(59.52, 8.13, 60.19));
    parts.push(box(0.28, 0.4, 0.28, cGlint).move(60.66, 7.19, 59.81));
    // obsidian shards (cell 4,16, top y=8)
    parts.push(box(2.21, 0.74, 2.02, cObsidianBase).move(-44.0, 8.37, 52.0));
    parts.push(box(0.92, 3.5, 0.83, cObsidian).move(-44.46, 10.21, 52.18));
    parts.push(box(0.74, 2.67, 0.74, cObsidianMid).move(-43.36, 9.75, 51.82));
    parts.push(box(0.6, 1.84, 0.6, cObsidian).move(-43.91, 9.38, 52.83));
    parts.push(box(0.32, 0.46, 0.32, cGlint).move(-44.46, 12.0, 52.18));
    parts.push(box(0.28, 0.39, 0.28, cGlint).move(-43.36, 11.09, 51.82));
    // obsidian shards (cell 12,17, top y=4)
    parts.push(box(2.16, 0.72, 1.98, cObsidianBase).move(20.0, 4.36, 60.0));
    parts.push(box(0.9, 3.42, 0.81, cObsidian).move(19.55, 6.16, 60.18));
    parts.push(box(0.72, 2.61, 0.72, cObsidianMid).move(20.63, 5.71, 59.82));
    parts.push(box(0.59, 1.8, 0.59, cObsidian).move(20.09, 5.35, 60.81));
    parts.push(box(0.32, 0.45, 0.32, cGlint).move(19.55, 7.91, 60.18));
    parts.push(box(0.27, 0.38, 0.27, cGlint).move(20.63, 7.02, 59.82));
    // sulfur crystal cluster (cell 3,2, top y=4)
    parts.push(box(2.34, 0.81, 1.98, cSulfurDeep).move(-52.0, 4.41, -60.0));
    parts.push(box(0.9, 2.88, 0.9, cSulfur).move(-52.0, 5.94, -60.0));
    parts.push(box(0.65, 0.74, 0.65, cSulfurTip).move(-52.0, 7.74, -60.0));
    parts.push(box(0.63, 1.87, 0.63, cSulfurLight).move(-52.99, 5.34, -59.91));
    parts.push(box(0.4, 0.5, 0.4, cSulfurTip).move(-52.99, 6.53, -59.91));
    parts.push(box(0.54, 1.44, 0.54, cSulfur).move(-51.05, 5.08, -60.09));
    parts.push(box(0.34, 0.43, 0.34, cSulfurTip).move(-51.05, 6.02, -60.09));
    parts.push(box(0.45, 1.09, 0.45, cSulfurLight).move(-51.91, 4.95, -59.1));
    parts.push(box(0.31, 0.38, 0.31, cSulfurTip).move(-51.91, 5.69, -59.1));
    // sulfur crystal cluster (cell 8,3, top y=12)
    parts.push(box(2.47, 0.85, 2.09, cSulfurDeep).move(-12.0, 12.43, -52.0));
    parts.push(box(0.95, 3.04, 0.95, cSulfur).move(-12.0, 14.04, -52.0));
    parts.push(box(0.68, 0.78, 0.68, cSulfurTip).move(-12.0, 15.95, -52.0));
    parts.push(box(0.66, 1.98, 0.66, cSulfurLight).move(-13.04, 13.42, -51.91));
    parts.push(box(0.42, 0.53, 0.42, cSulfurTip).move(-13.04, 14.67, -51.91));
    parts.push(box(0.57, 1.52, 0.57, cSulfur).move(-11.0, 13.14, -52.09));
    parts.push(box(0.36, 0.46, 0.36, cSulfurTip).move(-11.0, 14.13, -52.09));
    parts.push(box(0.47, 1.16, 0.47, cSulfurLight).move(-11.9, 13.01, -51.05));
    parts.push(box(0.32, 0.4, 0.32, cSulfurTip).move(-11.9, 13.78, -51.05));
    // sulfur crystal cluster (cell 17,1, top y=8)
    parts.push(box(2.34, 0.81, 1.98, cSulfurDeep).move(60.0, 8.4, -68.0));
    parts.push(box(0.9, 2.88, 0.9, cSulfur).move(60.0, 9.93, -68.0));
    parts.push(box(0.65, 0.74, 0.65, cSulfurTip).move(60.0, 11.74, -68.0));
    parts.push(box(0.63, 1.87, 0.63, cSulfurLight).move(59.01, 9.34, -67.91));
    parts.push(box(0.4, 0.5, 0.4, cSulfurTip).move(59.01, 10.53, -67.91));
    parts.push(box(0.54, 1.44, 0.54, cSulfur).move(60.95, 9.08, -68.09));
    parts.push(box(0.34, 0.43, 0.34, cSulfurTip).move(60.95, 10.02, -68.09));
    parts.push(box(0.45, 1.09, 0.45, cSulfurLight).move(60.09, 8.95, -67.1));
    parts.push(box(0.31, 0.38, 0.31, cSulfurTip).move(60.09, 9.69, -67.1));
    // sulfur crystal cluster (cell 13,16, top y=4)
    parts.push(box(2.34, 0.81, 1.98, cSulfurDeep).move(28.0, 4.41, 52.0));
    parts.push(box(0.9, 2.88, 0.9, cSulfur).move(28.0, 5.94, 52.0));
    parts.push(box(0.65, 0.74, 0.65, cSulfurTip).move(28.0, 7.74, 52.0));
    parts.push(box(0.63, 1.87, 0.63, cSulfurLight).move(27.01, 5.34, 52.09));
    parts.push(box(0.4, 0.5, 0.4, cSulfurTip).move(27.01, 6.53, 52.09));
    parts.push(box(0.54, 1.44, 0.54, cSulfur).move(28.95, 5.08, 51.91));
    parts.push(box(0.34, 0.43, 0.34, cSulfurTip).move(28.95, 6.02, 51.91));
    parts.push(box(0.45, 1.09, 0.45, cSulfurLight).move(28.09, 4.95, 52.9));
    parts.push(box(0.31, 0.38, 0.31, cSulfurTip).move(28.09, 5.69, 52.9));
    // sulfur crystal cluster (cell 2,16, top y=4)
    parts.push(box(2.34, 0.81, 1.98, cSulfurDeep).move(-60.0, 4.41, 52.0));
    parts.push(box(0.9, 2.88, 0.9, cSulfur).move(-60.0, 5.94, 52.0));
    parts.push(box(0.65, 0.74, 0.65, cSulfurTip).move(-60.0, 7.74, 52.0));
    parts.push(box(0.63, 1.87, 0.63, cSulfurLight).move(-60.99, 5.34, 52.09));
    parts.push(box(0.4, 0.5, 0.4, cSulfurTip).move(-60.99, 6.53, 52.09));
    parts.push(box(0.54, 1.44, 0.54, cSulfur).move(-59.05, 5.08, 51.91));
    parts.push(box(0.34, 0.43, 0.34, cSulfurTip).move(-59.05, 6.02, 51.91));
    parts.push(box(0.45, 1.09, 0.45, cSulfurLight).move(-59.91, 4.95, 52.9));
    parts.push(box(0.31, 0.38, 0.31, cSulfurTip).move(-59.91, 5.69, 52.9));
    // sulfur crystal cluster (cell 5,17, top y=8)
    parts.push(box(2.29, 0.79, 1.94, cSulfurDeep).move(-36.0, 8.4, 60.0));
    parts.push(box(0.88, 2.82, 0.88, cSulfur).move(-36.0, 9.89, 60.0));
    parts.push(box(0.63, 0.72, 0.63, cSulfurTip).move(-36.0, 11.66, 60.0));
    parts.push(box(0.62, 1.83, 0.62, cSulfurLight).move(-36.97, 9.31, 60.09));
    parts.push(box(0.39, 0.49, 0.39, cSulfurTip).move(-36.97, 10.47, 60.09));
    parts.push(box(0.53, 1.41, 0.53, cSulfur).move(-35.08, 9.06, 59.91));
    parts.push(box(0.33, 0.42, 0.33, cSulfurTip).move(-35.08, 9.97, 59.91));
    parts.push(box(0.44, 1.07, 0.44, cSulfurLight).move(-35.91, 8.93, 60.88));
    parts.push(box(0.3, 0.37, 0.3, cSulfurTip).move(-35.91, 9.65, 60.88));
    // sulfur crystal cluster (cell 18,13, top y=8)
    parts.push(box(2.39, 0.83, 2.02, cSulfurDeep).move(68.0, 8.41, 28.0));
    parts.push(box(0.92, 2.94, 0.92, cSulfur).move(68.0, 9.98, 28.0));
    parts.push(box(0.66, 0.75, 0.66, cSulfurTip).move(68.0, 11.83, 28.0));
    parts.push(box(0.64, 1.91, 0.64, cSulfurLight).move(66.99, 9.37, 28.09));
    parts.push(box(0.4, 0.52, 0.4, cSulfurTip).move(66.99, 10.59, 28.09));
    parts.push(box(0.55, 1.47, 0.55, cSulfur).move(68.97, 9.1, 27.91));
    parts.push(box(0.35, 0.44, 0.35, cSulfurTip).move(68.97, 10.06, 27.91));
    parts.push(box(0.46, 1.12, 0.46, cSulfurLight).move(68.09, 8.97, 28.92));
    parts.push(box(0.31, 0.39, 0.31, cSulfurTip).move(68.09, 9.73, 28.92));
    // sulfur crystal cluster (cell 9,1, top y=8)
    parts.push(box(2.34, 0.81, 1.98, cSulfurDeep).move(-4.0, 8.4, -68.0));
    parts.push(box(0.9, 2.88, 0.9, cSulfur).move(-4.0, 9.93, -68.0));
    parts.push(box(0.65, 0.74, 0.65, cSulfurTip).move(-4.0, 11.74, -68.0));
    parts.push(box(0.63, 1.87, 0.63, cSulfurLight).move(-4.99, 9.34, -67.91));
    parts.push(box(0.4, 0.5, 0.4, cSulfurTip).move(-4.99, 10.53, -67.91));
    parts.push(box(0.54, 1.44, 0.54, cSulfur).move(-3.05, 9.08, -68.09));
    parts.push(box(0.34, 0.43, 0.34, cSulfurTip).move(-3.05, 10.02, -68.09));
    parts.push(box(0.45, 1.09, 0.45, cSulfurLight).move(-3.91, 8.95, -67.1));
    parts.push(box(0.31, 0.38, 0.31, cSulfurTip).move(-3.91, 9.69, -67.1));
    // charred tree (cell 1,2, top y=4)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(-68.0, 4.3, -60.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(-68.0, 6.2, -60.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(-67.0, 6.58, -60.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(-68.85, 7.18, -59.9));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(-68.0, 5.95, -59.1));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(-68.0, 8.1, -60.0));
    // charred tree (cell 11,1, top y=8)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(12.0, 8.3, -68.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(12.0, 10.2, -68.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(13.0, 10.58, -68.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(11.15, 11.18, -67.9));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(12.0, 9.95, -67.1));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(12.0, 12.1, -68.0));
    // charred tree (cell 13,5, top y=4)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(28.0, 4.3, -36.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(28.0, 6.2, -36.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(29.0, 6.58, -36.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(27.15, 7.18, -35.9));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(28.0, 5.95, -35.1));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(28.0, 8.1, -36.0));
    // charred tree (cell 2,11, top y=12)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(-60.0, 12.3, 12.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(-60.0, 14.2, 12.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(-59.0, 14.58, 12.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(-60.85, 15.18, 12.1));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(-60.0, 13.95, 12.9));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(-60.0, 16.1, 12.0));
    // charred tree (cell 18,4, top y=4)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(68.0, 4.3, -44.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(68.0, 6.2, -44.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(69.0, 6.58, -44.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(67.15, 7.18, -43.9));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(68.0, 5.95, -43.1));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(68.0, 8.1, -44.0));
    // charred tree (cell 18,10, top y=8)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(68.0, 8.3, 4.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(68.0, 10.2, 4.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(69.0, 10.58, 4.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(67.15, 11.18, 4.1));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(68.0, 9.95, 4.9));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(68.0, 12.1, 4.0));
    // charred tree (cell 6,18, top y=8)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(-28.0, 8.3, 68.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(-28.0, 10.2, 68.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(-27.0, 10.58, 68.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(-28.85, 11.18, 68.1));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(-28.0, 9.95, 68.9));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(-28.0, 12.1, 68.0));
    // charred tree (cell 13,18, top y=8)
    parts.push(box(1.1, 0.6, 1.1, cTrunk).move(28.0, 8.3, 68.0));
    parts.push(box(0.8, 3.6, 0.8, cTrunk).move(28.0, 10.2, 68.0));
    parts.push(box(2.1, 0.55, 0.55, cBranch).move(29.0, 10.58, 68.0));
    parts.push(box(1.8, 0.55, 0.55, cBranch).move(27.15, 11.18, 68.1));
    parts.push(box(0.55, 0.5, 1.8, cBranch).move(28.0, 9.95, 68.9));
    parts.push(box(0.7, 0.5, 0.7, cEmber).move(28.0, 12.1, 68.0));
    // magma rock (cell 1,5, top y=4)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(-68.0, 4.7, -36.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(-68.9, 5.35, -35.8));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(-66.85, 5.02, -36.2));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(-67.7, 5.59, -36.0));
    // magma rock (cell 6,1, top y=8)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(-28.0, 8.7, -68.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(-28.9, 9.35, -67.8));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(-26.85, 9.03, -68.2));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(-27.7, 9.6, -68.0));
    // magma rock (cell 12,2, top y=4)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(20.0, 4.7, -60.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(19.1, 5.35, -59.8));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(21.15, 5.02, -60.2));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(20.3, 5.59, -60.0));
    // magma rock (cell 16,1, top y=8)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(52.0, 8.7, -68.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(51.1, 9.35, -67.8));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(53.15, 9.03, -68.2));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(52.3, 9.6, -68.0));
    // magma rock (cell 18,7, top y=4)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(68.0, 4.7, -20.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(67.1, 5.35, -19.8));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(69.15, 5.02, -20.2));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(68.3, 5.59, -20.0));
    // magma rock (cell 1,10, top y=12)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(-68.0, 12.7, 4.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(-68.9, 13.35, 4.2));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(-66.85, 13.03, 3.8));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(-67.7, 13.6, 4.0));
    // magma rock (cell 6,16, top y=8)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(-28.0, 8.7, 52.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(-28.9, 9.35, 52.2));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(-26.85, 9.03, 51.8));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(-27.7, 9.6, 52.0));
    // magma rock (cell 14,17, top y=4)
    parts.push(box(2.7, 1.4, 2.4, cMain).move(36.0, 4.7, 60.0));
    parts.push(box(1.7, 1.1, 1.8, cMid).move(35.1, 5.35, 60.2));
    parts.push(box(1.2, 0.85, 1.2, cMain).move(37.15, 5.02, 59.8));
    parts.push(box(0.55, 0.35, 1.3, cCrack).move(36.3, 5.59, 60.0));
    // basalt ruin pillar (cell 6,3, top y=8)
    parts.push(box(2.6, 0.8, 2.6, cDark).move(-28.0, 8.4, -52.0));
    parts.push(box(1.7, 3.4, 1.7, cMain).move(-28.0, 10.4, -52.0));
    parts.push(box(1.95, 0.4, 1.95, cEmber).move(-28.0, 10.6, -52.0));
    parts.push(box(2.2, 0.6, 2.2, cMid).move(-28.0, 12.4, -52.0));
    // basalt ruin pillar (cell 10,1, top y=8)
    parts.push(box(2.6, 0.8, 2.6, cDark).move(4.0, 8.4, -68.0));
    parts.push(box(1.7, 3.0, 1.7, cMain).move(4.0, 10.2, -68.0));
    parts.push(box(1.95, 0.4, 1.95, cEmber).move(4.0, 10.4, -68.0));
    parts.push(box(2.2, 0.6, 2.2, cMid).move(4.0, 12.0, -68.0));
    // basalt ruin pillar (cell 12,4, top y=4)
    parts.push(box(2.6, 0.8, 2.6, cDark).move(20.0, 4.4, -44.0));
    parts.push(box(1.7, 3.6, 1.7, cMain).move(20.0, 6.5, -44.0));
    parts.push(box(1.95, 0.4, 1.95, cEmber).move(20.0, 6.7, -44.0));
    parts.push(box(2.2, 0.6, 2.2, cMid).move(20.0, 8.6, -44.0));
    // basalt ruin pillar (cell 3,15, top y=4)
    parts.push(box(2.6, 0.8, 2.6, cDark).move(-52.0, 4.4, 44.0));
    parts.push(box(1.7, 3.2, 1.7, cMain).move(-52.0, 6.3, 44.0));
    parts.push(box(1.95, 0.4, 1.95, cEmber).move(-52.0, 6.5, 44.0));
    parts.push(box(2.2, 0.6, 2.2, cMid).move(-52.0, 8.2, 44.0));
    // basalt ruin pillar (cell 11,16, top y=4)
    parts.push(box(2.6, 0.8, 2.6, cDark).move(12.0, 4.4, 52.0));
    parts.push(box(1.7, 3.5, 1.7, cMain).move(12.0, 6.45, 52.0));
    parts.push(box(1.95, 0.4, 1.95, cEmber).move(12.0, 6.65, 52.0));
    parts.push(box(2.2, 0.6, 2.2, cMid).move(12.0, 8.5, 52.0));
    // ember vent (cell 3,5, top y=4)
    parts.push(box(2.2, 0.5, 2.0, cAsh).move(-52.0, 4.25, -36.0));
    parts.push(box(1.3, 0.7, 1.2, cEmber).move(-52.0, 4.7, -36.0));
    parts.push(box(0.7, 0.5, 0.7, cHot).move(-52.0, 5.2, -36.0));
    // ember vent (cell 6,12, top y=4)
    parts.push(box(2.2, 0.5, 2.0, cAsh).move(-28.0, 4.25, 20.0));
    parts.push(box(1.3, 0.7, 1.2, cEmber).move(-28.0, 4.7, 20.0));
    parts.push(box(0.7, 0.5, 0.7, cHot).move(-28.0, 5.2, 20.0));
    // ember vent (cell 13,12, top y=4)
    parts.push(box(2.2, 0.5, 2.0, cAsh).move(28.0, 4.25, 20.0));
    parts.push(box(1.3, 0.7, 1.2, cEmber).move(28.0, 4.7, 20.0));
    parts.push(box(0.7, 0.5, 0.7, cHot).move(28.0, 5.2, 20.0));
    // ember vent (cell 17,10, top y=8)
    parts.push(box(2.2, 0.5, 2.0, cAsh).move(60.0, 8.25, 4.0));
    parts.push(box(1.3, 0.7, 1.2, cEmber).move(60.0, 8.7, 4.0));
    parts.push(box(0.7, 0.5, 0.7, cHot).move(60.0, 9.2, 4.0));
    // ember vent (cell 8,17, top y=8)
    parts.push(box(2.2, 0.5, 2.0, cAsh).move(-12.0, 8.25, 60.0));
    parts.push(box(1.3, 0.7, 1.2, cEmber).move(-12.0, 8.7, 60.0));
    parts.push(box(0.7, 0.5, 0.7, cHot).move(-12.0, 9.2, 60.0));
    // ash mound (cell 1,4, top y=4)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(-68.0, 4.3, -44.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(-67.6, 4.73, -43.8));
    // ash mound (cell 4,4, top y=4)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(-44.0, 4.3, -44.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(-43.6, 4.73, -43.8));
    // ash mound (cell 10,5, top y=4)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(4.0, 4.3, -36.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(4.4, 4.73, -35.8));
    // ash mound (cell 1,14, top y=4)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(-68.0, 4.3, 36.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(-67.6, 4.73, 36.2));
    // ash mound (cell 5,18, top y=8)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(-36.0, 8.3, 68.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(-35.6, 8.72, 68.2));
    // ash mound (cell 9,18, top y=8)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(-4.0, 8.3, 68.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(-3.6, 8.72, 68.2));
    // ash mound (cell 18,2, top y=4)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(68.0, 4.3, -60.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(68.4, 4.73, -59.8));
    // ash mound (cell 17,12, top y=8)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(60.0, 8.3, 20.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(60.4, 8.72, 20.2));
    // ash mound (cell 13,15, top y=4)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(28.0, 4.3, 44.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(28.4, 4.73, 44.2));
    // ash mound (cell 13,7, top y=4)
    parts.push(box(3.4, 0.6, 2.6, cAsh).move(28.0, 4.3, -20.0));
    parts.push(box(2.2, 0.55, 1.8, cAshLight).move(28.4, 4.73, -19.8));
    // basalt path tile (cell 1,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-68.0, 4.08, -28.0));
    // basalt path tile (cell 2,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-60.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-59.3, 4.13, -28.5));
    // basalt path tile (cell 3,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-52.0, 4.08, -28.0));
    // basalt path tile (cell 4,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-44.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-43.3, 4.13, -28.5));
    // basalt path tile (cell 5,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-36.0, 4.08, -28.0));
    // basalt path tile (cell 6,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-28.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-27.3, 4.13, -28.5));
    // basalt path tile (cell 7,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-20.0, 4.08, -28.0));
    // basalt path tile (cell 8,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-12.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-11.3, 4.13, -28.5));
    // basalt path tile (cell 9,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-4.0, 4.08, -28.0));
    // basalt path tile (cell 10,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(4.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(4.7, 4.13, -28.5));
    // basalt path tile (cell 1,7)
    parts.push(box(3.2, 0.16, 6.8, cPath).move(-68.0, 12.08, -20.0));
    parts.push(box(1.76, 0.22, 3.4, cPathDark).move(-67.3, 12.13, -20.5));
    // basalt path tile (cell 2,7)
    parts.push(box(3.2, 0.16, 6.8, cPath).move(-60.0, 12.08, -20.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-49.8, 4.18, -38.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -34.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-9.8, 4.18, -22.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -18.0));
    join(parts).named(ID)
}
