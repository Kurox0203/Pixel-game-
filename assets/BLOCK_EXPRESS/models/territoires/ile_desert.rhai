// BLOCK EXPRESS — Île Désert de cristal, voxel terrain rebuilt with GeoMeshy (Rhai).
// 20 x 20 grid, cell 8 studs, 1 unit = 1 stud, Y up, base y=0; silhouette from BiomeDefs.heightPlan.
const TITLE = "BLOCK EXPRESS — Île Désert de cristal";
const STYLE = "studio";
const EXPECT = #{ width: [150, 175], depth: [150, 175], height: [10, 26] };
const LEVELS = [2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 0, 0, 1, 2, 2, 2, 1, 0, 0, 0, 1, 1, 2, 2, 2, 1, 0, 0, 1, 1, 0, 0, 1, 2, 2, 2, 1, 0, 0, 0, 1, 1, 2, 2, 2, 1, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2];
const ID = "ile_desert";

fn build() {
    let parts = [];
    let lowA = hx(0xECD092);
    let lowB = hx(0xE0C080);
    let high = hx(0xD4AE6A);
    let high2 = hx(0xBE8C56);
    let rim = hx(0x8A6A44);
    let dock = hx(0xCEA66E);
    let dockDark = hx(0x6A5038);
    let water = hx(0x68DEE4);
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
    let cTrunk = hx(0x9C7448);
    let cTrunkDark = hx(0x7A5634);
    let cFrondA = hx(0x4E9B62);
    let cFrondB = hx(0x6FBC78);
    let cFrondC = hx(0x9ADB8C);
    let cMain = hx(0xD9B272);
    let cDark = hx(0xB88E52);
    let cLight = hx(0xF2D89A);
    let cCap = hx(0xFFD36A);
    let cQuartz = hx(0xEAF4FF);
    let cQuartzBlue = hx(0xBFE4FF);
    let cQuartzTip = hx(0xFFFFFF);
    let cAmber = hx(0xFFB24A);
    let cAmberLight = hx(0xFFE08A);
    let cAmberTip = hx(0xFFF4C8);
    let cCactusMain = hx(0x4FA36A);
    let cCactusDark = hx(0x3A8054);
    let cCactusLight = hx(0x78C68C);
    let cCactusFlower = hx(0xFF7E9E);
    let cWater = hx(0x5AC8E0);
    let cWaterLight = hx(0xA2ECF4);
    let cBorder = hx(0xC9A46A);
    let cBorder2 = hx(0x9A7848);
    let cLily = hx(0x6BC26A);
    let cLotus = hx(0xFFD36A);
    let cSparkle = hx(0xFFFFFF);
    let cSand = hx(0xE6C88A);
    let cSandLight = hx(0xF6E0AA);
    let cSandDark = hx(0xC49A5C);
    let cCrest = hx(0xFFF0C0);
    let cScrub = hx(0x9CAE6E);
    let cDry = hx(0xC7B27E);
    let cRockA = hx(0xB89464);
    let cRockB = hx(0xD8B47E);
    let cRockLight = hx(0xF0D6A4);
    let cRockDark = hx(0x8C6E48);
    // Path from the west dock toward the central clearing.
    // palm tree (cell 0,2, top y=8)
    parts.push(box(1.34, 0.62, 1.34, cTrunkDark).move(-76.0, 8.31, -60.0));
    parts.push(box(0.93, 1.75, 0.93, cTrunk).move(-76.0, 9.39, -60.0));
    parts.push(box(0.88, 1.75, 0.88, cTrunk).move(-75.74, 10.94, -59.95));
    parts.push(box(0.82, 1.54, 0.82, cTrunk).move(-75.43, 12.38, -59.9));
    parts.push(box(1.54, 0.82, 1.54, cFrondB).move(-75.43, 13.25, -59.9));
    parts.push(box(3.09, 0.57, 1.03, cFrondA).move(-77.55, 13.02, -59.9));
    parts.push(box(3.09, 0.57, 1.03, cFrondA).move(-73.32, 12.97, -59.9));
    parts.push(box(1.03, 0.57, 3.09, cFrondB).move(-75.43, 13.02, -62.01));
    parts.push(box(1.03, 0.57, 3.09, cFrondB).move(-75.43, 12.97, -57.79));
    parts.push(box(0.57, 0.57, 0.57, cTrunkDark).move(-74.82, 12.82, -59.28));
    parts.push(box(0.57, 0.57, 0.57, cTrunkDark).move(-76.05, 12.82, -60.52));
    // palm tree (cell 0,12, top y=8)
    parts.push(box(1.27, 0.59, 1.27, cTrunkDark).move(-76.0, 8.29, 20.0));
    parts.push(box(0.88, 1.67, 0.88, cTrunk).move(-76.0, 9.32, 20.0));
    parts.push(box(0.83, 1.67, 0.83, cTrunk).move(-75.75, 10.79, 20.05));
    parts.push(box(0.78, 1.47, 0.78, cTrunk).move(-75.46, 12.16, 20.1));
    parts.push(box(1.47, 0.78, 1.47, cFrondB).move(-75.46, 13.0, 20.1));
    parts.push(box(2.94, 0.54, 0.98, cFrondA).move(-77.47, 12.78, 20.1));
    parts.push(box(2.94, 0.54, 0.98, cFrondA).move(-73.45, 12.73, 20.1));
    parts.push(box(0.98, 0.54, 2.94, cFrondB).move(-75.46, 12.78, 18.09));
    parts.push(box(0.98, 0.54, 2.94, cFrondB).move(-75.46, 12.73, 22.11));
    parts.push(box(0.54, 0.54, 0.54, cTrunkDark).move(-74.87, 12.58, 20.69));
    parts.push(box(0.54, 0.54, 0.54, cTrunkDark).move(-76.05, 12.58, 19.51));
    // palm tree (cell 0,17, top y=8)
    parts.push(box(1.3, 0.6, 1.3, cTrunkDark).move(-76.0, 8.3, 60.0));
    parts.push(box(0.9, 1.7, 0.9, cTrunk).move(-76.0, 9.35, 60.0));
    parts.push(box(0.85, 1.7, 0.85, cTrunk).move(-75.75, 10.85, 60.05));
    parts.push(box(0.8, 1.5, 0.8, cTrunk).move(-75.45, 12.25, 60.1));
    parts.push(box(1.5, 0.8, 1.5, cFrondB).move(-75.45, 13.1, 60.1));
    parts.push(box(3.0, 0.55, 1.0, cFrondA).move(-77.5, 12.88, 60.1));
    parts.push(box(3.0, 0.55, 1.0, cFrondA).move(-73.4, 12.83, 60.1));
    parts.push(box(1.0, 0.55, 3.0, cFrondB).move(-75.45, 12.88, 58.05));
    parts.push(box(1.0, 0.55, 3.0, cFrondB).move(-75.45, 12.83, 62.15));
    parts.push(box(0.55, 0.55, 0.55, cTrunkDark).move(-74.85, 12.68, 60.7));
    parts.push(box(0.55, 0.55, 0.55, cTrunkDark).move(-76.05, 12.68, 59.5));
    // palm tree (cell 19,2, top y=8)
    parts.push(box(1.33, 0.61, 1.33, cTrunkDark).move(76.0, 8.31, -60.0));
    parts.push(box(0.92, 1.73, 0.92, cTrunk).move(76.0, 9.38, -60.0));
    parts.push(box(0.87, 1.73, 0.87, cTrunk).move(76.25, 10.91, -59.95));
    parts.push(box(0.82, 1.53, 0.82, cTrunk).move(76.56, 12.34, -59.9));
    parts.push(box(1.53, 0.82, 1.53, cFrondB).move(76.56, 13.2, -59.9));
    parts.push(box(3.06, 0.56, 1.02, cFrondA).move(74.47, 12.97, -59.9));
    parts.push(box(3.06, 0.56, 1.02, cFrondA).move(78.65, 12.92, -59.9));
    parts.push(box(1.02, 0.56, 3.06, cFrondB).move(76.56, 12.97, -61.99));
    parts.push(box(1.02, 0.56, 3.06, cFrondB).move(76.56, 12.92, -57.81));
    parts.push(box(0.56, 0.56, 0.56, cTrunkDark).move(77.17, 12.77, -59.29));
    parts.push(box(0.56, 0.56, 0.56, cTrunkDark).move(75.95, 12.77, -60.51));
    // palm tree (cell 19,9, top y=8)
    parts.push(box(1.37, 0.63, 1.37, cTrunkDark).move(76.0, 8.31, -4.0));
    parts.push(box(0.95, 1.78, 0.95, cTrunk).move(76.0, 9.42, -4.0));
    parts.push(box(0.89, 1.78, 0.89, cTrunk).move(76.26, 10.99, -3.95));
    parts.push(box(0.84, 1.58, 0.84, cTrunk).move(76.58, 12.46, -3.9));
    parts.push(box(1.58, 0.84, 1.58, cFrondB).move(76.58, 13.36, -3.9));
    parts.push(box(3.15, 0.58, 1.05, cFrondA).move(74.42, 13.12, -3.9));
    parts.push(box(3.15, 0.58, 1.05, cFrondA).move(78.73, 13.07, -3.9));
    parts.push(box(1.05, 0.58, 3.15, cFrondB).move(76.58, 13.12, -6.05));
    parts.push(box(1.05, 0.58, 3.15, cFrondB).move(76.58, 13.07, -1.74));
    parts.push(box(0.58, 0.58, 0.58, cTrunkDark).move(77.21, 12.91, -3.27));
    parts.push(box(0.58, 0.58, 0.58, cTrunkDark).move(75.95, 12.91, -4.53));
    // palm tree (cell 19,17, top y=8)
    parts.push(box(1.3, 0.6, 1.3, cTrunkDark).move(76.0, 8.3, 60.0));
    parts.push(box(0.9, 1.7, 0.9, cTrunk).move(76.0, 9.35, 60.0));
    parts.push(box(0.85, 1.7, 0.85, cTrunk).move(76.25, 10.85, 60.05));
    parts.push(box(0.8, 1.5, 0.8, cTrunk).move(76.55, 12.25, 60.1));
    parts.push(box(1.5, 0.8, 1.5, cFrondB).move(76.55, 13.1, 60.1));
    parts.push(box(3.0, 0.55, 1.0, cFrondA).move(74.5, 12.88, 60.1));
    parts.push(box(3.0, 0.55, 1.0, cFrondA).move(78.6, 12.83, 60.1));
    parts.push(box(1.0, 0.55, 3.0, cFrondB).move(76.55, 12.88, 58.05));
    parts.push(box(1.0, 0.55, 3.0, cFrondB).move(76.55, 12.83, 62.15));
    parts.push(box(0.55, 0.55, 0.55, cTrunkDark).move(77.15, 12.68, 60.7));
    parts.push(box(0.55, 0.55, 0.55, cTrunkDark).move(75.95, 12.68, 59.5));
    // palm tree (cell 5,19, top y=8)
    parts.push(box(1.31, 0.61, 1.31, cTrunkDark).move(-36.0, 8.3, 76.0));
    parts.push(box(0.91, 1.72, 0.91, cTrunk).move(-36.0, 9.36, 76.0));
    parts.push(box(0.86, 1.72, 0.86, cTrunk).move(-35.75, 10.88, 76.05));
    parts.push(box(0.81, 1.52, 0.81, cTrunk).move(-35.44, 12.29, 76.1));
    parts.push(box(1.52, 0.81, 1.52, cFrondB).move(-35.44, 13.15, 76.1));
    parts.push(box(3.03, 0.56, 1.01, cFrondA).move(-37.52, 12.92, 76.1));
    parts.push(box(3.03, 0.56, 1.01, cFrondA).move(-33.37, 12.87, 76.1));
    parts.push(box(1.01, 0.56, 3.03, cFrondB).move(-35.44, 12.92, 74.03));
    parts.push(box(1.01, 0.56, 3.03, cFrondB).move(-35.44, 12.87, 78.17));
    parts.push(box(0.56, 0.56, 0.56, cTrunkDark).move(-34.84, 12.72, 76.71));
    parts.push(box(0.56, 0.56, 0.56, cTrunkDark).move(-36.05, 12.72, 75.5));
    // palm tree (cell 10,19, top y=8)
    parts.push(box(1.37, 0.63, 1.37, cTrunkDark).move(4.0, 8.31, 76.0));
    parts.push(box(0.95, 1.78, 0.95, cTrunk).move(4.0, 9.42, 76.0));
    parts.push(box(0.89, 1.78, 0.89, cTrunk).move(4.26, 10.99, 76.05));
    parts.push(box(0.84, 1.58, 0.84, cTrunk).move(4.58, 12.46, 76.11));
    parts.push(box(1.58, 0.84, 1.58, cFrondB).move(4.58, 13.36, 76.11));
    parts.push(box(3.15, 0.58, 1.05, cFrondA).move(2.43, 13.12, 76.11));
    parts.push(box(3.15, 0.58, 1.05, cFrondA).move(6.73, 13.07, 76.11));
    parts.push(box(1.05, 0.58, 3.15, cFrondB).move(4.58, 13.12, 73.95));
    parts.push(box(1.05, 0.58, 3.15, cFrondB).move(4.58, 13.07, 78.26));
    parts.push(box(0.58, 0.58, 0.58, cTrunkDark).move(5.21, 12.91, 76.73));
    parts.push(box(0.58, 0.58, 0.58, cTrunkDark).move(3.95, 12.91, 75.47));
    // palm tree (cell 15,19, top y=8)
    parts.push(box(1.27, 0.59, 1.27, cTrunkDark).move(44.0, 8.29, 76.0));
    parts.push(box(0.88, 1.67, 0.88, cTrunk).move(44.0, 9.32, 76.0));
    parts.push(box(0.83, 1.67, 0.83, cTrunk).move(44.24, 10.79, 76.05));
    parts.push(box(0.78, 1.47, 0.78, cTrunk).move(44.54, 12.16, 76.1));
    parts.push(box(1.47, 0.78, 1.47, cFrondB).move(44.54, 13.0, 76.1));
    parts.push(box(2.94, 0.54, 0.98, cFrondA).move(42.53, 12.78, 76.1));
    parts.push(box(2.94, 0.54, 0.98, cFrondA).move(46.55, 12.73, 76.1));
    parts.push(box(0.98, 0.54, 2.94, cFrondB).move(44.54, 12.78, 74.09));
    parts.push(box(0.98, 0.54, 2.94, cFrondB).move(44.54, 12.73, 78.11));
    parts.push(box(0.54, 0.54, 0.54, cTrunkDark).move(45.13, 12.58, 76.69));
    parts.push(box(0.54, 0.54, 0.54, cTrunkDark).move(43.95, 12.58, 75.51));
    // palm tree (cell 2,3, top y=4)
    parts.push(box(1.26, 0.58, 1.26, cTrunkDark).move(-60.0, 4.29, -52.0));
    parts.push(box(0.87, 1.65, 0.87, cTrunk).move(-60.0, 5.31, -52.0));
    parts.push(box(0.82, 1.65, 0.82, cTrunk).move(-59.76, 6.76, -51.95));
    parts.push(box(0.78, 1.46, 0.78, cTrunk).move(-59.47, 8.12, -51.9));
    parts.push(box(1.46, 0.78, 1.46, cFrondB).move(-59.47, 8.95, -51.9));
    parts.push(box(2.91, 0.53, 0.97, cFrondA).move(-61.45, 8.73, -51.9));
    parts.push(box(2.91, 0.53, 0.97, cFrondA).move(-57.48, 8.68, -51.9));
    parts.push(box(0.97, 0.53, 2.91, cFrondB).move(-59.47, 8.73, -53.89));
    parts.push(box(0.97, 0.53, 2.91, cFrondB).move(-59.47, 8.68, -49.91));
    parts.push(box(0.53, 0.53, 0.53, cTrunkDark).move(-58.88, 8.53, -51.32));
    parts.push(box(0.53, 0.53, 0.53, cTrunkDark).move(-60.05, 8.53, -52.48));
    // palm tree (cell 17,14, top y=4)
    parts.push(box(1.3, 0.6, 1.3, cTrunkDark).move(60.0, 4.3, 36.0));
    parts.push(box(0.9, 1.7, 0.9, cTrunk).move(60.0, 5.35, 36.0));
    parts.push(box(0.85, 1.7, 0.85, cTrunk).move(60.25, 6.85, 36.05));
    parts.push(box(0.8, 1.5, 0.8, cTrunk).move(60.55, 8.25, 36.1));
    parts.push(box(1.5, 0.8, 1.5, cFrondB).move(60.55, 9.1, 36.1));
    parts.push(box(3.0, 0.55, 1.0, cFrondA).move(58.5, 8.88, 36.1));
    parts.push(box(3.0, 0.55, 1.0, cFrondA).move(62.6, 8.83, 36.1));
    parts.push(box(1.0, 0.55, 3.0, cFrondB).move(60.55, 8.88, 34.05));
    parts.push(box(1.0, 0.55, 3.0, cFrondB).move(60.55, 8.83, 38.15));
    parts.push(box(0.55, 0.55, 0.55, cTrunkDark).move(61.15, 8.68, 36.7));
    parts.push(box(0.55, 0.55, 0.55, cTrunkDark).move(59.95, 8.68, 35.5));
    // palm tree (cell 11,1, top y=8)
    parts.push(box(1.27, 0.59, 1.27, cTrunkDark).move(12.0, 8.29, -68.0));
    parts.push(box(0.88, 1.67, 0.88, cTrunk).move(12.0, 9.32, -68.0));
    parts.push(box(0.83, 1.67, 0.83, cTrunk).move(12.24, 10.79, -67.95));
    parts.push(box(0.78, 1.47, 0.78, cTrunk).move(12.54, 12.16, -67.9));
    parts.push(box(1.47, 0.78, 1.47, cFrondB).move(12.54, 13.0, -67.9));
    parts.push(box(2.94, 0.54, 0.98, cFrondA).move(10.53, 12.78, -67.9));
    parts.push(box(2.94, 0.54, 0.98, cFrondA).move(14.55, 12.73, -67.9));
    parts.push(box(0.98, 0.54, 2.94, cFrondB).move(12.54, 12.78, -69.91));
    parts.push(box(0.98, 0.54, 2.94, cFrondB).move(12.54, 12.73, -65.89));
    parts.push(box(0.54, 0.54, 0.54, cTrunkDark).move(13.13, 12.58, -67.31));
    parts.push(box(0.54, 0.54, 0.54, cTrunkDark).move(11.95, 12.58, -68.49));
    // sandstone pillar (cell 1,1, top y=8)
    parts.push(box(3.3, 0.9, 3.3, cDark).move(-68.0, 8.45, -68.0));
    parts.push(box(2.0, 5.0, 2.0, cMain).move(-68.0, 11.3, -68.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-68.0, 9.75, -68.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-68.0, 13.35, -68.0));
    parts.push(box(3.0, 0.8, 3.0, cCap).move(-68.0, 14.2, -68.0));
    parts.push(box(1.3, 0.8, 1.3, cCap).move(-68.0, 15.0, -68.0));
    // sandstone pillar (cell 4,2, top y=12)
    parts.push(box(3.3, 0.9, 3.3, cDark).move(-44.0, 12.45, -60.0));
    parts.push(box(2.0, 4.4, 2.0, cMain).move(-44.0, 15.0, -60.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-44.0, 13.75, -60.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-44.0, 16.75, -60.0));
    parts.push(box(3.0, 0.8, 3.0, cCap).move(-44.0, 17.6, -60.0));
    parts.push(box(1.3, 0.8, 1.3, cCap).move(-44.0, 18.4, -60.0));
    // sandstone pillar (cell 4,16, top y=8)
    parts.push(box(3.3, 0.9, 3.3, cDark).move(-44.0, 8.45, 52.0));
    parts.push(box(2.0, 4.8, 2.0, cMain).move(-44.0, 11.2, 52.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-44.0, 9.75, 52.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-44.0, 13.15, 52.0));
    parts.push(box(3.0, 0.8, 3.0, cCap).move(-44.0, 14.0, 52.0));
    parts.push(box(1.3, 0.8, 1.3, cCap).move(-44.0, 14.8, 52.0));
    // sandstone pillar (cell 1,15, top y=4)
    parts.push(box(3.3, 0.9, 3.3, cDark).move(-68.0, 4.45, 44.0));
    parts.push(box(2.0, 4.2, 2.0, cMain).move(-68.0, 6.9, 44.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-68.0, 5.75, 44.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(-68.0, 8.55, 44.0));
    parts.push(box(3.0, 0.8, 3.0, cCap).move(-68.0, 9.4, 44.0));
    parts.push(box(1.3, 0.8, 1.3, cCap).move(-68.0, 10.2, 44.0));
    // sandstone pillar (cell 12,2, top y=8)
    parts.push(box(3.3, 0.9, 3.3, cDark).move(20.0, 8.45, -60.0));
    parts.push(box(2.0, 4.6, 2.0, cMain).move(20.0, 11.1, -60.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(20.0, 9.75, -60.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(20.0, 12.95, -60.0));
    parts.push(box(3.0, 0.8, 3.0, cCap).move(20.0, 13.8, -60.0));
    parts.push(box(1.3, 0.8, 1.3, cCap).move(20.0, 14.6, -60.0));
    // sandstone pillar (cell 17,7, top y=4)
    parts.push(box(3.3, 0.9, 3.3, cDark).move(60.0, 4.45, -20.0));
    parts.push(box(2.0, 4.4, 2.0, cMain).move(60.0, 7.0, -20.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(60.0, 5.75, -20.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(60.0, 8.75, -20.0));
    parts.push(box(3.0, 0.8, 3.0, cCap).move(60.0, 9.6, -20.0));
    parts.push(box(1.3, 0.8, 1.3, cCap).move(60.0, 10.4, -20.0));
    // sandstone pillar (cell 17,17, top y=4)
    parts.push(box(3.3, 0.9, 3.3, cDark).move(60.0, 4.45, 60.0));
    parts.push(box(2.0, 5.0, 2.0, cMain).move(60.0, 7.3, 60.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(60.0, 5.75, 60.0));
    parts.push(box(2.4, 0.5, 2.4, cLight).move(60.0, 9.35, 60.0));
    parts.push(box(3.0, 0.8, 3.0, cCap).move(60.0, 10.2, 60.0));
    parts.push(box(1.3, 0.8, 1.3, cCap).move(60.0, 11.0, 60.0));
    // sandstone ruined arch (cell 8,2, top y=4)
    parts.push(box(2.0, 0.8, 2.0, cDark).move(-14.2, 4.4, -60.0));
    parts.push(box(1.7, 4.1, 1.7, cMain).move(-14.2, 6.75, -60.0));
    parts.push(box(2.1, 0.45, 2.1, cLight).move(-14.2, 7.18, -60.0));
    parts.push(box(2.0, 0.8, 2.0, cDark).move(-9.8, 4.4, -60.0));
    parts.push(box(1.7, 4.1, 1.7, cMain).move(-9.8, 6.75, -60.0));
    parts.push(box(2.1, 0.45, 2.1, cLight).move(-9.8, 7.18, -60.0));
    parts.push(box(6.6, 0.9, 1.7, cDark).move(-12.0, 9.25, -60.0));
    parts.push(box(6.2, 0.35, 1.3, cLight).move(-12.0, 9.88, -60.0));
    parts.push(box(2.2, 0.8, 1.8, cCap).move(-12.0, 10.45, -60.0));
    // sandstone ruined arch (cell 12,15, top y=4)
    parts.push(box(2.0, 0.8, 2.0, cDark).move(17.8, 4.4, 44.0));
    parts.push(box(1.7, 3.8, 1.7, cMain).move(17.8, 6.6, 44.0));
    parts.push(box(2.1, 0.45, 2.1, cLight).move(17.8, 7.01, 44.0));
    parts.push(box(2.0, 0.8, 2.0, cDark).move(22.2, 4.4, 44.0));
    parts.push(box(1.7, 3.8, 1.7, cMain).move(22.2, 6.6, 44.0));
    parts.push(box(2.1, 0.45, 2.1, cLight).move(22.2, 7.01, 44.0));
    parts.push(box(6.6, 0.9, 1.7, cDark).move(20.0, 8.95, 44.0));
    parts.push(box(6.2, 0.35, 1.3, cLight).move(20.0, 9.58, 44.0));
    parts.push(box(2.2, 0.8, 1.8, cCap).move(20.0, 10.15, 44.0));
    // amber crystal cluster (cell 0,0, top y=12)
    parts.push(box(3.25, 1.13, 2.75, cRockDark).move(-76.0, 12.56, -76.0));
    parts.push(box(1.25, 5.25, 1.25, cAmber).move(-76.0, 15.31, -76.0));
    parts.push(box(0.9, 1.02, 0.9, cAmberTip).move(-76.0, 18.45, -76.0));
    parts.push(box(0.88, 3.41, 0.88, cAmberLight).move(-77.38, 14.27, -75.88));
    parts.push(box(0.55, 0.7, 0.55, cAmberTip).move(-77.38, 16.33, -75.88));
    parts.push(box(0.75, 2.63, 0.75, cAmber).move(-74.69, 13.81, -76.13));
    parts.push(box(0.47, 0.6, 0.47, cAmberTip).move(-74.69, 15.43, -76.13));
    parts.push(box(0.63, 2.0, 0.63, cAmberLight).move(-75.88, 13.56, -74.75));
    parts.push(box(0.43, 0.53, 0.43, cAmberTip).move(-75.88, 14.82, -74.75));
    // quartz crystal cluster (cell 19,0, top y=12)
    parts.push(box(3.25, 1.13, 2.75, cRockDark).move(76.0, 12.56, -76.0));
    parts.push(box(1.25, 5.75, 1.25, cQuartzBlue).move(76.0, 15.56, -76.0));
    parts.push(box(0.9, 1.02, 0.9, cQuartzTip).move(76.0, 18.95, -76.0));
    parts.push(box(0.88, 3.74, 0.88, cQuartz).move(74.63, 14.43, -75.88));
    parts.push(box(0.55, 0.7, 0.55, cQuartzTip).move(74.63, 16.65, -75.88));
    parts.push(box(0.75, 2.88, 0.75, cQuartzBlue).move(77.31, 13.94, -76.13));
    parts.push(box(0.47, 0.6, 0.47, cQuartzTip).move(77.31, 15.68, -76.13));
    parts.push(box(0.63, 2.18, 0.63, cQuartz).move(76.13, 13.65, -74.75));
    parts.push(box(0.43, 0.53, 0.43, cQuartzTip).move(76.13, 15.01, -74.75));
    // quartz crystal cluster (cell 0,19, top y=12)
    parts.push(box(3.25, 1.13, 2.75, cRockDark).move(-76.0, 12.56, 76.0));
    parts.push(box(1.25, 5.75, 1.25, cQuartzBlue).move(-76.0, 15.56, 76.0));
    parts.push(box(0.9, 1.02, 0.9, cQuartzTip).move(-76.0, 18.95, 76.0));
    parts.push(box(0.88, 3.74, 0.88, cQuartz).move(-77.38, 14.43, 76.13));
    parts.push(box(0.55, 0.7, 0.55, cQuartzTip).move(-77.38, 16.65, 76.13));
    parts.push(box(0.75, 2.88, 0.75, cQuartzBlue).move(-74.69, 13.94, 75.88));
    parts.push(box(0.47, 0.6, 0.47, cQuartzTip).move(-74.69, 15.68, 75.88));
    parts.push(box(0.63, 2.18, 0.63, cQuartz).move(-75.88, 13.65, 77.25));
    parts.push(box(0.43, 0.53, 0.43, cQuartzTip).move(-75.88, 15.01, 77.25));
    // amber crystal cluster (cell 19,19, top y=12)
    parts.push(box(3.25, 1.13, 2.75, cRockDark).move(76.0, 12.56, 76.0));
    parts.push(box(1.25, 5.25, 1.25, cAmber).move(76.0, 15.31, 76.0));
    parts.push(box(0.9, 1.02, 0.9, cAmberTip).move(76.0, 18.45, 76.0));
    parts.push(box(0.88, 3.41, 0.88, cAmberLight).move(74.63, 14.27, 76.13));
    parts.push(box(0.55, 0.7, 0.55, cAmberTip).move(74.63, 16.33, 76.13));
    parts.push(box(0.75, 2.63, 0.75, cAmber).move(77.31, 13.81, 75.88));
    parts.push(box(0.47, 0.6, 0.47, cAmberTip).move(77.31, 15.43, 75.88));
    parts.push(box(0.63, 2.0, 0.63, cAmberLight).move(76.13, 13.56, 77.25));
    parts.push(box(0.43, 0.53, 0.43, cAmberTip).move(76.13, 14.82, 77.25));
    // amber crystal cluster (cell 3,4, top y=8)
    parts.push(box(2.6, 0.9, 2.2, cRockDark).move(-52.0, 8.45, -44.0));
    parts.push(box(1.0, 4.2, 1.0, cAmber).move(-52.0, 10.65, -44.0));
    parts.push(box(0.72, 0.82, 0.72, cAmberTip).move(-52.0, 13.16, -44.0));
    parts.push(box(0.7, 2.73, 0.7, cAmberLight).move(-53.1, 9.81, -43.9));
    parts.push(box(0.44, 0.56, 0.44, cAmberTip).move(-53.1, 11.46, -43.9));
    parts.push(box(0.6, 2.1, 0.6, cAmber).move(-50.95, 9.45, -44.1));
    parts.push(box(0.38, 0.48, 0.38, cAmberTip).move(-50.95, 10.74, -44.1));
    parts.push(box(0.5, 1.6, 0.5, cAmberLight).move(-51.9, 9.25, -43.0));
    parts.push(box(0.34, 0.42, 0.34, cAmberTip).move(-51.9, 10.26, -43.0));
    // quartz crystal cluster (cell 17,2, top y=4)
    parts.push(box(2.73, 0.95, 2.31, cRockDark).move(60.0, 4.47, -60.0));
    parts.push(box(1.05, 4.83, 1.05, cQuartzBlue).move(60.0, 6.99, -60.0));
    parts.push(box(0.76, 0.86, 0.76, cQuartzTip).move(60.0, 9.84, -60.0));
    parts.push(box(0.73, 3.14, 0.73, cQuartz).move(58.84, 6.04, -59.9));
    parts.push(box(0.46, 0.59, 0.46, cQuartzTip).move(58.84, 7.91, -59.9));
    parts.push(box(0.63, 2.42, 0.63, cQuartzBlue).move(61.1, 5.63, -60.1));
    parts.push(box(0.4, 0.5, 0.4, cQuartzTip).move(61.1, 7.09, -60.1));
    parts.push(box(0.53, 1.84, 0.53, cQuartz).move(60.1, 5.39, -58.95));
    parts.push(box(0.36, 0.44, 0.36, cQuartzTip).move(60.1, 6.53, -58.95));
    // amber crystal cluster (cell 17,11, top y=4)
    parts.push(box(2.6, 0.9, 2.2, cRockDark).move(60.0, 4.45, 12.0));
    parts.push(box(1.0, 4.2, 1.0, cAmber).move(60.0, 6.65, 12.0));
    parts.push(box(0.72, 0.82, 0.72, cAmberTip).move(60.0, 9.16, 12.0));
    parts.push(box(0.7, 2.73, 0.7, cAmberLight).move(58.9, 5.82, 12.1));
    parts.push(box(0.44, 0.56, 0.44, cAmberTip).move(58.9, 7.46, 12.1));
    parts.push(box(0.6, 2.1, 0.6, cAmber).move(61.05, 5.45, 11.9));
    parts.push(box(0.38, 0.48, 0.38, cAmberTip).move(61.05, 6.74, 11.9));
    parts.push(box(0.5, 1.6, 0.5, cAmberLight).move(60.1, 5.25, 13.0));
    parts.push(box(0.34, 0.42, 0.34, cAmberTip).move(60.1, 6.26, 13.0));
    // quartz crystal cluster (cell 2,9, top y=4)
    parts.push(box(2.6, 0.9, 2.2, cRockDark).move(-60.0, 4.45, -4.0));
    parts.push(box(1.0, 4.6, 1.0, cQuartzBlue).move(-60.0, 6.85, -4.0));
    parts.push(box(0.72, 0.82, 0.72, cQuartzTip).move(-60.0, 9.56, -4.0));
    parts.push(box(0.7, 2.99, 0.7, cQuartz).move(-61.1, 5.95, -3.9));
    parts.push(box(0.44, 0.56, 0.44, cQuartzTip).move(-61.1, 7.72, -3.9));
    parts.push(box(0.6, 2.3, 0.6, cQuartzBlue).move(-58.95, 5.55, -4.1));
    parts.push(box(0.38, 0.48, 0.38, cQuartzTip).move(-58.95, 6.94, -4.1));
    parts.push(box(0.5, 1.75, 0.5, cQuartz).move(-59.9, 5.32, -3.0));
    parts.push(box(0.34, 0.42, 0.34, cQuartzTip).move(-59.9, 6.41, -3.0));
    // amber crystal cluster (cell 6,17, top y=8)
    parts.push(box(2.6, 0.9, 2.2, cRockDark).move(-28.0, 8.45, 60.0));
    parts.push(box(1.0, 4.2, 1.0, cAmber).move(-28.0, 10.65, 60.0));
    parts.push(box(0.72, 0.82, 0.72, cAmberTip).move(-28.0, 13.16, 60.0));
    parts.push(box(0.7, 2.73, 0.7, cAmberLight).move(-29.1, 9.81, 60.1));
    parts.push(box(0.44, 0.56, 0.44, cAmberTip).move(-29.1, 11.46, 60.1));
    parts.push(box(0.6, 2.1, 0.6, cAmber).move(-26.95, 9.45, 59.9));
    parts.push(box(0.38, 0.48, 0.38, cAmberTip).move(-26.95, 10.74, 59.9));
    parts.push(box(0.5, 1.6, 0.5, cAmberLight).move(-27.9, 9.25, 61.0));
    parts.push(box(0.34, 0.42, 0.34, cAmberTip).move(-27.9, 10.26, 61.0));
    // quartz crystal cluster (cell 8,1, top y=8)
    parts.push(box(2.47, 0.85, 2.09, cRockDark).move(-12.0, 8.43, -68.0));
    parts.push(box(0.95, 4.37, 0.95, cQuartzBlue).move(-12.0, 10.71, -68.0));
    parts.push(box(0.68, 0.78, 0.68, cQuartzTip).move(-12.0, 13.28, -68.0));
    parts.push(box(0.66, 2.84, 0.66, cQuartz).move(-13.04, 9.85, -67.91));
    parts.push(box(0.42, 0.53, 0.42, cQuartzTip).move(-13.04, 11.53, -67.91));
    parts.push(box(0.57, 2.18, 0.57, cQuartzBlue).move(-11.0, 9.47, -68.09));
    parts.push(box(0.36, 0.46, 0.36, cQuartzTip).move(-11.0, 10.79, -68.09));
    parts.push(box(0.47, 1.66, 0.47, cQuartz).move(-11.9, 9.26, -67.05));
    parts.push(box(0.32, 0.4, 0.32, cQuartzTip).move(-11.9, 10.29, -67.05));
    // quartz crystal cluster (cell 15,3, top y=12)
    parts.push(box(2.47, 0.85, 2.09, cRockDark).move(44.0, 12.43, -52.0));
    parts.push(box(0.95, 4.37, 0.95, cQuartzBlue).move(44.0, 14.71, -52.0));
    parts.push(box(0.68, 0.78, 0.68, cQuartzTip).move(44.0, 17.28, -52.0));
    parts.push(box(0.66, 2.84, 0.66, cQuartz).move(42.95, 13.85, -51.91));
    parts.push(box(0.42, 0.53, 0.42, cQuartzTip).move(42.95, 15.53, -51.91));
    parts.push(box(0.57, 2.18, 0.57, cQuartzBlue).move(45.0, 13.47, -52.09));
    parts.push(box(0.36, 0.46, 0.36, cQuartzTip).move(45.0, 14.79, -52.09));
    parts.push(box(0.47, 1.66, 0.47, cQuartz).move(44.09, 13.26, -51.05));
    parts.push(box(0.32, 0.4, 0.32, cQuartzTip).move(44.09, 14.29, -51.05));
    // cactus (cell 4,1, top y=8)
    parts.push(box(1.3, 0.6, 1.3, cCactusDark).move(-44.0, 8.3, -68.0));
    parts.push(box(1.05, 3.8, 1.05, cCactusMain).move(-44.0, 10.3, -68.0));
    parts.push(box(0.55, 2.0, 0.55, cCactusDark).move(-45.35, 10.2, -68.0));
    parts.push(box(1.2, 0.55, 0.55, cCactusDark).move(-44.95, 10.93, -68.0));
    parts.push(box(0.5, 1.5, 0.5, cCactusDark).move(-42.7, 10.45, -68.0));
    parts.push(box(1.1, 0.5, 0.5, cCactusDark).move(-43.05, 11.0, -68.0));
    parts.push(box(0.7, 0.5, 0.7, cCactusFlower).move(-44.0, 12.45, -68.0));
    // cactus (cell 7,1, top y=8)
    parts.push(box(1.17, 0.54, 1.17, cCactusDark).move(-20.0, 8.27, -68.0));
    parts.push(box(0.95, 3.42, 0.95, cCactusMain).move(-20.0, 10.07, -68.0));
    parts.push(box(0.5, 1.8, 0.5, cCactusDark).move(-21.21, 9.98, -68.0));
    parts.push(box(1.08, 0.5, 0.5, cCactusDark).move(-20.86, 10.63, -68.0));
    parts.push(box(0.45, 1.35, 0.45, cCactusDark).move(-18.83, 10.21, -68.0));
    parts.push(box(0.99, 0.45, 0.45, cCactusDark).move(-19.14, 10.7, -68.0));
    parts.push(box(0.63, 0.45, 0.63, cCactusFlower).move(-20.0, 12.01, -68.0));
    // cactus (cell 12,1, top y=8)
    parts.push(box(1.23, 0.57, 1.23, cCactusDark).move(20.0, 8.29, -68.0));
    parts.push(box(1.0, 3.61, 1.0, cCactusMain).move(20.0, 10.19, -68.0));
    parts.push(box(0.52, 1.9, 0.52, cCactusDark).move(18.72, 10.09, -68.0));
    parts.push(box(1.14, 0.52, 0.52, cCactusDark).move(19.1, 10.78, -68.0));
    parts.push(box(0.47, 1.42, 0.47, cCactusDark).move(21.23, 10.33, -68.0));
    parts.push(box(1.04, 0.47, 0.47, cCactusDark).move(20.9, 10.85, -68.0));
    parts.push(box(0.66, 0.47, 0.66, cCactusFlower).move(20.0, 12.23, -68.0));
    // cactus (cell 2,5, top y=4)
    parts.push(box(1.3, 0.6, 1.3, cCactusDark).move(-60.0, 4.3, -36.0));
    parts.push(box(1.05, 3.8, 1.05, cCactusMain).move(-60.0, 6.3, -36.0));
    parts.push(box(0.55, 2.0, 0.55, cCactusDark).move(-61.35, 6.2, -36.0));
    parts.push(box(1.2, 0.55, 0.55, cCactusDark).move(-60.95, 6.93, -36.0));
    parts.push(box(0.5, 1.5, 0.5, cCactusDark).move(-58.7, 6.45, -36.0));
    parts.push(box(1.1, 0.5, 0.5, cCactusDark).move(-59.05, 7.0, -36.0));
    parts.push(box(0.7, 0.5, 0.7, cCactusFlower).move(-60.0, 8.45, -36.0));
    // cactus (cell 5,3, top y=12)
    parts.push(box(1.23, 0.57, 1.23, cCactusDark).move(-36.0, 12.29, -52.0));
    parts.push(box(1.0, 3.61, 1.0, cCactusMain).move(-36.0, 14.19, -52.0));
    parts.push(box(0.52, 1.9, 0.52, cCactusDark).move(-37.28, 14.09, -52.0));
    parts.push(box(1.14, 0.52, 0.52, cCactusDark).move(-36.9, 14.78, -52.0));
    parts.push(box(0.47, 1.42, 0.47, cCactusDark).move(-34.77, 14.33, -52.0));
    parts.push(box(1.04, 0.47, 0.47, cCactusDark).move(-35.1, 14.85, -52.0));
    parts.push(box(0.66, 0.47, 0.66, cCactusFlower).move(-36.0, 16.23, -52.0));
    // cactus (cell 13,3, top y=12)
    parts.push(box(1.23, 0.57, 1.23, cCactusDark).move(28.0, 12.29, -52.0));
    parts.push(box(1.0, 3.61, 1.0, cCactusMain).move(28.0, 14.19, -52.0));
    parts.push(box(0.52, 1.9, 0.52, cCactusDark).move(26.72, 14.09, -52.0));
    parts.push(box(1.14, 0.52, 0.52, cCactusDark).move(27.1, 14.78, -52.0));
    parts.push(box(0.47, 1.42, 0.47, cCactusDark).move(29.23, 14.33, -52.0));
    parts.push(box(1.04, 0.47, 0.47, cCactusDark).move(28.9, 14.85, -52.0));
    parts.push(box(0.66, 0.47, 0.66, cCactusFlower).move(28.0, 16.23, -52.0));
    // cactus (cell 4,9, top y=4)
    parts.push(box(1.23, 0.57, 1.23, cCactusDark).move(-44.0, 4.29, -4.0));
    parts.push(box(1.0, 3.61, 1.0, cCactusMain).move(-44.0, 6.18, -4.0));
    parts.push(box(0.52, 1.9, 0.52, cCactusDark).move(-45.28, 6.09, -4.0));
    parts.push(box(1.14, 0.52, 0.52, cCactusDark).move(-44.9, 6.78, -4.0));
    parts.push(box(0.47, 1.42, 0.47, cCactusDark).move(-42.77, 6.33, -4.0));
    parts.push(box(1.04, 0.47, 0.47, cCactusDark).move(-43.1, 6.85, -4.0));
    parts.push(box(0.66, 0.47, 0.66, cCactusFlower).move(-44.0, 8.23, -4.0));
    // cactus (cell 3,13, top y=8)
    parts.push(box(1.3, 0.6, 1.3, cCactusDark).move(-52.0, 8.3, 28.0));
    parts.push(box(1.05, 3.8, 1.05, cCactusMain).move(-52.0, 10.3, 28.0));
    parts.push(box(0.55, 2.0, 0.55, cCactusDark).move(-53.35, 10.2, 28.0));
    parts.push(box(1.2, 0.55, 0.55, cCactusDark).move(-52.95, 10.93, 28.0));
    parts.push(box(0.5, 1.5, 0.5, cCactusDark).move(-50.7, 10.45, 28.0));
    parts.push(box(1.1, 0.5, 0.5, cCactusDark).move(-51.05, 11.0, 28.0));
    parts.push(box(0.7, 0.5, 0.7, cCactusFlower).move(-52.0, 12.45, 28.0));
    // cactus (cell 1,17, top y=4)
    parts.push(box(1.23, 0.57, 1.23, cCactusDark).move(-68.0, 4.29, 60.0));
    parts.push(box(1.0, 3.61, 1.0, cCactusMain).move(-68.0, 6.18, 60.0));
    parts.push(box(0.52, 1.9, 0.52, cCactusDark).move(-69.28, 6.09, 60.0));
    parts.push(box(1.14, 0.52, 0.52, cCactusDark).move(-68.9, 6.78, 60.0));
    parts.push(box(0.47, 1.42, 0.47, cCactusDark).move(-66.77, 6.33, 60.0));
    parts.push(box(1.04, 0.47, 0.47, cCactusDark).move(-67.1, 6.85, 60.0));
    parts.push(box(0.66, 0.47, 0.66, cCactusFlower).move(-68.0, 8.23, 60.0));
    // cactus (cell 17,5, top y=4)
    parts.push(box(1.3, 0.6, 1.3, cCactusDark).move(60.0, 4.3, -36.0));
    parts.push(box(1.05, 3.8, 1.05, cCactusMain).move(60.0, 6.3, -36.0));
    parts.push(box(0.55, 2.0, 0.55, cCactusDark).move(58.65, 6.2, -36.0));
    parts.push(box(1.2, 0.55, 0.55, cCactusDark).move(59.05, 6.93, -36.0));
    parts.push(box(0.5, 1.5, 0.5, cCactusDark).move(61.3, 6.45, -36.0));
    parts.push(box(1.1, 0.5, 0.5, cCactusDark).move(60.95, 7.0, -36.0));
    parts.push(box(0.7, 0.5, 0.7, cCactusFlower).move(60.0, 8.45, -36.0));
    // cactus (cell 17,15, top y=4)
    parts.push(box(1.23, 0.57, 1.23, cCactusDark).move(60.0, 4.29, 44.0));
    parts.push(box(1.0, 3.61, 1.0, cCactusMain).move(60.0, 6.18, 44.0));
    parts.push(box(0.52, 1.9, 0.52, cCactusDark).move(58.72, 6.09, 44.0));
    parts.push(box(1.14, 0.52, 0.52, cCactusDark).move(59.1, 6.78, 44.0));
    parts.push(box(0.47, 1.42, 0.47, cCactusDark).move(61.23, 6.33, 44.0));
    parts.push(box(1.04, 0.47, 0.47, cCactusDark).move(60.9, 6.85, 44.0));
    parts.push(box(0.66, 0.47, 0.66, cCactusFlower).move(60.0, 8.23, 44.0));
    // cactus (cell 18,4, top y=4)
    parts.push(box(1.17, 0.54, 1.17, cCactusDark).move(68.0, 4.27, -44.0));
    parts.push(box(0.95, 3.42, 0.95, cCactusMain).move(68.0, 6.07, -44.0));
    parts.push(box(0.5, 1.8, 0.5, cCactusDark).move(66.78, 5.98, -44.0));
    parts.push(box(1.08, 0.5, 0.5, cCactusDark).move(67.14, 6.63, -44.0));
    parts.push(box(0.45, 1.35, 0.45, cCactusDark).move(69.17, 6.21, -44.0));
    parts.push(box(0.99, 0.45, 0.45, cCactusDark).move(68.86, 6.7, -44.0));
    parts.push(box(0.63, 0.45, 0.63, cCactusFlower).move(68.0, 8.01, -44.0));
    // cactus (cell 18,11, top y=4)
    parts.push(box(1.3, 0.6, 1.3, cCactusDark).move(68.0, 4.3, 12.0));
    parts.push(box(1.05, 3.8, 1.05, cCactusMain).move(68.0, 6.3, 12.0));
    parts.push(box(0.55, 2.0, 0.55, cCactusDark).move(66.65, 6.2, 12.0));
    parts.push(box(1.2, 0.55, 0.55, cCactusDark).move(67.05, 6.93, 12.0));
    parts.push(box(0.5, 1.5, 0.5, cCactusDark).move(69.3, 6.45, 12.0));
    parts.push(box(1.1, 0.5, 0.5, cCactusDark).move(68.95, 7.0, 12.0));
    parts.push(box(0.7, 0.5, 0.7, cCactusFlower).move(68.0, 8.45, 12.0));
    // cactus (cell 13,16, top y=8)
    parts.push(box(1.23, 0.57, 1.23, cCactusDark).move(28.0, 8.29, 52.0));
    parts.push(box(1.0, 3.61, 1.0, cCactusMain).move(28.0, 10.19, 52.0));
    parts.push(box(0.52, 1.9, 0.52, cCactusDark).move(26.72, 10.09, 52.0));
    parts.push(box(1.14, 0.52, 0.52, cCactusDark).move(27.1, 10.78, 52.0));
    parts.push(box(0.47, 1.42, 0.47, cCactusDark).move(29.23, 10.33, 52.0));
    parts.push(box(1.04, 0.47, 0.47, cCactusDark).move(28.9, 10.85, 52.0));
    parts.push(box(0.66, 0.47, 0.66, cCactusFlower).move(28.0, 12.23, 52.0));
    // dune ridge (cell 13,1, top y=8)
    parts.push(box(5.6, 0.8, 2.4, cSandLight).move(28.0, 8.4, -68.0));
    parts.push(box(4.2, 0.7, 2.0, cSand).move(28.4, 8.95, -67.5));
    parts.push(box(2.8, 0.6, 1.6, cMain).move(27.6, 9.4, -67.2));
    parts.push(box(1.6, 0.35, 1.0, cCrest).move(28.2, 9.78, -67.1));
    // dune ridge (cell 2,13, top y=8)
    parts.push(box(5.6, 0.8, 2.4, cSandLight).move(-60.0, 8.4, 28.0));
    parts.push(box(4.2, 0.7, 2.0, cSand).move(-59.6, 8.95, 28.5));
    parts.push(box(2.8, 0.6, 1.6, cMain).move(-60.4, 9.4, 28.8));
    parts.push(box(1.6, 0.35, 1.0, cCrest).move(-59.8, 9.78, 28.9));
    // dune ridge (cell 2,17, top y=4)
    parts.push(box(5.6, 0.8, 2.4, cSandLight).move(-60.0, 4.4, 60.0));
    parts.push(box(4.2, 0.7, 2.0, cSand).move(-59.6, 4.95, 60.5));
    parts.push(box(2.8, 0.6, 1.6, cMain).move(-60.4, 5.4, 60.8));
    parts.push(box(1.6, 0.35, 1.0, cCrest).move(-59.8, 5.77, 60.9));
    // dune ridge (cell 18,14, top y=4)
    parts.push(box(5.6, 0.8, 2.4, cSandLight).move(68.0, 4.4, 36.0));
    parts.push(box(4.2, 0.7, 2.0, cSand).move(68.4, 4.95, 36.5));
    parts.push(box(2.8, 0.6, 1.6, cMain).move(67.6, 5.4, 36.8));
    parts.push(box(1.6, 0.35, 1.0, cCrest).move(68.2, 5.77, 36.9));
    // dune ridge (cell 7,18, top y=8)
    parts.push(box(5.6, 0.8, 2.4, cSandLight).move(-20.0, 8.4, 68.0));
    parts.push(box(4.2, 0.7, 2.0, cSand).move(-19.6, 8.95, 68.5));
    parts.push(box(2.8, 0.6, 1.6, cMain).move(-20.4, 9.4, 68.8));
    parts.push(box(1.6, 0.35, 1.0, cCrest).move(-19.8, 9.78, 68.9));
    // oasis pool (cell 3,11, top y=8)
    parts.push(box(1.8, 0.6, 1.2, cBorder).move(-54.6, 8.3, 10.1));
    parts.push(box(1.6, 0.55, 1.1, cBorder2).move(-49.5, 8.28, 10.2));
    parts.push(box(1.7, 0.6, 1.2, cBorder).move(-54.5, 8.3, 13.8));
    parts.push(box(1.8, 0.55, 1.3, cBorder2).move(-49.4, 8.28, 13.9));
    parts.push(box(1.2, 0.6, 1.3, cBorder).move(-52.0, 8.3, 9.5));
    parts.push(box(1.3, 0.55, 1.2, cBorder2).move(-51.9, 8.28, 14.5));
    parts.push(box(5.2, 0.26, 4.2, cWater).move(-52.0, 8.21, 12.0));
    parts.push(box(3.0, 0.3, 1.8, cWaterLight).move(-51.4, 8.27, 13.2));
    parts.push(box(1.6, 0.28, 1.2, cWaterLight).move(-53.5, 8.28, 10.8));
    parts.push(box(1.0, 0.16, 1.0, cLily).move(-53.0, 8.44, 11.2));
    parts.push(box(0.42, 0.26, 0.42, cLotus).move(-51.4, 8.57, 12.7));
    parts.push(box(0.35, 0.22, 0.35, cSparkle).move(-52.4, 8.51, 12.9));
    parts.push(box(0.4, 1.6, 0.4, cFrondA).move(-54.2, 9.1, 13.8));
    parts.push(box(0.4, 1.3, 0.4, cFrondB).move(-53.5, 8.95, 14.2));
    // sandstone rock (cell 6,16, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-28.0, 8.95, 52.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-29.0, 9.45, 52.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-26.7, 9.07, 51.8));
    parts.push(box(1.9, 0.35, 1.6, cRockLight).move(-28.0, 10.08, 52.0));
    parts.push(box(1.1, 0.3, 1.0, cRockLight).move(-29.0, 10.25, 52.25));
    // sandstone rock (cell 10,1, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(4.0, 8.95, -68.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(3.0, 9.45, -67.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(5.3, 9.07, -68.2));
    parts.push(box(1.9, 0.35, 1.6, cRockLight).move(4.0, 10.08, -68.0));
    parts.push(box(1.1, 0.3, 1.0, cRockLight).move(3.0, 10.25, -67.75));
    // sandstone rock (cell 14,18, top y=8)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(36.0, 8.95, 68.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(35.0, 9.45, 68.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(37.3, 9.07, 67.8));
    parts.push(box(1.9, 0.35, 1.6, cRockLight).move(36.0, 10.08, 68.0));
    parts.push(box(1.1, 0.3, 1.0, cRockLight).move(35.0, 10.25, 68.25));
    // sandstone rock (cell 18,6, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(68.0, 4.95, -28.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(67.0, 5.45, -27.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(69.3, 5.07, -28.2));
    parts.push(box(1.9, 0.35, 1.6, cRockLight).move(68.0, 6.08, -28.0));
    parts.push(box(1.1, 0.3, 1.0, cRockLight).move(67.0, 6.25, -27.75));
    // sandstone rock (cell 1,8, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-68.0, 4.95, -12.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-69.0, 5.45, -11.8));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-66.7, 5.07, -12.2));
    parts.push(box(1.9, 0.35, 1.6, cRockLight).move(-68.0, 6.08, -12.0));
    parts.push(box(1.1, 0.3, 1.0, cRockLight).move(-69.0, 6.25, -11.75));
    // sandstone rock (cell 5,15, top y=4)
    parts.push(box(2.9, 1.9, 2.5, cRockA).move(-36.0, 4.95, 44.0));
    parts.push(box(1.9, 1.3, 1.8, cRockB).move(-37.0, 5.45, 44.2));
    parts.push(box(1.4, 0.95, 1.3, cRockB).move(-34.7, 5.07, 43.8));
    parts.push(box(1.9, 0.35, 1.6, cRockLight).move(-36.0, 6.08, 44.0));
    parts.push(box(1.1, 0.3, 1.0, cRockLight).move(-37.0, 6.25, 44.25));
    // sandstone path tile (cell 1,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-68.0, 4.08, -28.0));
    // sandstone path tile (cell 2,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-60.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cSandDark).move(-59.3, 4.13, -28.5));
    // sandstone path tile (cell 3,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-52.0, 4.08, -28.0));
    // sandstone path tile (cell 4,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-44.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cSandDark).move(-43.3, 4.13, -28.5));
    // sandstone path tile (cell 5,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-36.0, 4.08, -28.0));
    // sandstone path tile (cell 6,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-28.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cSandDark).move(-27.3, 4.13, -28.5));
    // sandstone path tile (cell 7,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-20.0, 4.08, -28.0));
    // sandstone path tile (cell 8,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-12.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cSandDark).move(-11.3, 4.13, -28.5));
    // sandstone path tile (cell 9,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(-4.0, 4.08, -28.0));
    // sandstone path tile (cell 10,6)
    parts.push(box(6.8, 0.16, 3.2, cSandLight).move(4.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cSandDark).move(4.7, 4.13, -28.5));
    // sandstone path tile (cell 1,7)
    parts.push(box(3.2, 0.16, 6.8, cSandLight).move(-68.0, 4.08, -20.0));
    parts.push(box(1.76, 0.22, 3.4, cSandDark).move(-67.3, 4.13, -20.5));
    // sandstone path tile (cell 2,7)
    parts.push(box(3.2, 0.16, 6.8, cSandLight).move(-60.0, 4.08, -20.0));
    parts.push(box(1.3, 0.35, 1.0, cBorder).move(-49.8, 4.18, -38.0));
    parts.push(box(1.3, 0.35, 1.0, cBorder).move(-30.2, 4.18, -34.0));
    parts.push(box(1.3, 0.35, 1.0, cBorder).move(-9.8, 4.18, -22.0));
    parts.push(box(1.3, 0.35, 1.0, cBorder).move(-30.2, 4.18, -18.0));
    join(parts).named(ID)
}
