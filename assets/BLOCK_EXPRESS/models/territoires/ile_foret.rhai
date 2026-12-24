// BLOCK EXPRESS — Île Forêt de Sylve, voxel terrain rebuilt with GeoMeshy (Rhai).
// 20 x 20 grid, cell 8 studs, 1 unit = 1 stud, Y up, base y=0; silhouette from BiomeDefs.heightPlan.
const TITLE = "BLOCK EXPRESS — Île Forêt de Sylve";
const STYLE = "studio";
const EXPECT = #{ width: [150, 175], depth: [150, 175], height: [10, 26] };
const LEVELS = [2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2];
const ID = "ile_foret";

fn build() {
    let parts = [];
    let lowA = hx(0x60A85C);
    let lowB = hx(0x569A54);
    let high = hx(0x4C9254);
    let high2 = hx(0x8C9484);
    let rim = hx(0x3A4A3C);
    let dock = hx(0xA88C68);
    let dockDark = hx(0x6A5038);
    let water = hx(0x58BEC8);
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
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, -34.5));
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, -23.5));
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, -12.5));
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, -1.5));
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, 9.5));
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, 20.5));
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, 31.5));
    parts.push(box(6, 0.3, 10.5, water).move(48, 4.09, 42.5));
    parts.push(box(6, 7, 0.8, water).move(54, 7.3, 28));
    parts.push(box(2, 0.25, 5, water).move(58, 4.1, 24));
    parts.push(box(1.1, 0.7, 1.4, rim).move(43.8, 4.35, -34.5));
    parts.push(box(1.1, 0.7, 1.4, rim).move(52.2, 4.35, -23.5));
    parts.push(box(1.1, 0.7, 1.4, rim).move(43.8, 4.35, -12.5));
    parts.push(box(1.1, 0.7, 1.4, rim).move(52.2, 4.35, -1.5));
    parts.push(box(1.1, 0.7, 1.4, rim).move(43.8, 4.35, 9.5));
    parts.push(box(1.1, 0.7, 1.4, rim).move(52.2, 4.35, 20.5));
    // Palette for the large voxel landmarks and ground accents.
    let cTrunk = hx(0x7A5638);
    let cTrunkDark = hx(0x5E4028);
    let cLeafA = hx(0x3F8F4E);
    let cLeafB = hx(0x5AAE5A);
    let cLeafC = hx(0x86D072);
    let cLeafAccent = hx(0xB6E58A);
    let cBushA = hx(0x3D8A52);
    let cBushB = hx(0x73BF6A);
    let cBushC = hx(0x9EDB8E);
    let cRockA = hx(0x7A8578);
    let cRockB = hx(0x9AA595);
    let cMoss = hx(0x5C9B58);
    let cStem = hx(0x4E9B5A);
    let cPetal = hx(0xFFE36E);
    let cPetal2 = hx(0xFF8FA3);
    let cCenter = hx(0xFFF6C8);
    let cDirt = hx(0xB08A5C);
    let cDirtDark = hx(0x8C6A44);
    let cWater = hx(0x4FB9CE);
    let cWaterLight = hx(0x8BE0EE);
    let cBorder = hx(0x7C8A84);
    let cBorder2 = hx(0x5E6B68);
    let cLily = hx(0x6BC26A);
    let cLotus = hx(0xFFA8C4);
    let cSparkle = hx(0xFFFFFF);
    let cStump = hx(0x8A6544);
    let cStumpLight = hx(0xC9A878);
    let cGrassDark = hx(0x3E7A4A);
    let cGrassLight = hx(0x79B86C);
    let cSlab = hx(0x8C9484);
    // Path from the west dock toward the central clearing.
    // giant tree x1.42 (cell 0,0, top y=12)
    parts.push(box(2.13, 0.99, 2.13, cTrunkDark).move(-76.0, 12.5, -76.0));
    parts.push(box(1.35, 4.83, 1.35, cTrunk).move(-76.0, 14.98, -76.0));
    parts.push(box(5.54, 2.13, 5.54, cLeafA).move(-76.0, 17.32, -76.0));
    parts.push(box(4.4, 1.99, 4.4, cLeafB).move(-75.79, 19.1, -75.93));
    parts.push(box(3.12, 1.7, 3.12, cLeafC).move(-76.14, 20.88, -76.0));
    parts.push(box(1.7, 1.28, 1.7, cLeafC).move(-75.93, 22.29, -76.0));
    parts.push(box(1.42, 1.21, 1.42, cLeafAccent).move(-73.8, 17.86, -74.37));
    parts.push(box(1.28, 1.06, 1.28, cLeafAccent).move(-78.13, 17.29, -77.56));
    // giant tree x1.42 (cell 19,0, top y=12)
    parts.push(box(2.13, 0.99, 2.13, cTrunkDark).move(76.0, 12.5, -76.0));
    parts.push(box(1.35, 4.83, 1.35, cTrunk).move(76.0, 14.98, -76.0));
    parts.push(box(5.54, 2.13, 5.54, cLeafA).move(76.0, 17.32, -76.0));
    parts.push(box(4.4, 1.99, 4.4, cLeafB).move(76.21, 19.1, -75.93));
    parts.push(box(3.12, 1.7, 3.12, cLeafC).move(75.86, 20.88, -76.0));
    parts.push(box(1.7, 1.28, 1.7, cLeafC).move(76.07, 22.29, -76.0));
    parts.push(box(1.42, 1.21, 1.42, cLeafAccent).move(78.2, 17.86, -74.37));
    parts.push(box(1.28, 1.06, 1.28, cLeafAccent).move(73.87, 17.29, -77.56));
    // giant tree x1.42 (cell 0,19, top y=12)
    parts.push(box(2.13, 0.99, 2.13, cTrunkDark).move(-76.0, 12.5, 76.0));
    parts.push(box(1.35, 4.83, 1.35, cTrunk).move(-76.0, 14.98, 76.0));
    parts.push(box(5.54, 2.13, 5.54, cLeafA).move(-76.0, 17.32, 76.0));
    parts.push(box(4.4, 1.99, 4.4, cLeafB).move(-75.79, 19.1, 76.07));
    parts.push(box(3.12, 1.7, 3.12, cLeafC).move(-76.14, 20.88, 76.0));
    parts.push(box(1.7, 1.28, 1.7, cLeafC).move(-75.93, 22.29, 76.0));
    parts.push(box(1.42, 1.21, 1.42, cLeafAccent).move(-73.8, 17.86, 77.63));
    parts.push(box(1.28, 1.06, 1.28, cLeafAccent).move(-78.13, 17.29, 74.44));
    // giant tree x1.42 (cell 19,19, top y=12)
    parts.push(box(2.13, 0.99, 2.13, cTrunkDark).move(76.0, 12.5, 76.0));
    parts.push(box(1.35, 4.83, 1.35, cTrunk).move(76.0, 14.98, 76.0));
    parts.push(box(5.54, 2.13, 5.54, cLeafA).move(76.0, 17.32, 76.0));
    parts.push(box(4.4, 1.99, 4.4, cLeafB).move(76.21, 19.1, 76.07));
    parts.push(box(3.12, 1.7, 3.12, cLeafC).move(75.86, 20.88, 76.0));
    parts.push(box(1.7, 1.28, 1.7, cLeafC).move(76.07, 22.29, 76.0));
    parts.push(box(1.42, 1.21, 1.42, cLeafAccent).move(78.2, 17.86, 77.63));
    parts.push(box(1.28, 1.06, 1.28, cLeafAccent).move(73.87, 17.29, 74.44));
    // giant tree x1.25 (cell 5,0, top y=8)
    parts.push(box(1.88, 0.88, 1.88, cTrunkDark).move(-36.0, 8.44, -76.0));
    parts.push(box(1.19, 4.25, 1.19, cTrunk).move(-36.0, 10.63, -76.0));
    parts.push(box(4.88, 1.88, 4.88, cLeafA).move(-36.0, 12.69, -76.0));
    parts.push(box(3.88, 1.75, 3.88, cLeafB).move(-35.81, 14.25, -75.94));
    parts.push(box(2.75, 1.5, 2.75, cLeafC).move(-36.13, 15.81, -76.0));
    parts.push(box(1.5, 1.13, 1.5, cLeafC).move(-35.94, 17.06, -76.0));
    parts.push(box(1.25, 1.06, 1.25, cLeafAccent).move(-34.06, 13.16, -74.56));
    parts.push(box(1.13, 0.94, 1.13, cLeafAccent).move(-37.88, 12.66, -77.38));
    // giant tree x1.2 (cell 10,0, top y=8)
    parts.push(box(1.8, 0.84, 1.8, cTrunkDark).move(4.0, 8.42, -76.0));
    parts.push(box(1.14, 4.08, 1.14, cTrunk).move(4.0, 10.52, -76.0));
    parts.push(box(4.68, 1.8, 4.68, cLeafA).move(4.0, 12.5, -76.0));
    parts.push(box(3.72, 1.68, 3.72, cLeafB).move(4.18, 14.0, -75.94));
    parts.push(box(2.64, 1.44, 2.64, cLeafC).move(3.88, 15.5, -76.0));
    parts.push(box(1.44, 1.08, 1.44, cLeafC).move(4.06, 16.7, -76.0));
    parts.push(box(1.2, 1.02, 1.2, cLeafAccent).move(5.86, 12.95, -74.62));
    parts.push(box(1.08, 0.9, 1.08, cLeafAccent).move(2.2, 12.47, -77.32));
    // giant tree x1.25 (cell 15,0, top y=8)
    parts.push(box(1.88, 0.88, 1.88, cTrunkDark).move(44.0, 8.44, -76.0));
    parts.push(box(1.19, 4.25, 1.19, cTrunk).move(44.0, 10.63, -76.0));
    parts.push(box(4.88, 1.88, 4.88, cLeafA).move(44.0, 12.69, -76.0));
    parts.push(box(3.88, 1.75, 3.88, cLeafB).move(44.19, 14.25, -75.94));
    parts.push(box(2.75, 1.5, 2.75, cLeafC).move(43.88, 15.81, -76.0));
    parts.push(box(1.5, 1.13, 1.5, cLeafC).move(44.06, 17.06, -76.0));
    parts.push(box(1.25, 1.06, 1.25, cLeafAccent).move(45.94, 13.16, -74.56));
    parts.push(box(1.13, 0.94, 1.13, cLeafAccent).move(42.13, 12.66, -77.38));
    // giant tree x1.22 (cell 0,4, top y=8)
    parts.push(box(1.83, 0.85, 1.83, cTrunkDark).move(-76.0, 8.43, -44.0));
    parts.push(box(1.16, 4.15, 1.16, cTrunk).move(-76.0, 10.56, -44.0));
    parts.push(box(4.76, 1.83, 4.76, cLeafA).move(-76.0, 12.57, -44.0));
    parts.push(box(3.78, 1.71, 3.78, cLeafB).move(-75.82, 14.1, -43.94));
    parts.push(box(2.68, 1.46, 2.68, cLeafC).move(-76.12, 15.63, -44.0));
    parts.push(box(1.46, 1.1, 1.46, cLeafC).move(-75.94, 16.84, -44.0));
    parts.push(box(1.22, 1.04, 1.22, cLeafAccent).move(-74.11, 13.03, -42.6));
    parts.push(box(1.1, 0.92, 1.1, cLeafAccent).move(-77.83, 12.54, -45.34));
    // giant tree x1.28 (cell 0,11, top y=8)
    parts.push(box(1.92, 0.9, 1.92, cTrunkDark).move(-76.0, 8.45, 12.0));
    parts.push(box(1.22, 4.35, 1.22, cTrunk).move(-76.0, 10.69, 12.0));
    parts.push(box(4.99, 1.92, 4.99, cLeafA).move(-76.0, 12.8, 12.0));
    parts.push(box(3.97, 1.79, 3.97, cLeafB).move(-75.81, 14.4, 12.06));
    parts.push(box(2.82, 1.54, 2.82, cLeafC).move(-76.13, 16.0, 12.0));
    parts.push(box(1.54, 1.15, 1.54, cLeafC).move(-75.94, 17.28, 12.0));
    parts.push(box(1.28, 1.09, 1.28, cLeafAccent).move(-74.02, 13.28, 13.47));
    parts.push(box(1.15, 0.96, 1.15, cLeafAccent).move(-77.92, 12.77, 10.59));
    // giant tree x1.2 (cell 0,16, top y=8)
    parts.push(box(1.8, 0.84, 1.8, cTrunkDark).move(-76.0, 8.42, 52.0));
    parts.push(box(1.14, 4.08, 1.14, cTrunk).move(-76.0, 10.52, 52.0));
    parts.push(box(4.68, 1.8, 4.68, cLeafA).move(-76.0, 12.5, 52.0));
    parts.push(box(3.72, 1.68, 3.72, cLeafB).move(-75.82, 14.0, 52.06));
    parts.push(box(2.64, 1.44, 2.64, cLeafC).move(-76.12, 15.5, 52.0));
    parts.push(box(1.44, 1.08, 1.44, cLeafC).move(-75.94, 16.7, 52.0));
    parts.push(box(1.2, 1.02, 1.2, cLeafAccent).move(-74.14, 12.95, 53.38));
    parts.push(box(1.08, 0.9, 1.08, cLeafAccent).move(-77.8, 12.47, 50.68));
    // giant tree x1.24 (cell 19,4, top y=8)
    parts.push(box(1.86, 0.87, 1.86, cTrunkDark).move(76.0, 8.43, -44.0));
    parts.push(box(1.18, 4.22, 1.18, cTrunk).move(76.0, 10.6, -44.0));
    parts.push(box(4.84, 1.86, 4.84, cLeafA).move(76.0, 12.65, -44.0));
    parts.push(box(3.84, 1.74, 3.84, cLeafB).move(76.19, 14.2, -43.94));
    parts.push(box(2.73, 1.49, 2.73, cLeafC).move(75.88, 15.75, -44.0));
    parts.push(box(1.49, 1.12, 1.49, cLeafC).move(76.06, 16.99, -44.0));
    parts.push(box(1.24, 1.05, 1.24, cLeafAccent).move(77.92, 13.12, -42.57));
    parts.push(box(1.12, 0.93, 1.12, cLeafAccent).move(74.14, 12.62, -45.36));
    // giant tree x1.28 (cell 19,11, top y=8)
    parts.push(box(1.92, 0.9, 1.92, cTrunkDark).move(76.0, 8.45, 12.0));
    parts.push(box(1.22, 4.35, 1.22, cTrunk).move(76.0, 10.69, 12.0));
    parts.push(box(4.99, 1.92, 4.99, cLeafA).move(76.0, 12.8, 12.0));
    parts.push(box(3.97, 1.79, 3.97, cLeafB).move(76.19, 14.4, 12.06));
    parts.push(box(2.82, 1.54, 2.82, cLeafC).move(75.87, 16.0, 12.0));
    parts.push(box(1.54, 1.15, 1.54, cLeafC).move(76.06, 17.28, 12.0));
    parts.push(box(1.28, 1.09, 1.28, cLeafAccent).move(77.98, 13.28, 13.47));
    parts.push(box(1.15, 0.96, 1.15, cLeafAccent).move(74.08, 12.77, 10.59));
    // giant tree x1.22 (cell 19,16, top y=8)
    parts.push(box(1.83, 0.85, 1.83, cTrunkDark).move(76.0, 8.43, 52.0));
    parts.push(box(1.16, 4.15, 1.16, cTrunk).move(76.0, 10.56, 52.0));
    parts.push(box(4.76, 1.83, 4.76, cLeafA).move(76.0, 12.57, 52.0));
    parts.push(box(3.78, 1.71, 3.78, cLeafB).move(76.18, 14.1, 52.06));
    parts.push(box(2.68, 1.46, 2.68, cLeafC).move(75.88, 15.63, 52.0));
    parts.push(box(1.46, 1.1, 1.46, cLeafC).move(76.06, 16.84, 52.0));
    parts.push(box(1.22, 1.04, 1.22, cLeafAccent).move(77.89, 13.03, 53.4));
    parts.push(box(1.1, 0.92, 1.1, cLeafAccent).move(74.17, 12.54, 50.66));
    // giant tree x1.25 (cell 5,19, top y=8)
    parts.push(box(1.88, 0.88, 1.88, cTrunkDark).move(-36.0, 8.44, 76.0));
    parts.push(box(1.19, 4.25, 1.19, cTrunk).move(-36.0, 10.63, 76.0));
    parts.push(box(4.88, 1.88, 4.88, cLeafA).move(-36.0, 12.69, 76.0));
    parts.push(box(3.88, 1.75, 3.88, cLeafB).move(-35.81, 14.25, 76.06));
    parts.push(box(2.75, 1.5, 2.75, cLeafC).move(-36.13, 15.81, 76.0));
    parts.push(box(1.5, 1.13, 1.5, cLeafC).move(-35.94, 17.06, 76.0));
    parts.push(box(1.25, 1.06, 1.25, cLeafAccent).move(-34.06, 13.16, 77.44));
    parts.push(box(1.13, 0.94, 1.13, cLeafAccent).move(-37.88, 12.66, 74.63));
    // giant tree x1.2 (cell 10,19, top y=8)
    parts.push(box(1.8, 0.84, 1.8, cTrunkDark).move(4.0, 8.42, 76.0));
    parts.push(box(1.14, 4.08, 1.14, cTrunk).move(4.0, 10.52, 76.0));
    parts.push(box(4.68, 1.8, 4.68, cLeafA).move(4.0, 12.5, 76.0));
    parts.push(box(3.72, 1.68, 3.72, cLeafB).move(4.18, 14.0, 76.06));
    parts.push(box(2.64, 1.44, 2.64, cLeafC).move(3.88, 15.5, 76.0));
    parts.push(box(1.44, 1.08, 1.44, cLeafC).move(4.06, 16.7, 76.0));
    parts.push(box(1.2, 1.02, 1.2, cLeafAccent).move(5.86, 12.95, 77.38));
    parts.push(box(1.08, 0.9, 1.08, cLeafAccent).move(2.2, 12.47, 74.68));
    // giant tree x1.25 (cell 15,19, top y=8)
    parts.push(box(1.88, 0.88, 1.88, cTrunkDark).move(44.0, 8.44, 76.0));
    parts.push(box(1.19, 4.25, 1.19, cTrunk).move(44.0, 10.63, 76.0));
    parts.push(box(4.88, 1.88, 4.88, cLeafA).move(44.0, 12.69, 76.0));
    parts.push(box(3.88, 1.75, 3.88, cLeafB).move(44.19, 14.25, 76.06));
    parts.push(box(2.75, 1.5, 2.75, cLeafC).move(43.88, 15.81, 76.0));
    parts.push(box(1.5, 1.13, 1.5, cLeafC).move(44.06, 17.06, 76.0));
    parts.push(box(1.25, 1.06, 1.25, cLeafAccent).move(45.94, 13.16, 77.44));
    parts.push(box(1.13, 0.94, 1.13, cLeafAccent).move(42.13, 12.66, 74.63));
    // giant tree x1.18 (cell 2,2, top y=4)
    parts.push(box(1.77, 0.83, 1.77, cTrunkDark).move(-60.0, 4.41, -60.0));
    parts.push(box(1.12, 4.01, 1.12, cTrunk).move(-60.0, 6.48, -60.0));
    parts.push(box(4.6, 1.77, 4.6, cLeafA).move(-60.0, 8.43, -60.0));
    parts.push(box(3.66, 1.65, 3.66, cLeafB).move(-59.82, 9.9, -59.94));
    parts.push(box(2.6, 1.42, 2.6, cLeafC).move(-60.12, 11.38, -60.0));
    parts.push(box(1.42, 1.06, 1.42, cLeafC).move(-59.94, 12.55, -60.0));
    parts.push(box(1.18, 1.0, 1.18, cLeafAccent).move(-58.17, 8.87, -58.64));
    parts.push(box(1.06, 0.89, 1.06, cLeafAccent).move(-61.77, 8.4, -61.3));
    // giant tree x1.2 (cell 2,12, top y=4)
    parts.push(box(1.8, 0.84, 1.8, cTrunkDark).move(-60.0, 4.42, 20.0));
    parts.push(box(1.14, 4.08, 1.14, cTrunk).move(-60.0, 6.52, 20.0));
    parts.push(box(4.68, 1.8, 4.68, cLeafA).move(-60.0, 8.5, 20.0));
    parts.push(box(3.72, 1.68, 3.72, cLeafB).move(-59.82, 10.0, 20.06));
    parts.push(box(2.64, 1.44, 2.64, cLeafC).move(-60.12, 11.5, 20.0));
    parts.push(box(1.44, 1.08, 1.44, cLeafC).move(-59.94, 12.7, 20.0));
    parts.push(box(1.2, 1.02, 1.2, cLeafAccent).move(-58.14, 8.95, 21.38));
    parts.push(box(1.08, 0.9, 1.08, cLeafAccent).move(-61.8, 8.47, 18.68));
    // giant tree x1.16 (cell 2,16, top y=4)
    parts.push(box(1.74, 0.81, 1.74, cTrunkDark).move(-60.0, 4.41, 52.0));
    parts.push(box(1.1, 3.94, 1.1, cTrunk).move(-60.0, 6.44, 52.0));
    parts.push(box(4.52, 1.74, 4.52, cLeafA).move(-60.0, 8.35, 52.0));
    parts.push(box(3.6, 1.62, 3.6, cLeafB).move(-59.83, 9.8, 52.06));
    parts.push(box(2.55, 1.39, 2.55, cLeafC).move(-60.12, 11.25, 52.0));
    parts.push(box(1.39, 1.04, 1.39, cLeafC).move(-59.94, 12.41, 52.0));
    parts.push(box(1.16, 0.99, 1.16, cLeafAccent).move(-58.2, 8.79, 53.33));
    parts.push(box(1.04, 0.87, 1.04, cLeafAccent).move(-61.74, 8.32, 50.72));
    // giant tree x1.16 (cell 17,2, top y=4)
    parts.push(box(1.74, 0.81, 1.74, cTrunkDark).move(60.0, 4.41, -60.0));
    parts.push(box(1.1, 3.94, 1.1, cTrunk).move(60.0, 6.44, -60.0));
    parts.push(box(4.52, 1.74, 4.52, cLeafA).move(60.0, 8.35, -60.0));
    parts.push(box(3.6, 1.62, 3.6, cLeafB).move(60.17, 9.8, -59.94));
    parts.push(box(2.55, 1.39, 2.55, cLeafC).move(59.88, 11.25, -60.0));
    parts.push(box(1.39, 1.04, 1.39, cLeafC).move(60.06, 12.41, -60.0));
    parts.push(box(1.16, 0.99, 1.16, cLeafAccent).move(61.8, 8.79, -58.67));
    parts.push(box(1.04, 0.87, 1.04, cLeafAccent).move(58.26, 8.32, -61.28));
    // giant tree x1.2 (cell 17,10, top y=4)
    parts.push(box(1.8, 0.84, 1.8, cTrunkDark).move(60.0, 4.42, 4.0));
    parts.push(box(1.14, 4.08, 1.14, cTrunk).move(60.0, 6.52, 4.0));
    parts.push(box(4.68, 1.8, 4.68, cLeafA).move(60.0, 8.5, 4.0));
    parts.push(box(3.72, 1.68, 3.72, cLeafB).move(60.18, 10.0, 4.06));
    parts.push(box(2.64, 1.44, 2.64, cLeafC).move(59.88, 11.5, 4.0));
    parts.push(box(1.44, 1.08, 1.44, cLeafC).move(60.06, 12.7, 4.0));
    parts.push(box(1.2, 1.02, 1.2, cLeafAccent).move(61.86, 8.95, 5.38));
    parts.push(box(1.08, 0.9, 1.08, cLeafAccent).move(58.2, 8.47, 2.68));
    // giant tree x1.18 (cell 17,17, top y=4)
    parts.push(box(1.77, 0.83, 1.77, cTrunkDark).move(60.0, 4.41, 60.0));
    parts.push(box(1.12, 4.01, 1.12, cTrunk).move(60.0, 6.48, 60.0));
    parts.push(box(4.6, 1.77, 4.6, cLeafA).move(60.0, 8.43, 60.0));
    parts.push(box(3.66, 1.65, 3.66, cLeafB).move(60.18, 9.9, 60.06));
    parts.push(box(2.6, 1.42, 2.6, cLeafC).move(59.88, 11.38, 60.0));
    parts.push(box(1.42, 1.06, 1.42, cLeafC).move(60.06, 12.55, 60.0));
    parts.push(box(1.18, 1.0, 1.18, cLeafAccent).move(61.83, 8.87, 61.36));
    parts.push(box(1.06, 0.89, 1.06, cLeafAccent).move(58.23, 8.4, 58.7));
    // moss bush (cell 4,3, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-44.0, 4.75, -52.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-44.9, 5.2, -51.8));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-43.1, 5.25, -52.2));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-43.9, 6.0, -51.9));
    // moss bush (cell 3,5, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-52.0, 4.75, -36.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-52.9, 5.2, -35.8));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-51.1, 5.25, -36.2));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-51.9, 6.0, -35.9));
    // moss bush (cell 4,11, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-44.0, 4.75, 12.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-44.9, 5.2, 12.2));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-43.1, 5.25, 11.8));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-43.9, 6.0, 12.1));
    // moss bush (cell 3,14, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-52.0, 4.75, 36.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-52.9, 5.2, 36.2));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-51.1, 5.25, 35.8));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-51.9, 6.0, 36.1));
    // moss bush (cell 4,16, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-44.0, 4.75, 52.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-44.9, 5.2, 52.2));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-43.1, 5.25, 51.8));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-43.9, 6.0, 52.1));
    // moss bush (cell 11,2, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(12.0, 4.75, -60.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(11.1, 5.2, -59.8));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(12.9, 5.25, -60.2));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(12.1, 6.0, -59.9));
    // moss bush (cell 13,3, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(28.0, 4.75, -52.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(27.1, 5.2, -51.8));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(28.9, 5.25, -52.2));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(28.1, 6.0, -51.9));
    // moss bush (cell 8,3, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-12.0, 4.75, -52.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-12.9, 5.2, -51.8));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-11.1, 5.25, -52.2));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-11.9, 6.0, -51.9));
    // moss bush (cell 11,17, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(12.0, 4.75, 60.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(11.1, 5.2, 60.2));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(12.9, 5.25, 59.8));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(12.1, 6.0, 60.1));
    // moss bush (cell 13,16, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(28.0, 4.75, 52.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(27.1, 5.2, 52.2));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(28.9, 5.25, 51.8));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(28.1, 6.0, 52.1));
    // moss bush (cell 8,16, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-12.0, 4.75, 52.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-12.9, 5.2, 52.2));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-11.1, 5.25, 51.8));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-11.9, 6.0, 52.1));
    // moss bush (cell 17,5, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(60.0, 4.75, -36.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(59.1, 5.2, -35.8));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(60.9, 5.25, -36.2));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(60.1, 6.0, -35.9));
    // moss bush (cell 17,14, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(60.0, 4.75, 36.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(59.1, 5.2, 36.2));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(60.9, 5.25, 35.8));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(60.1, 6.0, 36.1));
    // moss bush (cell 1,9, top y=4)
    parts.push(box(2.8, 1.5, 2.2, cBushA).move(-68.0, 4.75, -4.0));
    parts.push(box(2.0, 1.2, 1.8, cBushB).move(-68.9, 5.2, -3.8));
    parts.push(box(1.8, 1.1, 1.6, cBushB).move(-67.1, 5.25, -4.2));
    parts.push(box(1.2, 0.8, 1.2, cBushC).move(-67.9, 6.0, -3.9));
    // mossy boulder (cell 1,5, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-68.0, 4.95, -36.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-69.0, 5.45, -35.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-66.7, 5.07, -36.2));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(-68.0, 6.08, -36.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(-69.0, 6.25, -35.75));
    // mossy boulder (cell 3,8, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-52.0, 4.95, -12.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-53.0, 5.45, -11.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-50.7, 5.07, -12.2));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(-52.0, 6.08, -12.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(-53.0, 6.25, -11.75));
    // mossy boulder (cell 4,13, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-44.0, 4.95, 28.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-45.0, 5.45, 28.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-42.7, 5.07, 27.8));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(-44.0, 6.08, 28.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(-45.0, 6.25, 28.25));
    // mossy boulder (cell 2,17, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-60.0, 4.95, 60.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-61.0, 5.45, 60.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-58.7, 5.07, 59.8));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(-60.0, 6.08, 60.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(-61.0, 6.25, 60.25));
    // mossy boulder (cell 12,1, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(20.0, 8.95, -68.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(19.0, 9.45, -67.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(21.3, 9.07, -68.2));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(20.0, 10.08, -68.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(19.0, 10.25, -67.75));
    // mossy boulder (cell 17,4, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(60.0, 4.95, -44.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(59.0, 5.45, -43.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(61.3, 5.07, -44.2));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(60.0, 6.08, -44.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(59.0, 6.25, -43.75));
    // mossy boulder (cell 18,12, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(68.0, 4.95, 20.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(67.0, 5.45, 20.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(69.3, 5.07, 19.8));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(68.0, 6.08, 20.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(67.0, 6.25, 20.25));
    // mossy boulder (cell 6,17, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-28.0, 4.95, 60.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-29.0, 5.45, 60.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-26.7, 5.07, 59.8));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(-28.0, 6.08, 60.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(-29.0, 6.25, 60.25));
    // mossy boulder (cell 12,18, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(20.0, 8.95, 68.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(19.0, 9.45, 68.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(21.3, 9.07, 67.8));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(20.0, 10.08, 68.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(19.0, 10.25, 68.25));
    // mossy boulder (cell 16,18, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(52.0, 8.95, 68.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(51.0, 9.45, 68.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(53.3, 9.07, 67.8));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(52.0, 10.08, 68.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(51.0, 10.25, 68.25));
    // mossy boulder (cell 14,1, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(36.0, 8.95, -68.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(35.0, 9.45, -67.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(37.3, 9.07, -68.2));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(36.0, 10.08, -68.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(35.0, 10.25, -67.75));
    // mossy boulder (cell 18,8, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(68.0, 4.95, -12.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(67.0, 5.45, -11.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(69.3, 5.07, -12.2));
    parts.push(box(1.9, 0.35, 1.6, cMoss).move(68.0, 6.08, -12.0));
    parts.push(box(1.1, 0.3, 1.0, cMoss).move(67.0, 6.25, -11.75));
    // flower clump (cell 5,4, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(-37.2, 4.45, -44.8));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(-37.2, 5.13, -44.8));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(-37.2, 5.49, -44.8));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(-34.9, 4.38, -43.1));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(-34.9, 4.95, -43.1));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(-34.9, 5.28, -43.1));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(-35.9, 4.17, -43.8));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(-36.2, 4.25, -44.9));
    // flower clump (cell 6,3, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(-29.2, 4.45, -52.8));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(-29.2, 5.13, -52.8));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(-29.2, 5.49, -52.8));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(-26.9, 4.38, -51.1));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(-26.9, 4.95, -51.1));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(-26.9, 5.28, -51.1));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(-27.9, 4.17, -51.8));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(-28.2, 4.25, -52.9));
    // flower clump (cell 9,4, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(-5.2, 4.45, -44.8));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(-5.2, 5.13, -44.8));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(-5.2, 5.49, -44.8));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(-2.9, 4.38, -43.1));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(-2.9, 4.95, -43.1));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(-2.9, 5.28, -43.1));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(-3.9, 4.17, -43.8));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(-4.2, 4.25, -44.9));
    // flower clump (cell 12,4, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(18.8, 4.45, -44.8));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(18.8, 5.13, -44.8));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(18.8, 5.49, -44.8));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(21.1, 4.38, -43.1));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(21.1, 4.95, -43.1));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(21.1, 5.28, -43.1));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(20.1, 4.17, -43.8));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(19.8, 4.25, -44.9));
    // flower clump (cell 13,5, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(26.8, 4.45, -36.8));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(26.8, 5.13, -36.8));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(26.8, 5.49, -36.8));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(29.1, 4.38, -35.1));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(29.1, 4.95, -35.1));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(29.1, 5.28, -35.1));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(28.1, 4.17, -35.8));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(27.8, 4.25, -36.9));
    // flower clump (cell 5,14, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(-37.2, 4.45, 35.2));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(-37.2, 5.13, 35.2));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(-37.2, 5.49, 35.2));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(-34.9, 4.38, 36.9));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(-34.9, 4.95, 36.9));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(-34.9, 5.28, 36.9));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(-35.9, 4.17, 36.2));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(-36.2, 4.25, 35.1));
    // flower clump (cell 7,15, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(-21.2, 4.45, 43.2));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(-21.2, 5.13, 43.2));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(-21.2, 5.49, 43.2));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(-18.9, 4.38, 44.9));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(-18.9, 4.95, 44.9));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(-18.9, 5.28, 44.9));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(-19.9, 4.17, 44.2));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(-20.2, 4.25, 43.1));
    // flower clump (cell 11,15, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(10.8, 4.45, 43.2));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(10.8, 5.13, 43.2));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(10.8, 5.49, 43.2));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(13.1, 4.38, 44.9));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(13.1, 4.95, 44.9));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(13.1, 5.28, 44.9));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(12.1, 4.17, 44.2));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(11.8, 4.25, 43.1));
    // flower clump (cell 13,14, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(26.8, 4.45, 35.2));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(26.8, 5.13, 35.2));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(26.8, 5.49, 35.2));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(29.1, 4.38, 36.9));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(29.1, 4.95, 36.9));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(29.1, 5.28, 36.9));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(28.1, 4.17, 36.2));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(27.8, 4.25, 35.1));
    // flower clump (cell 4,9, top y=4)
    parts.push(box(0.32, 0.9, 0.32, cStem).move(-45.2, 4.45, -4.8));
    parts.push(box(1.0, 0.45, 1.0, cPetal).move(-45.2, 5.13, -4.8));
    parts.push(box(0.42, 0.28, 0.42, cCenter).move(-45.2, 5.49, -4.8));
    parts.push(box(0.32, 0.75, 0.32, cStem).move(-42.9, 4.38, -3.1));
    parts.push(box(0.9, 0.4, 0.9, cPetal2).move(-42.9, 4.95, -3.1));
    parts.push(box(0.38, 0.26, 0.38, cCenter).move(-42.9, 5.28, -3.1));
    parts.push(box(1.2, 0.35, 0.8, cLeafA).move(-43.9, 4.17, -3.8));
    parts.push(box(0.8, 0.3, 1.1, cLeafB).move(-44.2, 4.25, -4.9));
    // forest pond (cell 3,12, top y=4)
    parts.push(box(1.8, 0.6, 1.2, cBorder).move(-54.6, 4.3, 18.1));
    parts.push(box(1.6, 0.55, 1.1, cBorder2).move(-49.5, 4.28, 18.2));
    parts.push(box(1.7, 0.6, 1.2, cBorder).move(-54.5, 4.3, 21.8));
    parts.push(box(1.8, 0.55, 1.3, cBorder2).move(-49.4, 4.28, 21.9));
    parts.push(box(1.2, 0.6, 1.3, cBorder).move(-52.0, 4.3, 17.5));
    parts.push(box(1.3, 0.55, 1.2, cBorder2).move(-51.9, 4.28, 22.5));
    parts.push(box(5.2, 0.26, 4.2, cWater).move(-52.0, 4.21, 20.0));
    parts.push(box(3.0, 0.3, 1.8, cWaterLight).move(-51.4, 4.27, 21.2));
    parts.push(box(1.6, 0.28, 1.2, cWaterLight).move(-53.5, 4.28, 18.8));
    parts.push(box(1.0, 0.16, 1.0, cLily).move(-53.0, 4.44, 19.2));
    parts.push(box(0.42, 0.26, 0.42, cLotus).move(-51.4, 4.57, 20.7));
    parts.push(box(0.35, 0.22, 0.35, cSparkle).move(-52.4, 4.51, 20.9));
    // log and stump (cell 5,5, top y=4)
    parts.push(box(2.6, 0.9, 1.1, cStump).move(-36.0, 4.45, -36.0));
    parts.push(box(1.2, 0.95, 1.4, cStump).move(-36.6, 5.27, -35.8));
    parts.push(box(0.6, 0.5, 0.6, cMoss).move(-34.9, 5.05, -36.2));
    parts.push(box(0.7, 0.2, 0.5, cStumpLight).move(-37.7, 5.0, -35.9));
    // log and stump (cell 3,15, top y=4)
    parts.push(box(2.6, 0.9, 1.1, cStump).move(-52.0, 4.45, 44.0));
    parts.push(box(1.2, 0.95, 1.4, cStump).move(-52.6, 5.27, 44.2));
    parts.push(box(0.6, 0.5, 0.6, cMoss).move(-50.9, 5.05, 43.8));
    parts.push(box(0.7, 0.2, 0.5, cStumpLight).move(-53.7, 5.0, 44.1));
    // log and stump (cell 18,9, top y=4)
    parts.push(box(2.6, 0.9, 1.1, cStump).move(68.0, 4.45, -4.0));
    parts.push(box(1.2, 0.95, 1.4, cStump).move(67.4, 5.27, -3.8));
    parts.push(box(0.6, 0.5, 0.6, cMoss).move(69.1, 5.05, -4.2));
    parts.push(box(0.7, 0.2, 0.5, cStumpLight).move(66.3, 5.0, -3.9));
    // log and stump (cell 1,11, top y=4)
    parts.push(box(2.6, 0.9, 1.1, cStump).move(-68.0, 4.45, 12.0));
    parts.push(box(1.2, 0.95, 1.4, cStump).move(-68.6, 5.27, 12.2));
    parts.push(box(0.6, 0.5, 0.6, cMoss).move(-66.9, 5.05, 11.8));
    parts.push(box(0.7, 0.2, 0.5, cStumpLight).move(-69.7, 5.0, 12.1));
    // moss patch (cell 1,3, top y=4)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(-68.0, 4.12, -52.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(-67.4, 4.3, -51.8));
    // moss patch (cell 6,1, top y=8)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(-28.0, 8.12, -68.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(-27.4, 8.3, -67.8));
    // moss patch (cell 12,2, top y=4)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(20.0, 4.12, -60.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(20.6, 4.3, -59.8));
    // moss patch (cell 16,17, top y=4)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(52.0, 4.12, 60.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(52.6, 4.3, 60.2));
    // moss patch (cell 4,17, top y=4)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(-44.0, 4.12, 60.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(-43.4, 4.3, 60.2));
    // moss patch (cell 9,18, top y=8)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(-4.0, 8.12, 68.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(-3.4, 8.3, 68.2));
    // moss patch (cell 18,14, top y=4)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(68.0, 4.12, 36.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(68.6, 4.3, 36.2));
    // moss patch (cell 13,7, top y=4)
    parts.push(box(3.2, 0.24, 2.4, cMoss).move(28.0, 4.12, -20.0));
    parts.push(box(2.0, 0.2, 1.6, cGrassLight).move(28.6, 4.3, -19.8));
    // dirt path tile (cell 1,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-68.0, 4.08, -28.0));
    // dirt path tile (cell 2,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-60.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cDirtDark).move(-59.3, 4.13, -28.5));
    // dirt path tile (cell 3,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-52.0, 4.08, -28.0));
    // dirt path tile (cell 4,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-44.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cDirtDark).move(-43.3, 4.13, -28.5));
    // dirt path tile (cell 5,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-36.0, 4.08, -28.0));
    // dirt path tile (cell 6,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-28.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cDirtDark).move(-27.3, 4.13, -28.5));
    // dirt path tile (cell 7,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-20.0, 4.08, -28.0));
    // dirt path tile (cell 8,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-12.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cDirtDark).move(-11.3, 4.13, -28.5));
    // dirt path tile (cell 9,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(-4.0, 4.08, -28.0));
    // dirt path tile (cell 10,6)
    parts.push(box(6.8, 0.16, 3.2, cDirt).move(4.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cDirtDark).move(4.7, 4.13, -28.5));
    // dirt path tile (cell 1,7)
    parts.push(box(3.2, 0.16, 6.8, cDirt).move(-68.0, 4.08, -20.0));
    parts.push(box(1.76, 0.22, 3.4, cDirtDark).move(-67.3, 4.13, -20.5));
    // dirt path tile (cell 2,7)
    parts.push(box(3.2, 0.16, 6.8, cDirt).move(-60.0, 4.08, -20.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-49.8, 4.18, -38.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -34.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-9.8, 4.18, -22.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -18.0));
    // ground accent (cell 1,1)
    parts.push(box(1.4, 0.8, 1.2, cGrassDark).move(-67.3, 8.4, -67.65));
    parts.push(box(0.8, 1.15, 0.8, cGrassLight).move(-66.75, 8.72, -67.55));
    parts.push(box(0.7, 0.95, 0.7, cGrassLight).move(-67.8, 8.63, -67.85));
    // ground accent (cell 3,18)
    parts.push(box(1.4, 0.8, 1.2, cGrassDark).move(-52.0, 8.4, 68.7));
    parts.push(box(0.8, 1.15, 0.8, cGrassLight).move(-51.45, 8.72, 68.8));
    parts.push(box(0.7, 0.95, 0.7, cGrassLight).move(-52.5, 8.63, 68.5));
    // ground accent (cell 8,18)
    parts.push(box(1.4, 0.8, 1.2, cGrassDark).move(-12.0, 8.4, 68.7));
    parts.push(box(0.8, 1.15, 0.8, cGrassLight).move(-11.45, 8.72, 68.8));
    parts.push(box(0.7, 0.95, 0.7, cGrassLight).move(-12.5, 8.63, 68.5));
    join(parts).named(ID)
}
