// BLOCK EXPRESS — Buisson de mousse (voxel Forêt, GeoMeshy).
// 7 boxes = 84 triangles (target 60, max 120). Layered mossy bush.

const TITLE = "BLOCK EXPRESS — Buisson de mousse (voxel)";
const STYLE = "studio";

fn piece(w, h, d, color, x, y, z) {
    box(w, h, d, color).move(x, y, z)
}

fn build() {
    let leaf = hx(0x4C8454);
    let leafDark = hx(0x386A46);
    let leafLight = hx(0x6EA664);
    let moss = hx(0x7FBE6A);
    let mossLight = hx(0x9AD684);

    let p = [];
    p.push(piece(3.0, 1.4, 2.8, leafDark, 0, 0.7, 0));
    p.push(piece(2.0, 1.8, 2.2, leaf, -1.0, 1.4, 0.1));
    p.push(piece(2.0, 1.6, 2.2, leaf, 1.1, 1.3, -0.1));
    p.push(piece(1.8, 1.4, 1.6, leafLight, 0, 1.2, 1.0));
    p.push(piece(1.6, 1.2, 1.6, leafLight, 0.2, 2.2, -0.2));
    p.push(piece(2.2, 0.4, 1.8, moss, 0, 2.85, 0.2));
    p.push(piece(1.4, 0.35, 1.2, mossLight, -1.0, 2.25, 0.8));

    join(p).named("buisson_mousse")
}
