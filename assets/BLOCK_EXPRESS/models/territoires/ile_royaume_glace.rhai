// BLOCK EXPRESS — Île Royaume glacé, voxel terrain rebuilt with GeoMeshy (Rhai).
// 20 x 20 grid, cell 8 studs, 1 unit = 1 stud, Y up, base y=0; silhouette from BiomeDefs.heightPlan.
const TITLE = "BLOCK EXPRESS — Île Royaume glacé";
const STYLE = "studio";
const EXPECT = #{ width: [150, 175], depth: [150, 175], height: [10, 26] };
const LEVELS = [2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 2, 2, 2, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 2, 1, 1, 1, 1, 2, 2, 2, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 2, 1, 0, 1, 1, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2];
const ID = "ile_royaume_glace";

fn build() {
    let parts = [];
    let lowA = hx(0xE4F0FA);
    let lowB = hx(0xD4E6F4);
    let high = hx(0xBAD6F0);
    let high2 = hx(0x90B2D6);
    let rim = hx(0x5A78A0);
    let dock = hx(0xAAC4DC);
    let dockDark = hx(0x6A5038);
    let water = hx(0x84E0F6);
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
    let cTrunk = hx(0x6E8AA8);
    let cTrunkDark = hx(0x4E6888);
    let cPine = hx(0x4F8A88);
    let cPineDark = hx(0x3A6C74);
    let cSnowA = hx(0xF4FAFF);
    let cSnowB = hx(0xD6EAFA);
    let cSnowC = hx(0xBFDCF4);
    let cSnowShade = hx(0xA4C8E8);
    let cIceA = hx(0x7FD8F8);
    let cIceB = hx(0xB8EEFF);
    let cIceC = hx(0xE8FCFF);
    let cIceDeep = hx(0x4FA5C8);
    let cAurora = hx(0x9CFFE0);
    let cAurora2 = hx(0xC8B4FF);
    let cRockA = hx(0x7E98B4);
    let cRockB = hx(0xA6BDD6);
    let cRockLight = hx(0xD2E4F4);
    let cWater = hx(0x9BE4F8);
    let cWaterLight = hx(0xE0FBFF);
    let cPondIce = hx(0x9BE4F8);
    let cPondLight = hx(0xE0FBFF);
    let cBorder = hx(0xC2DCF0);
    let cBorder2 = hx(0x8FB2D0);
    let cLily = hx(0xFFFFFF);
    let cLotus = hx(0xB8EEFF);
    let cSparkle = hx(0xFFFFFF);
    let cA = hx(0xF4FAFF);
    let cB = hx(0xC6E2F6);
    let cC = hx(0x9AC6E8);
    let cPath = hx(0xD8E8F4);
    let cPathDark = hx(0xA9C4DC);
    let cSlab = hx(0x8FB2D0);
    // Path from the west dock toward the central clearing.
    // snow pine (cell 0,0, top y=12)
    parts.push(box(1.72, 0.66, 1.72, cTrunkDark).move(-76.0, 12.33, -76.0));
    parts.push(box(1.19, 2.9, 1.19, cTrunk).move(-76.0, 13.85, -76.0));
    parts.push(box(5.15, 1.65, 5.15, cPineDark).move(-76.0, 14.8, -76.0));
    parts.push(box(3.96, 1.52, 3.96, cPine).move(-76.0, 16.26, -76.0));
    parts.push(box(2.9, 1.45, 2.9, cPineDark).move(-76.0, 17.68, -76.0));
    parts.push(box(1.85, 1.32, 1.85, cPine).move(-76.0, 19.0, -76.0));
    parts.push(box(0.92, 1.25, 0.92, cSnowA).move(-76.0, 20.15, -76.0));
    parts.push(box(3.17, 0.46, 3.17, cSnowB).move(-76.0, 16.79, -76.0));
    // snow pine (cell 19,0, top y=12)
    parts.push(box(1.72, 0.66, 1.72, cTrunkDark).move(76.0, 12.33, -76.0));
    parts.push(box(1.19, 2.9, 1.19, cTrunk).move(76.0, 13.85, -76.0));
    parts.push(box(5.15, 1.65, 5.15, cPineDark).move(76.0, 14.8, -76.0));
    parts.push(box(3.96, 1.52, 3.96, cPine).move(76.0, 16.26, -76.0));
    parts.push(box(2.9, 1.45, 2.9, cPineDark).move(76.0, 17.68, -76.0));
    parts.push(box(1.85, 1.32, 1.85, cPine).move(76.0, 19.0, -76.0));
    parts.push(box(0.92, 1.25, 0.92, cSnowA).move(76.0, 20.15, -76.0));
    parts.push(box(3.17, 0.46, 3.17, cSnowB).move(76.0, 16.79, -76.0));
    // snow pine (cell 0,19, top y=12)
    parts.push(box(1.72, 0.66, 1.72, cTrunkDark).move(-76.0, 12.33, 76.0));
    parts.push(box(1.19, 2.9, 1.19, cTrunk).move(-76.0, 13.85, 76.0));
    parts.push(box(5.15, 1.65, 5.15, cPineDark).move(-76.0, 14.8, 76.0));
    parts.push(box(3.96, 1.52, 3.96, cPine).move(-76.0, 16.26, 76.0));
    parts.push(box(2.9, 1.45, 2.9, cPineDark).move(-76.0, 17.68, 76.0));
    parts.push(box(1.85, 1.32, 1.85, cPine).move(-76.0, 19.0, 76.0));
    parts.push(box(0.92, 1.25, 0.92, cSnowA).move(-76.0, 20.15, 76.0));
    parts.push(box(3.17, 0.46, 3.17, cSnowB).move(-76.0, 16.79, 76.0));
    // snow pine (cell 19,19, top y=12)
    parts.push(box(1.72, 0.66, 1.72, cTrunkDark).move(76.0, 12.33, 76.0));
    parts.push(box(1.19, 2.9, 1.19, cTrunk).move(76.0, 13.85, 76.0));
    parts.push(box(5.15, 1.65, 5.15, cPineDark).move(76.0, 14.8, 76.0));
    parts.push(box(3.96, 1.52, 3.96, cPine).move(76.0, 16.26, 76.0));
    parts.push(box(2.9, 1.45, 2.9, cPineDark).move(76.0, 17.68, 76.0));
    parts.push(box(1.85, 1.32, 1.85, cPine).move(76.0, 19.0, 76.0));
    parts.push(box(0.92, 1.25, 0.92, cSnowA).move(76.0, 20.15, 76.0));
    parts.push(box(3.17, 0.46, 3.17, cSnowB).move(76.0, 16.79, 76.0));
    // snow pine (cell 4,0, top y=8)
    parts.push(box(1.48, 0.57, 1.48, cTrunkDark).move(-44.0, 8.29, -76.0));
    parts.push(box(1.03, 2.51, 1.03, cTrunk).move(-44.0, 9.6, -76.0));
    parts.push(box(4.45, 1.42, 4.45, cPineDark).move(-44.0, 10.42, -76.0));
    parts.push(box(3.42, 1.31, 3.42, cPine).move(-44.0, 11.68, -76.0));
    parts.push(box(2.51, 1.25, 2.51, cPineDark).move(-44.0, 12.9, -76.0));
    parts.push(box(1.6, 1.14, 1.6, cPine).move(-44.0, 14.04, -76.0));
    parts.push(box(0.8, 1.08, 0.8, cSnowA).move(-44.0, 15.04, -76.0));
    parts.push(box(2.74, 0.4, 2.74, cSnowB).move(-44.0, 12.13, -76.0));
    // snow pine (cell 9,0, top y=8)
    parts.push(box(1.43, 0.55, 1.43, cTrunkDark).move(-4.0, 8.28, -76.0));
    parts.push(box(0.99, 2.42, 0.99, cTrunk).move(-4.0, 9.54, -76.0));
    parts.push(box(4.29, 1.38, 4.29, cPineDark).move(-4.0, 10.34, -76.0));
    parts.push(box(3.3, 1.26, 3.3, cPine).move(-4.0, 11.55, -76.0));
    parts.push(box(2.42, 1.21, 2.42, cPineDark).move(-4.0, 12.73, -76.0));
    parts.push(box(1.54, 1.1, 1.54, cPine).move(-4.0, 13.83, -76.0));
    parts.push(box(0.77, 1.04, 0.77, cSnowA).move(-4.0, 14.79, -76.0));
    parts.push(box(2.64, 0.39, 2.64, cSnowB).move(-4.0, 11.99, -76.0));
    // snow pine (cell 14,0, top y=8)
    parts.push(box(1.48, 0.57, 1.48, cTrunkDark).move(36.0, 8.29, -76.0));
    parts.push(box(1.03, 2.51, 1.03, cTrunk).move(36.0, 9.6, -76.0));
    parts.push(box(4.45, 1.42, 4.45, cPineDark).move(36.0, 10.42, -76.0));
    parts.push(box(3.42, 1.31, 3.42, cPine).move(36.0, 11.68, -76.0));
    parts.push(box(2.51, 1.25, 2.51, cPineDark).move(36.0, 12.9, -76.0));
    parts.push(box(1.6, 1.14, 1.6, cPine).move(36.0, 14.04, -76.0));
    parts.push(box(0.8, 1.08, 0.8, cSnowA).move(36.0, 15.04, -76.0));
    parts.push(box(2.74, 0.4, 2.74, cSnowB).move(36.0, 12.13, -76.0));
    // snow pine (cell 0,3, top y=8)
    parts.push(box(1.46, 0.56, 1.46, cTrunkDark).move(-76.0, 8.28, -52.0));
    parts.push(box(1.01, 2.46, 1.01, cTrunk).move(-76.0, 9.57, -52.0));
    parts.push(box(4.37, 1.4, 4.37, cPineDark).move(-76.0, 10.38, -52.0));
    parts.push(box(3.36, 1.29, 3.36, cPine).move(-76.0, 11.61, -52.0));
    parts.push(box(2.46, 1.23, 2.46, cPineDark).move(-76.0, 12.82, -52.0));
    parts.push(box(1.57, 1.12, 1.57, cPine).move(-76.0, 13.94, -52.0));
    parts.push(box(0.78, 1.06, 0.78, cSnowA).move(-76.0, 14.92, -52.0));
    parts.push(box(2.69, 0.39, 2.69, cSnowB).move(-76.0, 12.06, -52.0));
    // snow pine (cell 0,10, top y=8)
    parts.push(box(1.48, 0.57, 1.48, cTrunkDark).move(-76.0, 8.29, 4.0));
    parts.push(box(1.03, 2.51, 1.03, cTrunk).move(-76.0, 9.6, 4.0));
    parts.push(box(4.45, 1.42, 4.45, cPineDark).move(-76.0, 10.42, 4.0));
    parts.push(box(3.42, 1.31, 3.42, cPine).move(-76.0, 11.68, 4.0));
    parts.push(box(2.51, 1.25, 2.51, cPineDark).move(-76.0, 12.9, 4.0));
    parts.push(box(1.6, 1.14, 1.6, cPine).move(-76.0, 14.04, 4.0));
    parts.push(box(0.8, 1.08, 0.8, cSnowA).move(-76.0, 15.04, 4.0));
    parts.push(box(2.74, 0.4, 2.74, cSnowB).move(-76.0, 12.13, 4.0));
    // snow pine (cell 0,15, top y=8)
    parts.push(box(1.46, 0.56, 1.46, cTrunkDark).move(-76.0, 8.28, 44.0));
    parts.push(box(1.01, 2.46, 1.01, cTrunk).move(-76.0, 9.57, 44.0));
    parts.push(box(4.37, 1.4, 4.37, cPineDark).move(-76.0, 10.38, 44.0));
    parts.push(box(3.36, 1.29, 3.36, cPine).move(-76.0, 11.61, 44.0));
    parts.push(box(2.46, 1.23, 2.46, cPineDark).move(-76.0, 12.82, 44.0));
    parts.push(box(1.57, 1.12, 1.57, cPine).move(-76.0, 13.94, 44.0));
    parts.push(box(0.78, 1.06, 0.78, cSnowA).move(-76.0, 14.92, 44.0));
    parts.push(box(2.69, 0.39, 2.69, cSnowB).move(-76.0, 12.06, 44.0));
    // snow pine (cell 19,5, top y=8)
    parts.push(box(1.46, 0.56, 1.46, cTrunkDark).move(76.0, 8.28, -36.0));
    parts.push(box(1.01, 2.46, 1.01, cTrunk).move(76.0, 9.57, -36.0));
    parts.push(box(4.37, 1.4, 4.37, cPineDark).move(76.0, 10.38, -36.0));
    parts.push(box(3.36, 1.29, 3.36, cPine).move(76.0, 11.61, -36.0));
    parts.push(box(2.46, 1.23, 2.46, cPineDark).move(76.0, 12.82, -36.0));
    parts.push(box(1.57, 1.12, 1.57, cPine).move(76.0, 13.94, -36.0));
    parts.push(box(0.78, 1.06, 0.78, cSnowA).move(76.0, 14.92, -36.0));
    parts.push(box(2.69, 0.39, 2.69, cSnowB).move(76.0, 12.06, -36.0));
    // snow pine (cell 19,12, top y=8)
    parts.push(box(1.48, 0.57, 1.48, cTrunkDark).move(76.0, 8.29, 20.0));
    parts.push(box(1.03, 2.51, 1.03, cTrunk).move(76.0, 9.6, 20.0));
    parts.push(box(4.45, 1.42, 4.45, cPineDark).move(76.0, 10.42, 20.0));
    parts.push(box(3.42, 1.31, 3.42, cPine).move(76.0, 11.68, 20.0));
    parts.push(box(2.51, 1.25, 2.51, cPineDark).move(76.0, 12.9, 20.0));
    parts.push(box(1.6, 1.14, 1.6, cPine).move(76.0, 14.04, 20.0));
    parts.push(box(0.8, 1.08, 0.8, cSnowA).move(76.0, 15.04, 20.0));
    parts.push(box(2.74, 0.4, 2.74, cSnowB).move(76.0, 12.13, 20.0));
    // snow pine (cell 19,17, top y=8)
    parts.push(box(1.43, 0.55, 1.43, cTrunkDark).move(76.0, 8.28, 60.0));
    parts.push(box(0.99, 2.42, 0.99, cTrunk).move(76.0, 9.54, 60.0));
    parts.push(box(4.29, 1.38, 4.29, cPineDark).move(76.0, 10.34, 60.0));
    parts.push(box(3.3, 1.26, 3.3, cPine).move(76.0, 11.55, 60.0));
    parts.push(box(2.42, 1.21, 2.42, cPineDark).move(76.0, 12.73, 60.0));
    parts.push(box(1.54, 1.1, 1.54, cPine).move(76.0, 13.83, 60.0));
    parts.push(box(0.77, 1.04, 0.77, cSnowA).move(76.0, 14.79, 60.0));
    parts.push(box(2.64, 0.39, 2.64, cSnowB).move(76.0, 11.99, 60.0));
    // snow pine (cell 5,19, top y=8)
    parts.push(box(1.48, 0.57, 1.48, cTrunkDark).move(-36.0, 8.29, 76.0));
    parts.push(box(1.03, 2.51, 1.03, cTrunk).move(-36.0, 9.6, 76.0));
    parts.push(box(4.45, 1.42, 4.45, cPineDark).move(-36.0, 10.42, 76.0));
    parts.push(box(3.42, 1.31, 3.42, cPine).move(-36.0, 11.68, 76.0));
    parts.push(box(2.51, 1.25, 2.51, cPineDark).move(-36.0, 12.9, 76.0));
    parts.push(box(1.6, 1.14, 1.6, cPine).move(-36.0, 14.04, 76.0));
    parts.push(box(0.8, 1.08, 0.8, cSnowA).move(-36.0, 15.04, 76.0));
    parts.push(box(2.74, 0.4, 2.74, cSnowB).move(-36.0, 12.13, 76.0));
    // snow pine (cell 11,19, top y=8)
    parts.push(box(1.43, 0.55, 1.43, cTrunkDark).move(12.0, 8.28, 76.0));
    parts.push(box(0.99, 2.42, 0.99, cTrunk).move(12.0, 9.54, 76.0));
    parts.push(box(4.29, 1.38, 4.29, cPineDark).move(12.0, 10.34, 76.0));
    parts.push(box(3.3, 1.26, 3.3, cPine).move(12.0, 11.55, 76.0));
    parts.push(box(2.42, 1.21, 2.42, cPineDark).move(12.0, 12.73, 76.0));
    parts.push(box(1.54, 1.1, 1.54, cPine).move(12.0, 13.83, 76.0));
    parts.push(box(0.77, 1.04, 0.77, cSnowA).move(12.0, 14.79, 76.0));
    parts.push(box(2.64, 0.39, 2.64, cSnowB).move(12.0, 11.99, 76.0));
    // snow pine (cell 15,19, top y=8)
    parts.push(box(1.48, 0.57, 1.48, cTrunkDark).move(44.0, 8.29, 76.0));
    parts.push(box(1.03, 2.51, 1.03, cTrunk).move(44.0, 9.6, 76.0));
    parts.push(box(4.45, 1.42, 4.45, cPineDark).move(44.0, 10.42, 76.0));
    parts.push(box(3.42, 1.31, 3.42, cPine).move(44.0, 11.68, 76.0));
    parts.push(box(2.51, 1.25, 2.51, cPineDark).move(44.0, 12.9, 76.0));
    parts.push(box(1.6, 1.14, 1.6, cPine).move(44.0, 14.04, 76.0));
    parts.push(box(0.8, 1.08, 0.8, cSnowA).move(44.0, 15.04, 76.0));
    parts.push(box(2.74, 0.4, 2.74, cSnowB).move(44.0, 12.13, 76.0));
    // snow pine (cell 13,3, top y=4)
    parts.push(box(1.4, 0.54, 1.4, cTrunkDark).move(28.0, 4.27, -52.0));
    parts.push(box(0.97, 2.38, 0.97, cTrunk).move(28.0, 5.51, -52.0));
    parts.push(box(4.21, 1.35, 4.21, cPineDark).move(28.0, 6.29, -52.0));
    parts.push(box(3.24, 1.24, 3.24, cPine).move(28.0, 7.48, -52.0));
    parts.push(box(2.38, 1.19, 2.38, cPineDark).move(28.0, 8.64, -52.0));
    parts.push(box(1.51, 1.08, 1.51, cPine).move(28.0, 9.72, -52.0));
    parts.push(box(0.76, 1.03, 0.76, cSnowA).move(28.0, 10.67, -52.0));
    parts.push(box(2.59, 0.38, 2.59, cSnowB).move(28.0, 7.92, -52.0));
    // snow pine (cell 18,2, top y=8)
    parts.push(box(1.4, 0.54, 1.4, cTrunkDark).move(68.0, 8.27, -60.0));
    parts.push(box(0.97, 2.38, 0.97, cTrunk).move(68.0, 9.51, -60.0));
    parts.push(box(4.21, 1.35, 4.21, cPineDark).move(68.0, 10.3, -60.0));
    parts.push(box(3.24, 1.24, 3.24, cPine).move(68.0, 11.48, -60.0));
    parts.push(box(2.38, 1.19, 2.38, cPineDark).move(68.0, 12.64, -60.0));
    parts.push(box(1.51, 1.08, 1.51, cPine).move(68.0, 13.72, -60.0));
    parts.push(box(0.76, 1.03, 0.76, cSnowA).move(68.0, 14.67, -60.0));
    parts.push(box(2.59, 0.38, 2.59, cSnowB).move(68.0, 11.92, -60.0));
    // snow pine (cell 15,3, top y=12)
    parts.push(box(1.37, 0.53, 1.37, cTrunkDark).move(44.0, 12.26, -52.0));
    parts.push(box(0.95, 2.31, 0.95, cTrunk).move(44.0, 13.47, -52.0));
    parts.push(box(4.09, 1.31, 4.09, cPineDark).move(44.0, 14.23, -52.0));
    parts.push(box(3.15, 1.21, 3.15, cPine).move(44.0, 15.39, -52.0));
    parts.push(box(2.31, 1.16, 2.31, cPineDark).move(44.0, 16.52, -52.0));
    parts.push(box(1.47, 1.05, 1.47, cPine).move(44.0, 17.56, -52.0));
    parts.push(box(0.73, 1.0, 0.73, cSnowA).move(44.0, 18.48, -52.0));
    parts.push(box(2.52, 0.37, 2.52, cSnowB).move(44.0, 15.81, -52.0));
    // snow pine (cell 16,2, top y=8)
    parts.push(box(1.37, 0.53, 1.37, cTrunkDark).move(52.0, 8.26, -60.0));
    parts.push(box(0.95, 2.31, 0.95, cTrunk).move(52.0, 9.47, -60.0));
    parts.push(box(4.09, 1.31, 4.09, cPineDark).move(52.0, 10.23, -60.0));
    parts.push(box(3.15, 1.21, 3.15, cPine).move(52.0, 11.39, -60.0));
    parts.push(box(2.31, 1.16, 2.31, cPineDark).move(52.0, 12.52, -60.0));
    parts.push(box(1.47, 1.05, 1.47, cPine).move(52.0, 13.56, -60.0));
    parts.push(box(0.73, 1.0, 0.73, cSnowA).move(52.0, 14.48, -60.0));
    parts.push(box(2.52, 0.37, 2.52, cSnowB).move(52.0, 11.81, -60.0));
    // snow pine (cell 14,16, top y=12)
    parts.push(box(1.37, 0.53, 1.37, cTrunkDark).move(36.0, 12.26, 52.0));
    parts.push(box(0.95, 2.31, 0.95, cTrunk).move(36.0, 13.47, 52.0));
    parts.push(box(4.09, 1.31, 4.09, cPineDark).move(36.0, 14.23, 52.0));
    parts.push(box(3.15, 1.21, 3.15, cPine).move(36.0, 15.39, 52.0));
    parts.push(box(2.31, 1.16, 2.31, cPineDark).move(36.0, 16.52, 52.0));
    parts.push(box(1.47, 1.05, 1.47, cPine).move(36.0, 17.56, 52.0));
    parts.push(box(0.73, 1.0, 0.73, cSnowA).move(36.0, 18.48, 52.0));
    parts.push(box(2.52, 0.37, 2.52, cSnowB).move(36.0, 15.81, 52.0));
    // snow pine (cell 16,16, top y=12)
    parts.push(box(1.37, 0.53, 1.37, cTrunkDark).move(52.0, 12.26, 52.0));
    parts.push(box(0.95, 2.31, 0.95, cTrunk).move(52.0, 13.47, 52.0));
    parts.push(box(4.09, 1.31, 4.09, cPineDark).move(52.0, 14.23, 52.0));
    parts.push(box(3.15, 1.21, 3.15, cPine).move(52.0, 15.39, 52.0));
    parts.push(box(2.31, 1.16, 2.31, cPineDark).move(52.0, 16.52, 52.0));
    parts.push(box(1.47, 1.05, 1.47, cPine).move(52.0, 17.56, 52.0));
    parts.push(box(0.73, 1.0, 0.73, cSnowA).move(52.0, 18.48, 52.0));
    parts.push(box(2.52, 0.37, 2.52, cSnowB).move(52.0, 15.81, 52.0));
    // ice spire cluster (cell 0,6, top y=8)
    parts.push(box(3.22, 1.03, 2.76, cIceDeep).move(-76.0, 8.52, -28.0));
    parts.push(box(1.38, 5.29, 1.26, cIceA).move(-76.0, 11.28, -28.0));
    parts.push(box(0.92, 1.09, 0.92, cIceC).move(-75.94, 14.47, -28.0));
    parts.push(box(0.92, 3.28, 0.92, cIceB).move(-77.27, 10.16, -27.83));
    parts.push(box(0.57, 0.71, 0.57, cIceC).move(-77.27, 12.15, -27.83));
    parts.push(box(0.8, 2.38, 0.8, cIceA).move(-74.79, 9.65, -28.17));
    parts.push(box(0.52, 0.6, 0.52, cIceC).move(-74.79, 11.14, -28.17));
    parts.push(box(0.63, 1.69, 0.63, cIceB).move(-75.89, 9.36, -26.85));
    // ice spire cluster (cell 0,13, top y=8)
    parts.push(box(2.8, 0.9, 2.4, cIceDeep).move(-76.0, 8.45, 28.0));
    parts.push(box(1.2, 4.2, 1.1, cIceA).move(-76.0, 10.65, 28.0));
    parts.push(box(0.8, 0.95, 0.8, cIceC).move(-75.95, 13.22, 28.0));
    parts.push(box(0.8, 2.6, 0.8, cIceB).move(-77.1, 9.75, 28.15));
    parts.push(box(0.5, 0.62, 0.5, cIceC).move(-77.1, 11.36, 28.15));
    parts.push(box(0.7, 1.89, 0.7, cIceA).move(-74.95, 9.35, 27.85));
    parts.push(box(0.45, 0.52, 0.45, cIceC).move(-74.95, 10.55, 27.85));
    parts.push(box(0.55, 1.34, 0.55, cIceB).move(-75.9, 9.12, 29.0));
    // ice spire cluster (cell 19,2, top y=8)
    parts.push(box(3.08, 0.99, 2.64, cIceDeep).move(76.0, 8.49, -60.0));
    parts.push(box(1.32, 4.84, 1.21, cIceA).move(76.0, 11.03, -60.0));
    parts.push(box(0.88, 1.04, 0.88, cIceC).move(76.06, 13.97, -60.0));
    parts.push(box(0.88, 3.0, 0.88, cIceB).move(74.79, 10.0, -59.84));
    parts.push(box(0.55, 0.68, 0.55, cIceC).move(74.79, 11.84, -59.84));
    parts.push(box(0.77, 2.18, 0.77, cIceA).move(77.16, 9.53, -60.16));
    parts.push(box(0.5, 0.57, 0.5, cIceC).move(77.16, 10.9, -60.16));
    parts.push(box(0.61, 1.55, 0.61, cIceB).move(76.11, 9.27, -58.9));
    // ice spire cluster (cell 19,9, top y=8)
    parts.push(box(3.22, 1.03, 2.76, cIceDeep).move(76.0, 8.52, -4.0));
    parts.push(box(1.38, 5.75, 1.26, cIceA).move(76.0, 11.51, -4.0));
    parts.push(box(0.92, 1.09, 0.92, cIceC).move(76.06, 14.93, -4.0));
    parts.push(box(0.92, 3.56, 0.92, cIceB).move(74.73, 10.3, -3.83));
    parts.push(box(0.57, 0.71, 0.57, cIceC).move(74.73, 12.44, -3.83));
    parts.push(box(0.8, 2.59, 0.8, cIceA).move(77.21, 9.75, -4.17));
    parts.push(box(0.52, 0.6, 0.52, cIceC).move(77.21, 11.35, -4.17));
    parts.push(box(0.63, 1.84, 0.63, cIceB).move(76.11, 9.44, -2.85));
    // ice spire cluster (cell 19,15, top y=8)
    parts.push(box(2.8, 0.9, 2.4, cIceDeep).move(76.0, 8.45, 44.0));
    parts.push(box(1.2, 4.0, 1.1, cIceA).move(76.0, 10.55, 44.0));
    parts.push(box(0.8, 0.95, 0.8, cIceC).move(76.05, 13.03, 44.0));
    parts.push(box(0.8, 2.48, 0.8, cIceB).move(74.9, 9.69, 44.15));
    parts.push(box(0.5, 0.62, 0.5, cIceC).move(74.9, 11.24, 44.15));
    parts.push(box(0.7, 1.8, 0.7, cIceA).move(77.05, 9.3, 43.85));
    parts.push(box(0.45, 0.52, 0.45, cIceC).move(77.05, 10.46, 43.85));
    parts.push(box(0.55, 1.28, 0.55, cIceB).move(76.1, 9.09, 45.0));
    // ice spire cluster (cell 2,4, top y=12)
    parts.push(box(2.8, 0.9, 2.4, cIceDeep).move(-60.0, 12.45, -44.0));
    parts.push(box(1.2, 4.0, 1.1, cIceA).move(-60.0, 14.55, -44.0));
    parts.push(box(0.8, 0.95, 0.8, cIceC).move(-59.95, 17.03, -44.0));
    parts.push(box(0.8, 2.48, 0.8, cIceB).move(-61.1, 13.69, -43.85));
    parts.push(box(0.5, 0.62, 0.5, cIceC).move(-61.1, 15.24, -43.85));
    parts.push(box(0.7, 1.8, 0.7, cIceA).move(-58.95, 13.3, -44.15));
    parts.push(box(0.45, 0.52, 0.45, cIceC).move(-58.95, 14.46, -44.15));
    parts.push(box(0.55, 1.28, 0.55, cIceB).move(-59.9, 13.09, -43.0));
    // ice spire cluster (cell 3,15, top y=4)
    parts.push(box(2.94, 0.95, 2.52, cIceDeep).move(-52.0, 4.47, 44.0));
    parts.push(box(1.26, 4.51, 1.16, cIceA).move(-52.0, 6.84, 44.0));
    parts.push(box(0.84, 1.0, 0.84, cIceC).move(-51.95, 9.59, 44.0));
    parts.push(box(0.84, 2.8, 0.84, cIceB).move(-53.16, 5.87, 44.16));
    parts.push(box(0.53, 0.65, 0.53, cIceC).move(-53.16, 7.6, 44.16));
    parts.push(box(0.73, 2.03, 0.73, cIceA).move(-50.9, 5.44, 43.84));
    parts.push(box(0.47, 0.55, 0.47, cIceC).move(-50.9, 6.72, 43.84));
    parts.push(box(0.58, 1.44, 0.58, cIceB).move(-51.9, 5.19, 45.05));
    // ice spire cluster (cell 13,16, top y=8)
    parts.push(box(2.94, 0.95, 2.52, cIceDeep).move(28.0, 8.47, 52.0));
    parts.push(box(1.26, 4.41, 1.16, cIceA).move(28.0, 10.78, 52.0));
    parts.push(box(0.84, 1.0, 0.84, cIceC).move(28.05, 13.49, 52.0));
    parts.push(box(0.84, 2.73, 0.84, cIceB).move(26.84, 9.84, 52.16));
    parts.push(box(0.53, 0.65, 0.53, cIceC).move(26.84, 11.53, 52.16));
    parts.push(box(0.73, 1.98, 0.73, cIceA).move(29.1, 9.41, 51.84));
    parts.push(box(0.47, 0.55, 0.47, cIceC).move(29.1, 10.68, 51.84));
    parts.push(box(0.58, 1.41, 0.58, cIceB).move(28.11, 9.18, 53.05));
    // ice spire cluster (cell 17,3, top y=12)
    parts.push(box(3.08, 0.99, 2.64, cIceDeep).move(60.0, 12.49, -52.0));
    parts.push(box(1.32, 4.95, 1.21, cIceA).move(60.0, 15.08, -52.0));
    parts.push(box(0.88, 1.04, 0.88, cIceC).move(60.05, 18.08, -52.0));
    parts.push(box(0.88, 3.07, 0.88, cIceB).move(58.79, 14.03, -51.84));
    parts.push(box(0.55, 0.68, 0.55, cIceC).move(58.79, 15.9, -51.84));
    parts.push(box(0.77, 2.23, 0.77, cIceA).move(61.16, 13.55, -52.16));
    parts.push(box(0.5, 0.57, 0.5, cIceC).move(61.16, 14.95, -52.16));
    parts.push(box(0.61, 1.58, 0.61, cIceB).move(60.11, 13.29, -50.9));
    // ice spire cluster (cell 17,8, top y=4)
    parts.push(box(2.94, 0.95, 2.52, cIceDeep).move(60.0, 4.47, -12.0));
    parts.push(box(1.26, 4.2, 1.16, cIceA).move(60.0, 6.68, -12.0));
    parts.push(box(0.84, 1.0, 0.84, cIceC).move(60.05, 9.28, -12.0));
    parts.push(box(0.84, 2.6, 0.84, cIceB).move(58.84, 5.77, -11.84));
    parts.push(box(0.53, 0.65, 0.53, cIceC).move(58.84, 7.4, -11.84));
    parts.push(box(0.73, 1.89, 0.73, cIceA).move(61.1, 5.37, -12.16));
    parts.push(box(0.47, 0.55, 0.47, cIceC).move(61.1, 6.58, -12.16));
    parts.push(box(0.58, 1.34, 0.58, cIceB).move(60.1, 5.14, -10.95));
    // ice spire cluster (cell 7,1, top y=8)
    parts.push(box(2.8, 0.9, 2.4, cIceDeep).move(-20.0, 8.45, -68.0));
    parts.push(box(1.2, 4.1, 1.1, cIceA).move(-20.0, 10.6, -68.0));
    parts.push(box(0.8, 0.95, 0.8, cIceC).move(-19.95, 13.12, -68.0));
    parts.push(box(0.8, 2.54, 0.8, cIceB).move(-21.1, 9.72, -67.85));
    parts.push(box(0.5, 0.62, 0.5, cIceC).move(-21.1, 11.3, -67.85));
    parts.push(box(0.7, 1.84, 0.7, cIceA).move(-18.95, 9.32, -68.15));
    parts.push(box(0.45, 0.52, 0.45, cIceC).move(-18.95, 10.51, -68.15));
    parts.push(box(0.55, 1.31, 0.55, cIceB).move(-19.9, 9.11, -67.0));
    // ice spire cluster (cell 12,18, top y=8)
    parts.push(box(2.8, 0.9, 2.4, cIceDeep).move(20.0, 8.45, 68.0));
    parts.push(box(1.2, 3.8, 1.1, cIceA).move(20.0, 10.45, 68.0));
    parts.push(box(0.8, 0.95, 0.8, cIceC).move(20.05, 12.82, 68.0));
    parts.push(box(0.8, 2.36, 0.8, cIceB).move(18.9, 9.63, 68.15));
    parts.push(box(0.5, 0.62, 0.5, cIceC).move(18.9, 11.12, 68.15));
    parts.push(box(0.7, 1.71, 0.7, cIceA).move(21.05, 9.26, 67.85));
    parts.push(box(0.45, 0.52, 0.45, cIceC).move(21.05, 10.37, 67.85));
    parts.push(box(0.55, 1.22, 0.55, cIceB).move(20.1, 9.06, 69.0));
    // ice arch (cell 10,1, top y=8)
    parts.push(box(2.0, 0.8, 2.0, cIceDeep).move(1.8, 8.4, -68.0));
    parts.push(box(1.7, 4.3, 1.7, cIceA).move(1.8, 10.85, -68.0));
    parts.push(box(2.1, 0.45, 2.1, cIceB).move(1.8, 11.29, -68.0));
    parts.push(box(2.0, 0.8, 2.0, cIceDeep).move(6.2, 8.4, -68.0));
    parts.push(box(1.7, 4.3, 1.7, cIceA).move(6.2, 10.85, -68.0));
    parts.push(box(2.1, 0.45, 2.1, cIceB).move(6.2, 11.29, -68.0));
    parts.push(box(6.6, 0.9, 1.7, cIceDeep).move(4.0, 13.45, -68.0));
    parts.push(box(6.2, 0.35, 1.3, cIceB).move(4.0, 14.08, -68.0));
    parts.push(box(2.2, 0.8, 1.8, cSnowA).move(4.0, 14.65, -68.0));
    // ice arch (cell 8,16, top y=4)
    parts.push(box(2.0, 0.8, 2.0, cIceDeep).move(-14.2, 4.4, 52.0));
    parts.push(box(1.7, 4.3, 1.7, cIceA).move(-14.2, 6.85, 52.0));
    parts.push(box(2.1, 0.45, 2.1, cIceB).move(-14.2, 7.29, 52.0));
    parts.push(box(2.0, 0.8, 2.0, cIceDeep).move(-9.8, 4.4, 52.0));
    parts.push(box(1.7, 4.3, 1.7, cIceA).move(-9.8, 6.85, 52.0));
    parts.push(box(2.1, 0.45, 2.1, cIceB).move(-9.8, 7.29, 52.0));
    parts.push(box(6.6, 0.9, 1.7, cIceDeep).move(-12.0, 9.45, 52.0));
    parts.push(box(6.2, 0.35, 1.3, cIceB).move(-12.0, 10.08, 52.0));
    parts.push(box(2.2, 0.8, 1.8, cSnowA).move(-12.0, 10.65, 52.0));
    // frozen pond (cell 3,11, top y=4)
    parts.push(box(1.8, 0.6, 1.2, cBorder).move(-54.6, 4.3, 10.1));
    parts.push(box(1.6, 0.55, 1.1, cBorder2).move(-49.5, 4.28, 10.2));
    parts.push(box(1.7, 0.6, 1.2, cBorder).move(-54.5, 4.3, 13.8));
    parts.push(box(1.8, 0.55, 1.3, cBorder2).move(-49.4, 4.28, 13.9));
    parts.push(box(1.2, 0.6, 1.3, cBorder).move(-52.0, 4.3, 9.5));
    parts.push(box(1.3, 0.55, 1.2, cBorder2).move(-51.9, 4.28, 14.5));
    parts.push(box(5.2, 0.26, 4.2, cPondIce).move(-52.0, 4.21, 12.0));
    parts.push(box(3.0, 0.3, 1.8, cPondLight).move(-51.4, 4.27, 13.2));
    parts.push(box(1.6, 0.28, 1.2, cPondLight).move(-53.5, 4.28, 10.8));
    parts.push(box(1.0, 0.16, 1.0, cLily).move(-53.0, 4.44, 11.2));
    parts.push(box(0.42, 0.26, 0.42, cLotus).move(-51.4, 4.57, 12.7));
    parts.push(box(0.35, 0.22, 0.35, cSparkle).move(-52.4, 4.51, 12.9));
    parts.push(box(1.8, 0.3, 0.45, cIceDeep).move(-51.6, 4.45, 11.1));
    parts.push(box(1.4, 0.3, 0.4, cPondLight).move(-53.5, 4.45, 13.1));
    // aurora crystals (cell 3,8, top y=4)
    parts.push(box(2.2, 0.7, 1.9, cRockA).move(-52.0, 4.35, -12.0));
    parts.push(box(0.75, 2.9, 0.75, cAurora).move(-52.6, 5.95, -11.9));
    parts.push(box(0.5, 0.6, 0.5, cIceC).move(-52.6, 7.7, -11.9));
    parts.push(box(0.65, 2.3, 0.65, cAurora2).move(-51.45, 5.6, -12.15));
    parts.push(box(0.44, 0.5, 0.44, cIceC).move(-51.45, 7.0, -12.15));
    parts.push(box(0.5, 1.6, 0.5, cIceB).move(-51.9, 5.25, -11.15));
    // aurora crystals (cell 4,13, top y=4)
    parts.push(box(2.2, 0.7, 1.9, cRockA).move(-44.0, 4.35, 28.0));
    parts.push(box(0.75, 2.9, 0.75, cAurora).move(-44.6, 5.95, 28.1));
    parts.push(box(0.5, 0.6, 0.5, cIceC).move(-44.6, 7.7, 28.1));
    parts.push(box(0.65, 2.3, 0.65, cAurora2).move(-43.45, 5.6, 27.85));
    parts.push(box(0.44, 0.5, 0.44, cIceC).move(-43.45, 7.0, 27.85));
    parts.push(box(0.5, 1.6, 0.5, cIceB).move(-43.9, 5.25, 28.85));
    // aurora crystals (cell 16,1, top y=8)
    parts.push(box(2.2, 0.7, 1.9, cRockA).move(52.0, 8.35, -68.0));
    parts.push(box(0.75, 2.9, 0.75, cAurora).move(51.4, 9.95, -67.9));
    parts.push(box(0.5, 0.6, 0.5, cIceC).move(51.4, 11.7, -67.9));
    parts.push(box(0.65, 2.3, 0.65, cAurora2).move(52.55, 9.6, -68.15));
    parts.push(box(0.44, 0.5, 0.44, cIceC).move(52.55, 11.0, -68.15));
    parts.push(box(0.5, 1.6, 0.5, cIceB).move(52.1, 9.25, -67.15));
    // aurora crystals (cell 8,17, top y=4)
    parts.push(box(2.2, 0.7, 1.9, cRockA).move(-12.0, 4.35, 60.0));
    parts.push(box(0.75, 2.9, 0.75, cAurora).move(-12.6, 5.95, 60.1));
    parts.push(box(0.5, 0.6, 0.5, cIceC).move(-12.6, 7.7, 60.1));
    parts.push(box(0.65, 2.3, 0.65, cAurora2).move(-11.45, 5.6, 59.85));
    parts.push(box(0.44, 0.5, 0.44, cIceC).move(-11.45, 7.0, 59.85));
    parts.push(box(0.5, 1.6, 0.5, cIceB).move(-11.9, 5.25, 60.85));
    // aurora crystals (cell 18,7, top y=4)
    parts.push(box(2.2, 0.7, 1.9, cRockA).move(68.0, 4.35, -20.0));
    parts.push(box(0.75, 2.9, 0.75, cAurora).move(67.4, 5.95, -19.9));
    parts.push(box(0.5, 0.6, 0.5, cIceC).move(67.4, 7.7, -19.9));
    parts.push(box(0.65, 2.3, 0.65, cAurora2).move(68.55, 5.6, -20.15));
    parts.push(box(0.44, 0.5, 0.44, cIceC).move(68.55, 7.0, -20.15));
    parts.push(box(0.5, 1.6, 0.5, cIceB).move(68.1, 5.25, -19.15));
    // aurora crystals (cell 13,18, top y=8)
    parts.push(box(2.2, 0.7, 1.9, cRockA).move(28.0, 8.35, 68.0));
    parts.push(box(0.75, 2.9, 0.75, cAurora).move(27.4, 9.95, 68.1));
    parts.push(box(0.5, 0.6, 0.5, cIceC).move(27.4, 11.7, 68.1));
    parts.push(box(0.65, 2.3, 0.65, cAurora2).move(28.55, 9.6, 67.85));
    parts.push(box(0.44, 0.5, 0.44, cIceC).move(28.55, 11.0, 67.85));
    parts.push(box(0.5, 1.6, 0.5, cIceB).move(28.1, 9.25, 68.85));
    // snow drift (cell 3,2, top y=12)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(-52.0, 12.25, -60.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(-51.35, 12.63, -59.7));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(-52.75, 13.0, -60.2));
    // snow drift (cell 4,5, top y=8)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(-44.0, 8.25, -36.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(-43.35, 8.63, -35.7));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(-44.75, 9.0, -36.2));
    // snow drift (cell 7,2, top y=4)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(-20.0, 4.25, -60.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(-19.35, 4.63, -59.7));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(-20.75, 5.0, -60.2));
    // snow drift (cell 10,2, top y=4)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(4.0, 4.25, -60.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(4.65, 4.63, -59.7));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(3.25, 5.0, -60.2));
    // snow drift (cell 11,5, top y=4)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(12.0, 4.25, -36.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(12.65, 4.63, -35.7));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(11.25, 5.0, -36.2));
    // snow drift (cell 14,1, top y=8)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(36.0, 8.25, -68.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(36.65, 8.63, -67.7));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(35.25, 9.0, -68.2));
    // snow drift (cell 5,16, top y=8)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(-36.0, 8.25, 52.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(-35.35, 8.63, 52.3));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(-36.75, 9.0, 51.8));
    // snow drift (cell 2,17, top y=8)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(-60.0, 8.25, 60.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(-59.35, 8.63, 60.3));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(-60.75, 9.0, 59.8));
    // snow drift (cell 18,4, top y=8)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(68.0, 8.25, -44.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(68.65, 8.63, -43.7));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(67.25, 9.0, -44.2));
    // snow drift (cell 18,11, top y=12)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(68.0, 12.25, 12.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(68.65, 12.63, 12.3));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(67.25, 13.0, 11.8));
    // snow drift (cell 9,17, top y=4)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(-4.0, 4.25, 60.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(-3.35, 4.63, 60.3));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(-4.75, 5.0, 59.8));
    // snow drift (cell 18,14, top y=12)
    parts.push(box(3.8, 0.5, 2.6, cSnowA).move(68.0, 12.25, 36.0));
    parts.push(box(2.5, 0.45, 1.9, cSnowC).move(68.65, 12.63, 36.3));
    parts.push(box(1.6, 0.4, 1.3, cSnowA).move(67.25, 13.0, 35.8));
    // frost rock (cell 1,9, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-68.0, 8.95, -4.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-69.0, 9.45, -3.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-66.7, 9.07, -4.2));
    parts.push(box(1.9, 0.35, 1.6, cSnowA).move(-68.0, 10.08, -4.0));
    parts.push(box(1.1, 0.3, 1.0, cSnowA).move(-69.0, 10.25, -3.75));
    // frost rock (cell 1,16, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-68.0, 4.95, 52.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-69.0, 5.45, 52.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-66.7, 5.07, 51.8));
    parts.push(box(1.9, 0.35, 1.6, cSnowA).move(-68.0, 6.08, 52.0));
    parts.push(box(1.1, 0.3, 1.0, cSnowA).move(-69.0, 6.25, 52.25));
    // frost rock (cell 6,15, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-28.0, 4.95, 44.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-29.0, 5.45, 44.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-26.7, 5.07, 43.8));
    parts.push(box(1.9, 0.35, 1.6, cSnowA).move(-28.0, 6.08, 44.0));
    parts.push(box(1.1, 0.3, 1.0, cSnowA).move(-29.0, 6.25, 44.25));
    // frost rock (cell 13,2, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(28.0, 4.95, -60.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(27.0, 5.45, -59.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(29.3, 5.07, -60.2));
    parts.push(box(1.9, 0.35, 1.6, cSnowA).move(28.0, 6.08, -60.0));
    parts.push(box(1.1, 0.3, 1.0, cSnowA).move(27.0, 6.25, -59.75));
    // frost rock (cell 18,1, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(68.0, 8.95, -68.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(67.0, 9.45, -67.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(69.3, 9.07, -68.2));
    parts.push(box(1.9, 0.35, 1.6, cSnowA).move(68.0, 10.08, -68.0));
    parts.push(box(1.1, 0.3, 1.0, cSnowA).move(67.0, 10.25, -67.75));
    // frost rock (cell 18,13, top y=12)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(68.0, 12.95, 28.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(67.0, 13.45, 28.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(69.3, 13.07, 27.8));
    parts.push(box(1.9, 0.35, 1.6, cSnowA).move(68.0, 14.08, 28.0));
    parts.push(box(1.1, 0.3, 1.0, cSnowA).move(67.0, 14.25, 28.25));
    // snowy stone path tile (cell 1,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-68.0, 4.08, -28.0));
    // snowy stone path tile (cell 2,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-60.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-59.3, 4.13, -28.5));
    // snowy stone path tile (cell 3,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-52.0, 4.08, -28.0));
    // snowy stone path tile (cell 4,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-44.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-43.3, 4.13, -28.5));
    // snowy stone path tile (cell 5,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-36.0, 4.08, -28.0));
    // snowy stone path tile (cell 6,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-28.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-27.3, 4.13, -28.5));
    // snowy stone path tile (cell 7,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-20.0, 4.08, -28.0));
    // snowy stone path tile (cell 8,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-12.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-11.3, 4.13, -28.5));
    // snowy stone path tile (cell 9,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-4.0, 4.08, -28.0));
    // snowy stone path tile (cell 10,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(4.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(4.7, 4.13, -28.5));
    // snowy stone path tile (cell 1,7)
    parts.push(box(3.2, 0.16, 6.8, cPath).move(-68.0, 8.08, -20.0));
    parts.push(box(1.76, 0.22, 3.4, cPathDark).move(-67.3, 8.13, -20.5));
    // snowy stone path tile (cell 2,7)
    parts.push(box(3.2, 0.16, 6.8, cPath).move(-60.0, 8.08, -20.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-49.8, 8.18, -38.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -34.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-9.8, 4.18, -22.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -18.0));
    // ground accent (cell 1,1)
    parts.push(box(1.6, 0.5, 1.2, cSnowA).move(-67.3, 8.25, -67.65));
    parts.push(box(0.6, 0.8, 0.6, cSnowC).move(-66.8, 8.6, -67.55));
    parts.push(box(0.5, 0.65, 0.5, cIceB).move(-67.75, 8.52, -67.75));
    // ground accent (cell 1,11)
    parts.push(box(1.6, 0.5, 1.2, cSnowA).move(-67.3, 8.25, 12.35));
    parts.push(box(0.6, 0.8, 0.6, cSnowC).move(-66.8, 8.6, 12.45));
    parts.push(box(0.5, 0.65, 0.5, cIceB).move(-67.75, 8.52, 12.25));
    // ground accent (cell 2,2)
    parts.push(box(1.6, 0.5, 1.2, cSnowA).move(-59.65, 12.25, -60.35));
    parts.push(box(0.6, 0.8, 0.6, cSnowC).move(-59.15, 12.6, -60.25));
    parts.push(box(0.5, 0.65, 0.5, cIceB).move(-60.1, 12.52, -60.45));
    // ground accent (cell 3,3)
    parts.push(box(1.6, 0.5, 1.2, cSnowA).move(-52.0, 12.25, -51.3));
    parts.push(box(0.6, 0.8, 0.6, cSnowC).move(-51.5, 12.6, -51.2));
    parts.push(box(0.5, 0.65, 0.5, cIceB).move(-52.45, 12.52, -51.4));
    // ground accent (cell 3,18)
    parts.push(box(1.6, 0.5, 1.2, cSnowA).move(-52.0, 8.25, 68.7));
    parts.push(box(0.6, 0.8, 0.6, cSnowC).move(-51.5, 8.6, 68.8));
    parts.push(box(0.5, 0.65, 0.5, cIceB).move(-52.45, 8.52, 68.6));
    // ground accent (cell 4,4)
    parts.push(box(1.6, 0.5, 1.2, cSnowA).move(-44.35, 12.25, -44.0));
    parts.push(box(0.6, 0.8, 0.6, cSnowC).move(-43.85, 12.6, -43.9));
    parts.push(box(0.5, 0.65, 0.5, cIceB).move(-44.8, 12.52, -44.1));
    join(parts).named(ID)
}
