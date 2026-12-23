// BLOCK EXPRESS chest — 11 boxes and 6 palette colors, fused into ONE mesh
// (one node "chest" in the GLB) with join([...]).named("chest").
// Y-up, +Z front, 1 unit = 1 stud.
// Rebuild: lune run scripts/build-asset.luau   (see docs/BLOCK_EXPRESS/PIPELINE_ASSETS.md)

const TITLE = "BLOCK EXPRESS chest (Rhai, fused)";
const STYLE = "studio";
const EXPECT = #{ height: [15.5, 16.5] };

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, hx(color)).move(x, y, z)
}

fn build() {
    let parts = [
        piece(20, 12, 8, 0xA97845, 0, 6, 0),       // body
        piece(12, 4.02, 8, 0xC99A63, 0, 14, 0),    // lid
        piece(4, 12, 0.64, 0x6A7380, -5, 6, 4.29), // strap left
        piece(4, 12, 0.64, 0x6A7380, 5, 6, 4.29),  // strap right
        piece(3, 3, 0.82, 0xF2C14E, -8.7, 1.5, 4.38),
        piece(3, 3, 0.82, 0xF2C14E, 8.7, 1.5, 4.38),
        piece(3, 3, 0.82, 0xF2C14E, -8.7, 10.5, 4.38),
        piece(3, 3, 0.82, 0xF2C14E, 8.7, 10.5, 4.38),
        piece(4, 4, 1.02, 0xF2C14E, 0, 10, 4.48),  // lock plate
        piece(3, 3, 1.02, 0xFFE98A, 0, 14.5, 4.48), // latch
        piece(1, 2, 0.42, 0x2F3540, 0, 9.8, 5.18), // keyhole
    ];
    join(parts).named("chest")
}
