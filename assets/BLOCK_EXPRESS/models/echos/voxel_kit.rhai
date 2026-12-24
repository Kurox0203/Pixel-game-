// Shared voxel helpers for the BLOCK EXPRESS Écho models (GeoMeshy Rhai).
// 1 unit = 1 stud, Y up, +Z front. Helpers return arrays; combine with `parts += k::pair(...)`.
fn vb(w, h, d, c, x, y, z) {
    box(w, h, d, c).move(x, y, z)
}

fn vg(w, h, d, c, x, y, z) {
    box(w, h, d, c).move(x, y, z).glowing()
}

fn vr(axis, deg, w, h, d, c, x, y, z) {
    box(w, h, d, c).rotate(axis, deg).move(x, y, z)
}

// Stepped pyramid of boxes: n layers shrinking by `step` in X/Z, each layer `lh` tall.
fn pyramid(layers, w, d, lh, step, c, x, y0, z) {
    let out = [];
    for i in 0..layers {
        let shrink = i * step;
        out.push(box(w - shrink, lh, d - shrink, c).move(x, y0 + i * lh + lh * 0.5, z));
    }
    out
}

// Two symmetric eye blocks on the +Z face of a head: dark socket + bright iris.
fn eyes(x, y, z, size, socket, iris) {
    let out = [];
    for s in [-1, 1] {
        out.push(box(size * 1.3, size * 1.3, 0.12, socket).move(s * x, y, z));
        out.push(box(size, size, 0.14, iris).move(s * x, y, z + 0.05));
    }
    out
}

// Four straight voxel legs (one block per leg) with the feet at y.
fn fourLegs(spreadX, spreadZ, w, h, d, c, y, zOff) {
    let out = [];
    for sx in [-1, 1] {
        for sz in [-1, 1] {
            out.push(box(w, h, d, c).move(sx * spreadX, y + h * 0.5, zOff + sz * spreadZ));
        }
    }
    out
}

// Pair of mirrored blocks along X.
fn pair(w, h, d, c, x, y, z) {
    let out = [];
    for s in [-1, 1] {
        out.push(box(w, h, d, c).move(s * x, y, z));
    }
    out
}

fn vpair(w, h, d, c, x, y, z) {
    let out = [];
    for s in [-1, 1] {
        out.push(box(w, h, d, c).move(s * x, y, z).glowing());
    }
    out
}
