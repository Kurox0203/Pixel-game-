// BLOCK EXPRESS — Île Îles célestes, voxel terrain rebuilt with GeoMeshy (Rhai).
// 20 x 20 grid, cell 8 studs, 1 unit = 1 stud, Y up, base y=0; silhouette from BiomeDefs.heightPlan.
const TITLE = "BLOCK EXPRESS — Île Îles célestes";
const STYLE = "studio";
const EXPECT = #{ width: [150, 175], depth: [150, 175], height: [10, 26] };
const LEVELS = [2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 0, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 1, 0, 1, 1, 0, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 1, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 1, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 2, 2, 2, 2, 2, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 2, 2, 2, 2, 2, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2];
const ID = "ile_iles_celestes";

fn build() {
    let parts = [];
    let lowA = hx(0xE4F0FC);
    let lowB = hx(0xDAE8FA);
    let high = hx(0xF4E4F4);
    let high2 = hx(0xBEC4E4);
    let rim = hx(0x8C94C0);
    let dock = hx(0xE0D0BE);
    let dockDark = hx(0x6A5038);
    let water = hx(0xCEEEFF);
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
    let cTrunk = hx(0xC49CB4);
    let cTrunkDark = hx(0x9E7C94);
    let cBlossomA = hx(0xFF9EC4);
    let cBlossomB = hx(0xFFC2DC);
    let cBlossomC = hx(0xFFE4F0);
    let cBlossomAccent = hx(0xFF7FB4);
    let cCloudA = hx(0xFFFFFF);
    let cCloudB = hx(0xF4E2F4);
    let cCloudC = hx(0xE0D0FA);
    let cCloudPink = hx(0xFFD0E6);
    let cCloudShade = hx(0xC8BCEC);
    let cBase = hx(0xE8D8B8);
    let cPost = hx(0xA88C7C);
    let cGlow = hx(0xFFE88A);
    let cWater = hx(0xBEEBFA);
    let cWaterLight = hx(0xF0FCFF);
    let cBorder = hx(0xF2E2F2);
    let cBorder2 = hx(0xC8BCEC);
    let cLily = hx(0xA8E6CE);
    let cLotus = hx(0xFFC2DC);
    let cSparkle = hx(0xFFFFFF);
    let cMint = hx(0xA4DCBE);
    let cPetal = hx(0xFFF08A);
    let cPetal2 = hx(0xFFC4E0);
    let cCenter = hx(0xFFFFFF);
    let cSpark = hx(0xBFE0FF);
    let cCrystal = hx(0x9CE8FF);
    let cCrystalLight = hx(0xD8C8FF);
    let cCrystalTip = hx(0xFFFFFF);
    let cA = hx(0xD8CEF4);
    let cB = hx(0xF0E6FA);
    let cC = hx(0xFFFFFF);
    let cPath = hx(0xF2E8F4);
    let cPathDark = hx(0xCFC4E4);
    let cSlab = hx(0xC8BCEC);
    // Path from the west dock toward the central clearing.
    // cloud bank (cell 0,0, top y=12)
    parts.push(box(6.25, 1.88, 4.0, cCloudA).move(-76.0, 12.94, -76.0));
    parts.push(box(4.0, 1.5, 3.0, cCloudB).move(-74.19, 12.75, -75.63));
    parts.push(box(3.0, 1.25, 2.75, cCloudC).move(-78.25, 12.63, -76.31));
    parts.push(box(4.5, 1.63, 3.25, cCloudA).move(-76.5, 14.5, -75.88));
    parts.push(box(3.38, 1.38, 2.75, cCloudB).move(-75.0, 15.81, -76.13));
    parts.push(box(2.25, 1.06, 2.0, cCloudC).move(-75.56, 16.91, -75.81));
    // cloud bank (cell 19,0, top y=12)
    parts.push(box(6.25, 1.88, 4.0, cCloudA).move(76.0, 12.94, -76.0));
    parts.push(box(4.0, 1.5, 3.0, cCloudB).move(77.81, 12.75, -75.63));
    parts.push(box(3.0, 1.25, 2.75, cCloudC).move(73.75, 12.63, -76.31));
    parts.push(box(4.5, 1.63, 3.25, cCloudA).move(75.5, 14.5, -75.88));
    parts.push(box(3.38, 1.38, 2.75, cCloudB).move(77.0, 15.81, -76.13));
    parts.push(box(2.25, 1.06, 2.0, cCloudC).move(76.44, 16.91, -75.81));
    // cloud bank (cell 0,19, top y=12)
    parts.push(box(6.25, 1.88, 4.0, cCloudA).move(-76.0, 12.94, 76.0));
    parts.push(box(4.0, 1.5, 3.0, cCloudB).move(-74.19, 12.75, 76.38));
    parts.push(box(3.0, 1.25, 2.75, cCloudC).move(-78.25, 12.63, 75.69));
    parts.push(box(4.5, 1.63, 3.25, cCloudA).move(-76.5, 14.5, 76.13));
    parts.push(box(3.38, 1.38, 2.75, cCloudB).move(-75.0, 15.81, 75.88));
    parts.push(box(2.25, 1.06, 2.0, cCloudC).move(-75.56, 16.91, 76.19));
    // cloud bank (cell 19,19, top y=12)
    parts.push(box(6.25, 1.88, 4.0, cCloudA).move(76.0, 12.94, 76.0));
    parts.push(box(4.0, 1.5, 3.0, cCloudB).move(77.81, 12.75, 76.38));
    parts.push(box(3.0, 1.25, 2.75, cCloudC).move(73.75, 12.63, 75.69));
    parts.push(box(4.5, 1.63, 3.25, cCloudA).move(75.5, 14.5, 76.13));
    parts.push(box(3.38, 1.38, 2.75, cCloudB).move(77.0, 15.81, 75.88));
    parts.push(box(2.25, 1.06, 2.0, cCloudC).move(76.44, 16.91, 76.19));
    // cloud bank (cell 5,0, top y=8)
    parts.push(box(5.5, 1.65, 3.52, cCloudA).move(-36.0, 8.82, -76.0));
    parts.push(box(3.52, 1.32, 2.64, cCloudB).move(-34.41, 8.66, -75.67));
    parts.push(box(2.64, 1.1, 2.42, cCloudC).move(-37.98, 8.55, -76.28));
    parts.push(box(3.96, 1.43, 2.86, cCloudA).move(-36.44, 10.2, -75.89));
    parts.push(box(2.97, 1.21, 2.42, cCloudB).move(-35.12, 11.36, -76.11));
    parts.push(box(1.98, 0.94, 1.76, cCloudC).move(-35.62, 12.32, -75.83));
    // cloud bank (cell 10,0, top y=8)
    parts.push(box(5.4, 1.62, 3.46, cCloudA).move(4.0, 8.81, -76.0));
    parts.push(box(3.46, 1.3, 2.59, cCloudB).move(5.57, 8.65, -75.68));
    parts.push(box(2.59, 1.08, 2.38, cCloudC).move(2.06, 8.54, -76.27));
    parts.push(box(3.89, 1.4, 2.81, cCloudA).move(3.57, 10.16, -75.89));
    parts.push(box(2.92, 1.19, 2.38, cCloudB).move(4.86, 11.29, -76.11));
    parts.push(box(1.94, 0.92, 1.73, cCloudC).move(4.38, 12.24, -75.84));
    // cloud bank (cell 15,0, top y=8)
    parts.push(box(5.5, 1.65, 3.52, cCloudA).move(44.0, 8.82, -76.0));
    parts.push(box(3.52, 1.32, 2.64, cCloudB).move(45.59, 8.66, -75.67));
    parts.push(box(2.64, 1.1, 2.42, cCloudC).move(42.02, 8.55, -76.28));
    parts.push(box(3.96, 1.43, 2.86, cCloudA).move(43.56, 10.2, -75.89));
    parts.push(box(2.97, 1.21, 2.42, cCloudB).move(44.88, 11.36, -76.11));
    parts.push(box(1.98, 0.94, 1.76, cCloudC).move(44.38, 12.32, -75.83));
    // cloud bank (cell 0,5, top y=8)
    parts.push(box(5.4, 1.62, 3.46, cCloudA).move(-76.0, 8.81, -36.0));
    parts.push(box(3.46, 1.3, 2.59, cCloudB).move(-74.43, 8.65, -35.68));
    parts.push(box(2.59, 1.08, 2.38, cCloudC).move(-77.94, 8.54, -36.27));
    parts.push(box(3.89, 1.4, 2.81, cCloudA).move(-76.43, 10.16, -35.89));
    parts.push(box(2.92, 1.19, 2.38, cCloudB).move(-75.14, 11.29, -36.11));
    parts.push(box(1.94, 0.92, 1.73, cCloudC).move(-75.62, 12.24, -35.84));
    // cloud bank (cell 0,11, top y=8)
    parts.push(box(5.5, 1.65, 3.52, cCloudA).move(-76.0, 8.82, 12.0));
    parts.push(box(3.52, 1.32, 2.64, cCloudB).move(-74.41, 8.66, 12.33));
    parts.push(box(2.64, 1.1, 2.42, cCloudC).move(-77.98, 8.55, 11.72));
    parts.push(box(3.96, 1.43, 2.86, cCloudA).move(-76.44, 10.2, 12.11));
    parts.push(box(2.97, 1.21, 2.42, cCloudB).move(-75.12, 11.36, 11.89));
    parts.push(box(1.98, 0.94, 1.76, cCloudC).move(-75.61, 12.32, 12.16));
    // cloud bank (cell 0,16, top y=8)
    parts.push(box(5.4, 1.62, 3.46, cCloudA).move(-76.0, 8.81, 52.0));
    parts.push(box(3.46, 1.3, 2.59, cCloudB).move(-74.43, 8.65, 52.32));
    parts.push(box(2.59, 1.08, 2.38, cCloudC).move(-77.94, 8.54, 51.73));
    parts.push(box(3.89, 1.4, 2.81, cCloudA).move(-76.43, 10.16, 52.11));
    parts.push(box(2.92, 1.19, 2.38, cCloudB).move(-75.14, 11.29, 51.89));
    parts.push(box(1.94, 0.92, 1.73, cCloudC).move(-75.62, 12.24, 52.16));
    // cloud bank (cell 19,5, top y=8)
    parts.push(box(5.4, 1.62, 3.46, cCloudA).move(76.0, 8.81, -36.0));
    parts.push(box(3.46, 1.3, 2.59, cCloudB).move(77.57, 8.65, -35.68));
    parts.push(box(2.59, 1.08, 2.38, cCloudC).move(74.06, 8.54, -36.27));
    parts.push(box(3.89, 1.4, 2.81, cCloudA).move(75.57, 10.16, -35.89));
    parts.push(box(2.92, 1.19, 2.38, cCloudB).move(76.86, 11.29, -36.11));
    parts.push(box(1.94, 0.92, 1.73, cCloudC).move(76.38, 12.24, -35.84));
    // cloud bank (cell 19,11, top y=8)
    parts.push(box(5.5, 1.65, 3.52, cCloudA).move(76.0, 8.82, 12.0));
    parts.push(box(3.52, 1.32, 2.64, cCloudB).move(77.59, 8.66, 12.33));
    parts.push(box(2.64, 1.1, 2.42, cCloudC).move(74.02, 8.55, 11.72));
    parts.push(box(3.96, 1.43, 2.86, cCloudA).move(75.56, 10.2, 12.11));
    parts.push(box(2.97, 1.21, 2.42, cCloudB).move(76.88, 11.36, 11.89));
    parts.push(box(1.98, 0.94, 1.76, cCloudC).move(76.39, 12.32, 12.16));
    // cloud bank (cell 19,16, top y=8)
    parts.push(box(5.4, 1.62, 3.46, cCloudA).move(76.0, 8.81, 52.0));
    parts.push(box(3.46, 1.3, 2.59, cCloudB).move(77.57, 8.65, 52.32));
    parts.push(box(2.59, 1.08, 2.38, cCloudC).move(74.06, 8.54, 51.73));
    parts.push(box(3.89, 1.4, 2.81, cCloudA).move(75.57, 10.16, 52.11));
    parts.push(box(2.92, 1.19, 2.38, cCloudB).move(76.86, 11.29, 51.89));
    parts.push(box(1.94, 0.92, 1.73, cCloudC).move(76.38, 12.24, 52.16));
    // cloud bank (cell 5,19, top y=8)
    parts.push(box(5.5, 1.65, 3.52, cCloudA).move(-36.0, 8.82, 76.0));
    parts.push(box(3.52, 1.32, 2.64, cCloudB).move(-34.41, 8.66, 76.33));
    parts.push(box(2.64, 1.1, 2.42, cCloudC).move(-37.98, 8.55, 75.72));
    parts.push(box(3.96, 1.43, 2.86, cCloudA).move(-36.44, 10.2, 76.11));
    parts.push(box(2.97, 1.21, 2.42, cCloudB).move(-35.12, 11.36, 75.89));
    parts.push(box(1.98, 0.94, 1.76, cCloudC).move(-35.62, 12.32, 76.17));
    // cloud bank (cell 10,19, top y=8)
    parts.push(box(5.4, 1.62, 3.46, cCloudA).move(4.0, 8.81, 76.0));
    parts.push(box(3.46, 1.3, 2.59, cCloudB).move(5.57, 8.65, 76.32));
    parts.push(box(2.59, 1.08, 2.38, cCloudC).move(2.06, 8.54, 75.73));
    parts.push(box(3.89, 1.4, 2.81, cCloudA).move(3.57, 10.16, 76.11));
    parts.push(box(2.92, 1.19, 2.38, cCloudB).move(4.86, 11.29, 75.89));
    parts.push(box(1.94, 0.92, 1.73, cCloudC).move(4.38, 12.24, 76.16));
    // cloud bank (cell 15,19, top y=8)
    parts.push(box(5.5, 1.65, 3.52, cCloudA).move(44.0, 8.82, 76.0));
    parts.push(box(3.52, 1.32, 2.64, cCloudB).move(45.59, 8.66, 76.33));
    parts.push(box(2.64, 1.1, 2.42, cCloudC).move(42.02, 8.55, 75.72));
    parts.push(box(3.96, 1.43, 2.86, cCloudA).move(43.56, 10.2, 76.11));
    parts.push(box(2.97, 1.21, 2.42, cCloudB).move(44.88, 11.36, 75.89));
    parts.push(box(1.98, 0.94, 1.76, cCloudC).move(44.38, 12.32, 76.17));
    // blossom tree (cell 2,2, top y=12)
    parts.push(box(1.72, 0.8, 1.72, cTrunkDark).move(-60.0, 12.4, -60.0));
    parts.push(box(1.15, 3.91, 1.15, cTrunk).move(-60.0, 14.42, -60.0));
    parts.push(box(4.6, 1.72, 4.6, cBlossomA).move(-60.0, 16.31, -60.0));
    parts.push(box(3.68, 1.61, 3.68, cBlossomB).move(-59.83, 17.75, -59.94));
    parts.push(box(2.64, 1.38, 2.64, cBlossomC).move(-60.12, 19.19, -60.0));
    parts.push(box(1.49, 1.03, 1.49, cBlossomC).move(-59.94, 20.34, -60.0));
    parts.push(box(1.21, 0.98, 1.21, cBlossomAccent).move(-58.16, 16.8, -58.62));
    parts.push(box(1.09, 0.86, 1.09, cBlossomAccent).move(-61.78, 16.4, -61.32));
    // blossom tree (cell 4,2, top y=12)
    parts.push(box(1.8, 0.84, 1.8, cTrunkDark).move(-44.0, 12.42, -60.0));
    parts.push(box(1.2, 4.08, 1.2, cTrunk).move(-44.0, 14.52, -60.0));
    parts.push(box(4.8, 1.8, 4.8, cBlossomA).move(-44.0, 16.5, -60.0));
    parts.push(box(3.84, 1.68, 3.84, cBlossomB).move(-43.82, 18.0, -59.94));
    parts.push(box(2.76, 1.44, 2.76, cBlossomC).move(-44.12, 19.5, -60.0));
    parts.push(box(1.56, 1.08, 1.56, cBlossomC).move(-43.94, 20.7, -60.0));
    parts.push(box(1.26, 1.02, 1.26, cBlossomAccent).move(-42.08, 17.01, -58.56));
    parts.push(box(1.14, 0.9, 1.14, cBlossomAccent).move(-45.86, 16.59, -61.38));
    // blossom tree (cell 2,15, top y=4)
    parts.push(box(1.65, 0.77, 1.65, cTrunkDark).move(-60.0, 4.38, 44.0));
    parts.push(box(1.1, 3.74, 1.1, cTrunk).move(-60.0, 6.31, 44.0));
    parts.push(box(4.4, 1.65, 4.4, cBlossomA).move(-60.0, 8.13, 44.0));
    parts.push(box(3.52, 1.54, 3.52, cBlossomB).move(-59.84, 9.5, 44.05));
    parts.push(box(2.53, 1.32, 2.53, cBlossomC).move(-60.11, 10.88, 44.0));
    parts.push(box(1.43, 0.99, 1.43, cBlossomC).move(-59.95, 11.97, 44.0));
    parts.push(box(1.16, 0.94, 1.16, cBlossomAccent).move(-58.24, 8.59, 45.32));
    parts.push(box(1.04, 0.83, 1.04, cBlossomAccent).move(-61.7, 8.21, 42.73));
    // blossom tree (cell 4,13, top y=4)
    parts.push(box(1.68, 0.78, 1.68, cTrunkDark).move(-44.0, 4.39, 28.0));
    parts.push(box(1.12, 3.81, 1.12, cTrunk).move(-44.0, 6.35, 28.0));
    parts.push(box(4.48, 1.68, 4.48, cBlossomA).move(-44.0, 8.2, 28.0));
    parts.push(box(3.58, 1.57, 3.58, cBlossomB).move(-43.83, 9.6, 28.06));
    parts.push(box(2.58, 1.34, 2.58, cBlossomC).move(-44.11, 11.0, 28.0));
    parts.push(box(1.46, 1.01, 1.46, cBlossomC).move(-43.94, 12.12, 28.0));
    parts.push(box(1.18, 0.95, 1.18, cBlossomAccent).move(-42.21, 8.68, 29.34));
    parts.push(box(1.06, 0.84, 1.06, cBlossomAccent).move(-45.74, 8.28, 26.71));
    // blossom tree (cell 2,17, top y=4)
    parts.push(box(1.62, 0.76, 1.62, cTrunkDark).move(-60.0, 4.38, 60.0));
    parts.push(box(1.08, 3.67, 1.08, cTrunk).move(-60.0, 6.27, 60.0));
    parts.push(box(4.32, 1.62, 4.32, cBlossomA).move(-60.0, 8.05, 60.0));
    parts.push(box(3.46, 1.51, 3.46, cBlossomB).move(-59.84, 9.4, 60.05));
    parts.push(box(2.48, 1.3, 2.48, cBlossomC).move(-60.11, 10.75, 60.0));
    parts.push(box(1.4, 0.97, 1.4, cBlossomC).move(-59.95, 11.83, 60.0));
    parts.push(box(1.13, 0.92, 1.13, cBlossomAccent).move(-58.27, 8.51, 61.3));
    parts.push(box(1.03, 0.81, 1.03, cBlossomAccent).move(-61.67, 8.13, 58.76));
    // blossom tree (cell 11,1, top y=8)
    parts.push(box(1.68, 0.78, 1.68, cTrunkDark).move(12.0, 8.39, -68.0));
    parts.push(box(1.12, 3.81, 1.12, cTrunk).move(12.0, 10.35, -68.0));
    parts.push(box(4.48, 1.68, 4.48, cBlossomA).move(12.0, 12.2, -68.0));
    parts.push(box(3.58, 1.57, 3.58, cBlossomB).move(12.17, 13.6, -67.94));
    parts.push(box(2.58, 1.34, 2.58, cBlossomC).move(11.89, 15.0, -68.0));
    parts.push(box(1.46, 1.01, 1.46, cBlossomC).move(12.06, 16.12, -68.0));
    parts.push(box(1.18, 0.95, 1.18, cBlossomAccent).move(13.79, 12.68, -66.66));
    parts.push(box(1.06, 0.84, 1.06, cBlossomAccent).move(10.26, 12.28, -69.29));
    // blossom tree (cell 9,3, top y=4)
    parts.push(box(1.5, 0.7, 1.5, cTrunkDark).move(-4.0, 4.35, -52.0));
    parts.push(box(1.0, 3.4, 1.0, cTrunk).move(-4.0, 6.1, -52.0));
    parts.push(box(4.0, 1.5, 4.0, cBlossomA).move(-4.0, 7.75, -52.0));
    parts.push(box(3.2, 1.4, 3.2, cBlossomB).move(-3.85, 9.0, -51.95));
    parts.push(box(2.3, 1.2, 2.3, cBlossomC).move(-4.1, 10.25, -52.0));
    parts.push(box(1.3, 0.9, 1.3, cBlossomC).move(-3.95, 11.25, -52.0));
    parts.push(box(1.05, 0.85, 1.05, cBlossomAccent).move(-2.4, 8.18, -50.8));
    parts.push(box(0.95, 0.75, 0.95, cBlossomAccent).move(-5.55, 7.83, -53.15));
    // blossom tree (cell 17,3, top y=8)
    parts.push(box(1.65, 0.77, 1.65, cTrunkDark).move(60.0, 8.38, -52.0));
    parts.push(box(1.1, 3.74, 1.1, cTrunk).move(60.0, 10.31, -52.0));
    parts.push(box(4.4, 1.65, 4.4, cBlossomA).move(60.0, 12.13, -52.0));
    parts.push(box(3.52, 1.54, 3.52, cBlossomB).move(60.16, 13.5, -51.95));
    parts.push(box(2.53, 1.32, 2.53, cBlossomC).move(59.89, 14.88, -52.0));
    parts.push(box(1.43, 0.99, 1.43, cBlossomC).move(60.05, 15.97, -52.0));
    parts.push(box(1.16, 0.94, 1.16, cBlossomAccent).move(61.76, 12.59, -50.68));
    parts.push(box(1.04, 0.83, 1.04, cBlossomAccent).move(58.3, 12.21, -53.27));
    // blossom tree (cell 17,9, top y=4)
    parts.push(box(1.68, 0.78, 1.68, cTrunkDark).move(60.0, 4.39, -4.0));
    parts.push(box(1.12, 3.81, 1.12, cTrunk).move(60.0, 6.35, -4.0));
    parts.push(box(4.48, 1.68, 4.48, cBlossomA).move(60.0, 8.2, -4.0));
    parts.push(box(3.58, 1.57, 3.58, cBlossomB).move(60.17, 9.6, -3.94));
    parts.push(box(2.58, 1.34, 2.58, cBlossomC).move(59.89, 11.0, -4.0));
    parts.push(box(1.46, 1.01, 1.46, cBlossomC).move(60.06, 12.12, -4.0));
    parts.push(box(1.18, 0.95, 1.18, cBlossomAccent).move(61.79, 8.68, -2.66));
    parts.push(box(1.06, 0.84, 1.06, cBlossomAccent).move(58.26, 8.28, -5.29));
    // blossom tree (cell 17,15, top y=4)
    parts.push(box(1.65, 0.77, 1.65, cTrunkDark).move(60.0, 4.38, 44.0));
    parts.push(box(1.1, 3.74, 1.1, cTrunk).move(60.0, 6.31, 44.0));
    parts.push(box(4.4, 1.65, 4.4, cBlossomA).move(60.0, 8.13, 44.0));
    parts.push(box(3.52, 1.54, 3.52, cBlossomB).move(60.16, 9.5, 44.05));
    parts.push(box(2.53, 1.32, 2.53, cBlossomC).move(59.89, 10.88, 44.0));
    parts.push(box(1.43, 0.99, 1.43, cBlossomC).move(60.05, 11.97, 44.0));
    parts.push(box(1.16, 0.94, 1.16, cBlossomAccent).move(61.76, 8.59, 45.32));
    parts.push(box(1.04, 0.83, 1.04, cBlossomAccent).move(58.3, 8.21, 42.73));
    // blossom tree (cell 12,17, top y=8)
    parts.push(box(1.62, 0.76, 1.62, cTrunkDark).move(20.0, 8.38, 60.0));
    parts.push(box(1.08, 3.67, 1.08, cTrunk).move(20.0, 10.27, 60.0));
    parts.push(box(4.32, 1.62, 4.32, cBlossomA).move(20.0, 12.05, 60.0));
    parts.push(box(3.46, 1.51, 3.46, cBlossomB).move(20.16, 13.4, 60.05));
    parts.push(box(2.48, 1.3, 2.48, cBlossomC).move(19.89, 14.75, 60.0));
    parts.push(box(1.4, 0.97, 1.4, cBlossomC).move(20.05, 15.83, 60.0));
    parts.push(box(1.13, 0.92, 1.13, cBlossomAccent).move(21.73, 12.51, 61.3));
    parts.push(box(1.03, 0.81, 1.03, cBlossomAccent).move(18.33, 12.13, 58.76));
    // blossom tree (cell 7,16, top y=12)
    parts.push(box(1.5, 0.7, 1.5, cTrunkDark).move(-20.0, 12.35, 52.0));
    parts.push(box(1.0, 3.4, 1.0, cTrunk).move(-20.0, 14.1, 52.0));
    parts.push(box(4.0, 1.5, 4.0, cBlossomA).move(-20.0, 15.75, 52.0));
    parts.push(box(3.2, 1.4, 3.2, cBlossomB).move(-19.85, 17.0, 52.05));
    parts.push(box(2.3, 1.2, 2.3, cBlossomC).move(-20.1, 18.25, 52.0));
    parts.push(box(1.3, 0.9, 1.3, cBlossomC).move(-19.95, 19.25, 52.0));
    parts.push(box(1.05, 0.85, 1.05, cBlossomAccent).move(-18.4, 16.18, 53.2));
    parts.push(box(0.95, 0.75, 0.95, cBlossomAccent).move(-21.55, 15.82, 50.85));
    // blossom tree (cell 14,2, top y=8)
    parts.push(box(1.58, 0.73, 1.58, cTrunkDark).move(36.0, 8.37, -60.0));
    parts.push(box(1.05, 3.57, 1.05, cTrunk).move(36.0, 10.21, -60.0));
    parts.push(box(4.2, 1.58, 4.2, cBlossomA).move(36.0, 11.94, -60.0));
    parts.push(box(3.36, 1.47, 3.36, cBlossomB).move(36.16, 13.25, -59.95));
    parts.push(box(2.42, 1.26, 2.42, cBlossomC).move(35.9, 14.56, -60.0));
    parts.push(box(1.37, 0.95, 1.37, cBlossomC).move(36.05, 15.61, -60.0));
    parts.push(box(1.1, 0.89, 1.1, cBlossomAccent).move(37.68, 12.38, -58.74));
    parts.push(box(1.0, 0.79, 1.0, cBlossomAccent).move(34.37, 12.02, -61.21));
    // blossom tree (cell 14,16, top y=8)
    parts.push(box(1.58, 0.73, 1.58, cTrunkDark).move(36.0, 8.37, 52.0));
    parts.push(box(1.05, 3.57, 1.05, cTrunk).move(36.0, 10.21, 52.0));
    parts.push(box(4.2, 1.58, 4.2, cBlossomA).move(36.0, 11.94, 52.0));
    parts.push(box(3.36, 1.47, 3.36, cBlossomB).move(36.16, 13.25, 52.05));
    parts.push(box(2.42, 1.26, 2.42, cBlossomC).move(35.9, 14.56, 52.0));
    parts.push(box(1.37, 0.95, 1.37, cBlossomC).move(36.05, 15.61, 52.0));
    parts.push(box(1.1, 0.89, 1.1, cBlossomAccent).move(37.68, 12.38, 53.26));
    parts.push(box(1.0, 0.79, 1.0, cBlossomAccent).move(34.37, 12.02, 50.79));
    // star lantern (cell 5,5, top y=4)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(-36.0, 4.25, -36.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(-36.0, 5.9, -36.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(-36.0, 8.07, -36.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(-36.0, 8.85, -36.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(-36.0, 9.3, -36.0));
    // star lantern (cell 8,5, top y=4)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(-12.0, 4.25, -36.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(-12.0, 5.9, -36.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(-12.0, 8.07, -36.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(-12.0, 8.85, -36.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(-12.0, 9.3, -36.0));
    // star lantern (cell 11,5, top y=4)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(12.0, 4.25, -36.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(12.0, 5.9, -36.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(12.0, 8.07, -36.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(12.0, 8.85, -36.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(12.0, 9.3, -36.0));
    // star lantern (cell 4,9, top y=4)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(-44.0, 4.25, -4.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(-44.0, 5.9, -4.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(-44.0, 8.07, -4.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(-44.0, 8.85, -4.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(-44.0, 9.3, -4.0));
    // star lantern (cell 2,8, top y=8)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(-60.0, 8.25, -12.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(-60.0, 9.9, -12.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(-60.0, 12.07, -12.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(-60.0, 12.85, -12.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(-60.0, 13.3, -12.0));
    // star lantern (cell 8,14, top y=4)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(-12.0, 4.25, 36.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(-12.0, 5.9, 36.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(-12.0, 8.07, 36.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(-12.0, 8.85, 36.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(-12.0, 9.3, 36.0));
    // star lantern (cell 10,15, top y=4)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(4.0, 4.25, 44.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(4.0, 5.9, 44.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(4.0, 8.07, 44.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(4.0, 8.85, 44.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(4.0, 9.3, 44.0));
    // star lantern (cell 17,2, top y=8)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(60.0, 8.25, -60.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(60.0, 9.9, -60.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(60.0, 12.07, -60.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(60.0, 12.85, -60.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(60.0, 13.3, -60.0));
    // star lantern (cell 17,14, top y=12)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(60.0, 12.25, 36.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(60.0, 13.9, 36.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(60.0, 16.07, 36.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(60.0, 16.85, 36.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(60.0, 17.3, 36.0));
    // star lantern (cell 2,13, top y=4)
    parts.push(box(1.4, 0.5, 1.4, cBase).move(-60.0, 4.25, 28.0));
    parts.push(box(0.45, 3.2, 0.45, cPost).move(-60.0, 5.9, 28.0));
    parts.push(box(1.25, 1.15, 1.25, cGlow).move(-60.0, 8.07, 28.0));
    parts.push(box(1.55, 0.4, 1.55, cPost).move(-60.0, 8.85, 28.0));
    parts.push(box(0.55, 0.5, 0.55, cGlow).move(-60.0, 9.3, 28.0));
    // cloud arch (cell 9,4, top y=4)
    parts.push(box(2.0, 0.8, 2.0, cCloudB).move(-6.2, 4.4, -44.0));
    parts.push(box(1.7, 4.2, 1.7, cCloudA).move(-6.2, 6.8, -44.0));
    parts.push(box(2.1, 0.45, 2.1, cCloudPink).move(-6.2, 7.24, -44.0));
    parts.push(box(2.0, 0.8, 2.0, cCloudB).move(-1.8, 4.4, -44.0));
    parts.push(box(1.7, 4.2, 1.7, cCloudA).move(-1.8, 6.8, -44.0));
    parts.push(box(2.1, 0.45, 2.1, cCloudPink).move(-1.8, 7.24, -44.0));
    parts.push(box(6.6, 0.9, 1.7, cCloudB).move(-4.0, 9.35, -44.0));
    parts.push(box(6.2, 0.35, 1.3, cCloudPink).move(-4.0, 9.98, -44.0));
    parts.push(box(2.2, 0.8, 1.8, cCloudC).move(-4.0, 10.55, -44.0));
    // cloud arch (cell 9,16, top y=4)
    parts.push(box(2.0, 0.8, 2.0, cCloudB).move(-6.2, 4.4, 52.0));
    parts.push(box(1.7, 4.2, 1.7, cCloudA).move(-6.2, 6.8, 52.0));
    parts.push(box(2.1, 0.45, 2.1, cCloudPink).move(-6.2, 7.24, 52.0));
    parts.push(box(2.0, 0.8, 2.0, cCloudB).move(-1.8, 4.4, 52.0));
    parts.push(box(1.7, 4.2, 1.7, cCloudA).move(-1.8, 6.8, 52.0));
    parts.push(box(2.1, 0.45, 2.1, cCloudPink).move(-1.8, 7.24, 52.0));
    parts.push(box(6.6, 0.9, 1.7, cCloudB).move(-4.0, 9.35, 52.0));
    parts.push(box(6.2, 0.35, 1.3, cCloudPink).move(-4.0, 9.98, 52.0));
    parts.push(box(2.2, 0.8, 1.8, cCloudC).move(-4.0, 10.55, 52.0));
    // pale pond (cell 3,11, top y=4)
    parts.push(box(1.8, 0.6, 1.2, cCloudA).move(-54.6, 4.3, 10.1));
    parts.push(box(1.6, 0.55, 1.1, cCloudShade).move(-49.5, 4.28, 10.2));
    parts.push(box(1.7, 0.6, 1.2, cCloudA).move(-54.5, 4.3, 13.8));
    parts.push(box(1.8, 0.55, 1.3, cCloudShade).move(-49.4, 4.28, 13.9));
    parts.push(box(1.2, 0.6, 1.3, cCloudA).move(-52.0, 4.3, 9.5));
    parts.push(box(1.3, 0.55, 1.2, cCloudShade).move(-51.9, 4.28, 14.5));
    parts.push(box(5.2, 0.26, 4.2, cWater).move(-52.0, 4.21, 12.0));
    parts.push(box(3.0, 0.3, 1.8, cWaterLight).move(-51.4, 4.27, 13.2));
    parts.push(box(1.6, 0.28, 1.2, cWaterLight).move(-53.5, 4.28, 10.8));
    parts.push(box(1.0, 0.16, 1.0, cLily).move(-53.0, 4.44, 11.2));
    parts.push(box(0.42, 0.26, 0.42, cLotus).move(-51.4, 4.57, 12.7));
    parts.push(box(0.35, 0.22, 0.35, cSparkle).move(-52.4, 4.51, 12.9));
    // starflower bed (cell 5,3, top y=12)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-37.2, 12.43, -52.75));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(-37.2, 13.06, -52.75));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-37.2, 13.4, -52.75));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-34.9, 12.43, -51.15));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(-34.9, 13.06, -51.15));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-34.9, 13.4, -51.15));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(-35.9, 12.4, -52.9));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(-36.3, 12.34, -51.0));
    // starflower bed (cell 8,2, top y=4)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-13.2, 4.42, -60.75));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(-13.2, 5.06, -60.75));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-13.2, 5.4, -60.75));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-10.9, 4.42, -59.15));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(-10.9, 5.06, -59.15));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-10.9, 5.4, -59.15));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(-11.9, 4.4, -60.9));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(-12.3, 4.34, -59.0));
    // starflower bed (cell 11,2, top y=4)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(10.8, 4.42, -60.75));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(10.8, 5.06, -60.75));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(10.8, 5.4, -60.75));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(13.1, 4.42, -59.15));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(13.1, 5.06, -59.15));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(13.1, 5.4, -59.15));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(12.1, 4.4, -60.9));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(11.7, 4.34, -59.0));
    // starflower bed (cell 13,4, top y=4)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(26.8, 4.42, -44.75));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(26.8, 5.06, -44.75));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(26.8, 5.4, -44.75));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(29.1, 4.42, -43.15));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(29.1, 5.06, -43.15));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(29.1, 5.4, -43.15));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(28.1, 4.4, -44.9));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(27.7, 4.34, -43.0));
    // starflower bed (cell 4,10, top y=4)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-45.2, 4.42, 3.25));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(-45.2, 5.06, 3.25));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-45.2, 5.4, 3.25));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-42.9, 4.42, 4.85));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(-42.9, 5.06, 4.85));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-42.9, 5.4, 4.85));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(-43.9, 4.4, 3.1));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(-44.3, 4.34, 5.0));
    // starflower bed (cell 5,14, top y=4)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-37.2, 4.42, 35.25));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(-37.2, 5.06, 35.25));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-37.2, 5.4, 35.25));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-34.9, 4.42, 36.85));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(-34.9, 5.06, 36.85));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-34.9, 5.4, 36.85));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(-35.9, 4.4, 35.1));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(-36.3, 4.34, 37.0));
    // starflower bed (cell 9,15, top y=4)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-5.2, 4.42, 43.25));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(-5.2, 5.06, 43.25));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-5.2, 5.4, 43.25));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-2.9, 4.42, 44.85));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(-2.9, 5.06, 44.85));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-2.9, 5.4, 44.85));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(-3.9, 4.4, 43.1));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(-4.3, 4.34, 45.0));
    // starflower bed (cell 12,15, top y=4)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(18.8, 4.42, 43.25));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(18.8, 5.06, 43.25));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(18.8, 5.4, 43.25));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(21.1, 4.42, 44.85));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(21.1, 5.06, 44.85));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(21.1, 5.4, 44.85));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(20.1, 4.4, 43.1));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(19.7, 4.34, 45.0));
    // starflower bed (cell 17,11, top y=12)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(58.8, 12.43, 11.25));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(58.8, 13.06, 11.25));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(58.8, 13.4, 11.25));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(61.1, 12.43, 12.85));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(61.1, 13.06, 12.85));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(61.1, 13.4, 12.85));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(60.1, 12.4, 11.1));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(59.7, 12.34, 13.0));
    // starflower bed (cell 2,9, top y=8)
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-61.2, 8.43, -4.75));
    parts.push(box(1.0, 0.42, 1.0, cPetal).move(-61.2, 9.06, -4.75));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-61.2, 9.4, -4.75));
    parts.push(box(0.3, 0.85, 0.3, cMint).move(-58.9, 8.43, -3.15));
    parts.push(box(1.0, 0.42, 1.0, cPetal2).move(-58.9, 9.06, -3.15));
    parts.push(box(0.42, 0.26, 0.42, cCenter).move(-58.9, 9.4, -3.15));
    parts.push(box(0.55, 0.3, 0.55, cSpark).move(-59.9, 8.4, -4.9));
    parts.push(box(0.5, 0.28, 0.5, cSpark).move(-60.3, 8.34, -3.0));
    // sky crystal cluster (cell 1,4, top y=4)
    parts.push(box(2.47, 0.85, 2.09, cCloudShade).move(-68.0, 4.43, -44.0));
    parts.push(box(0.95, 3.61, 0.95, cCrystal).move(-68.0, 6.33, -44.0));
    parts.push(box(0.68, 0.78, 0.68, cCrystalTip).move(-68.0, 8.52, -44.0));
    parts.push(box(0.66, 2.35, 0.66, cCrystalLight).move(-69.05, 5.6, -43.91));
    parts.push(box(0.42, 0.53, 0.42, cCrystalTip).move(-69.05, 7.04, -43.91));
    parts.push(box(0.57, 1.8, 0.57, cCrystal).move(-67.0, 5.28, -44.09));
    parts.push(box(0.36, 0.46, 0.36, cCrystalTip).move(-67.0, 6.41, -44.09));
    parts.push(box(0.47, 1.37, 0.47, cCrystalLight).move(-67.91, 5.11, -43.05));
    parts.push(box(0.32, 0.4, 0.32, cCrystalTip).move(-67.91, 6.0, -43.05));
    // sky crystal cluster (cell 1,13, top y=4)
    parts.push(box(2.6, 0.9, 2.2, cCloudShade).move(-68.0, 4.45, 28.0));
    parts.push(box(1.0, 3.8, 1.0, cCrystal).move(-68.0, 6.45, 28.0));
    parts.push(box(0.72, 0.82, 0.72, cCrystalTip).move(-68.0, 8.76, 28.0));
    parts.push(box(0.7, 2.47, 0.7, cCrystalLight).move(-69.1, 5.69, 28.1));
    parts.push(box(0.44, 0.56, 0.44, cCrystalTip).move(-69.1, 7.2, 28.1));
    parts.push(box(0.6, 1.9, 0.6, cCrystal).move(-66.95, 5.35, 27.9));
    parts.push(box(0.38, 0.48, 0.38, cCrystalTip).move(-66.95, 6.54, 27.9));
    parts.push(box(0.5, 1.44, 0.5, cCrystalLight).move(-67.9, 5.17, 29.0));
    parts.push(box(0.34, 0.42, 0.34, cCrystalTip).move(-67.9, 6.1, 29.0));
    // sky crystal cluster (cell 18,6, top y=4)
    parts.push(box(2.6, 0.9, 2.2, cCloudShade).move(68.0, 4.45, -28.0));
    parts.push(box(1.0, 3.8, 1.0, cCrystal).move(68.0, 6.45, -28.0));
    parts.push(box(0.72, 0.82, 0.72, cCrystalTip).move(68.0, 8.76, -28.0));
    parts.push(box(0.7, 2.47, 0.7, cCrystalLight).move(66.9, 5.69, -27.9));
    parts.push(box(0.44, 0.56, 0.44, cCrystalTip).move(66.9, 7.2, -27.9));
    parts.push(box(0.6, 1.9, 0.6, cCrystal).move(69.05, 5.35, -28.1));
    parts.push(box(0.38, 0.48, 0.38, cCrystalTip).move(69.05, 6.54, -28.1));
    parts.push(box(0.5, 1.44, 0.5, cCrystalLight).move(68.1, 5.17, -27.0));
    parts.push(box(0.34, 0.42, 0.34, cCrystalTip).move(68.1, 6.1, -27.0));
    // sky crystal cluster (cell 18,13, top y=12)
    parts.push(box(2.47, 0.85, 2.09, cCloudShade).move(68.0, 12.43, 28.0));
    parts.push(box(0.95, 3.61, 0.95, cCrystal).move(68.0, 14.33, 28.0));
    parts.push(box(0.68, 0.78, 0.68, cCrystalTip).move(68.0, 16.52, 28.0));
    parts.push(box(0.66, 2.35, 0.66, cCrystalLight).move(66.95, 13.6, 28.09));
    parts.push(box(0.42, 0.53, 0.42, cCrystalTip).move(66.95, 15.04, 28.09));
    parts.push(box(0.57, 1.8, 0.57, cCrystal).move(69.0, 13.28, 27.91));
    parts.push(box(0.36, 0.46, 0.36, cCrystalTip).move(69.0, 14.41, 27.91));
    parts.push(box(0.47, 1.37, 0.47, cCrystalLight).move(68.09, 13.11, 28.95));
    parts.push(box(0.32, 0.4, 0.32, cCrystalTip).move(68.09, 14.0, 28.95));
    // sky crystal cluster (cell 15,17, top y=8)
    parts.push(box(2.34, 0.81, 1.98, cCloudShade).move(44.0, 8.4, 60.0));
    parts.push(box(0.9, 3.42, 0.9, cCrystal).move(44.0, 10.2, 60.0));
    parts.push(box(0.65, 0.74, 0.65, cCrystalTip).move(44.0, 12.28, 60.0));
    parts.push(box(0.63, 2.22, 0.63, cCrystalLight).move(43.01, 9.52, 60.09));
    parts.push(box(0.4, 0.5, 0.4, cCrystalTip).move(43.01, 10.88, 60.09));
    parts.push(box(0.54, 1.71, 0.54, cCrystal).move(44.95, 9.21, 59.91));
    parts.push(box(0.34, 0.43, 0.34, cCrystalTip).move(44.95, 10.29, 59.91));
    parts.push(box(0.45, 1.3, 0.45, cCrystalLight).move(44.09, 9.05, 60.9));
    parts.push(box(0.31, 0.38, 0.31, cCrystalTip).move(44.09, 9.89, 60.9));
    // pastel rock (cell 6,4, top y=4)
    parts.push(box(2.6, 1.5, 2.3, cCloudShade).move(-28.0, 4.75, -44.0));
    parts.push(box(1.8, 1.1, 1.7, cCloudPink).move(-28.9, 5.35, -43.8));
    parts.push(box(1.3, 0.85, 1.3, cCloudShade).move(-26.8, 5.02, -44.2));
    parts.push(box(1.7, 0.3, 1.5, cCloudA).move(-28.0, 5.65, -44.0));
    // pastel rock (cell 13,2, top y=4)
    parts.push(box(2.6, 1.5, 2.3, cCloudShade).move(28.0, 4.75, -60.0));
    parts.push(box(1.8, 1.1, 1.7, cCloudPink).move(27.1, 5.35, -59.8));
    parts.push(box(1.3, 0.85, 1.3, cCloudShade).move(29.2, 5.02, -60.2));
    parts.push(box(1.7, 0.3, 1.5, cCloudA).move(28.0, 5.65, -60.0));
    // pastel rock (cell 6,17, top y=12)
    parts.push(box(2.6, 1.5, 2.3, cCloudShade).move(-28.0, 12.75, 60.0));
    parts.push(box(1.8, 1.1, 1.7, cCloudPink).move(-28.9, 13.35, 60.2));
    parts.push(box(1.3, 0.85, 1.3, cCloudShade).move(-26.8, 13.03, 59.8));
    parts.push(box(1.7, 0.3, 1.5, cCloudA).move(-28.0, 13.65, 60.0));
    // pastel rock (cell 13,16, top y=8)
    parts.push(box(2.6, 1.5, 2.3, cCloudShade).move(28.0, 8.75, 52.0));
    parts.push(box(1.8, 1.1, 1.7, cCloudPink).move(27.1, 9.35, 52.2));
    parts.push(box(1.3, 0.85, 1.3, cCloudShade).move(29.2, 9.03, 51.8));
    parts.push(box(1.7, 0.3, 1.5, cCloudA).move(28.0, 9.65, 52.0));
    // pastel rock (cell 1,8, top y=8)
    parts.push(box(2.6, 1.5, 2.3, cCloudShade).move(-68.0, 8.75, -12.0));
    parts.push(box(1.8, 1.1, 1.7, cCloudPink).move(-68.9, 9.35, -11.8));
    parts.push(box(1.3, 0.85, 1.3, cCloudShade).move(-66.8, 9.03, -12.2));
    parts.push(box(1.7, 0.3, 1.5, cCloudA).move(-68.0, 9.65, -12.0));
    // pastel rock (cell 18,11, top y=12)
    parts.push(box(2.6, 1.5, 2.3, cCloudShade).move(68.0, 12.75, 12.0));
    parts.push(box(1.8, 1.1, 1.7, cCloudPink).move(67.1, 13.35, 12.2));
    parts.push(box(1.3, 0.85, 1.3, cCloudShade).move(69.2, 13.03, 11.8));
    parts.push(box(1.7, 0.3, 1.5, cCloudA).move(68.0, 13.65, 12.0));
    // pastel stone path tile (cell 1,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-68.0, 4.08, -28.0));
    // pastel stone path tile (cell 2,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-60.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-59.3, 4.13, -28.5));
    // pastel stone path tile (cell 3,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-52.0, 4.08, -28.0));
    // pastel stone path tile (cell 4,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-44.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-43.3, 4.13, -28.5));
    // pastel stone path tile (cell 5,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-36.0, 4.08, -28.0));
    // pastel stone path tile (cell 6,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-28.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-27.3, 4.13, -28.5));
    // pastel stone path tile (cell 7,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-20.0, 4.08, -28.0));
    // pastel stone path tile (cell 8,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-12.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(-11.3, 4.13, -28.5));
    // pastel stone path tile (cell 9,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(-4.0, 4.08, -28.0));
    // pastel stone path tile (cell 10,6)
    parts.push(box(6.8, 0.16, 3.2, cPath).move(4.0, 4.08, -28.0));
    parts.push(box(3.74, 0.22, 1.6, cPathDark).move(4.7, 4.13, -28.5));
    // pastel stone path tile (cell 1,7)
    parts.push(box(3.2, 0.16, 6.8, cPath).move(-68.0, 8.08, -20.0));
    parts.push(box(1.76, 0.22, 3.4, cPathDark).move(-67.3, 8.13, -20.5));
    // pastel stone path tile (cell 2,7)
    parts.push(box(3.2, 0.16, 6.8, cPath).move(-60.0, 8.08, -20.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-49.8, 4.18, -38.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -34.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-9.8, 4.18, -22.0));
    parts.push(box(1.3, 0.35, 1.0, cSlab).move(-30.2, 4.18, -18.0));
    join(parts).named(ID)
}
