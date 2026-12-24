// Shared voxel wagon shell for BLOCK EXPRESS (GeoMeshy Rhai).
// 1 unit = 1 stud, Y up, +Z front, base at y = 0, floor top at y = 1.85.
// Built from boxes only to stay inside the 1,600-triangle wagon budget while
// keeping a layered silhouette: underframe, 8 voxel wheels, panelled walls,
// framed windows, doorway, layered roof and roof vents.

fn wg_shell(primary, secondary, accent) {
    let p = [];
    let dark = hx(0x1E222B);
    let steel = hx(0x4E5460);
    let glass = hx(0x74C4DC);
    let cream = hx(0xF6ECD2);
    let roof = hx(0x3A3F4A);
    let wood = hx(0x9C7652);

    // --- underframe and floor -------------------------------------------------
    p.push(box(6.2, 0.4, 12.4, dark).move(0, 1.0, 0));
    p.push(box(7.0, 0.35, 13.0, steel).move(0, 1.32, 0));
    p.push(box(7.0, 0.38, 13.0, primary).move(0, 1.66, 0));
    p.push(box(6.4, 0.08, 12.2, wood).move(0, 1.87, 0));

    // --- bogies and voxel wheels ---------------------------------------------
    for sz in [-4.7, 4.7] {
        p.push(box(5.7, 0.34, 3.1, dark).move(0, 0.84, sz));
        for wz in [sz - 1.35, sz + 1.35] {
            for sx in [-1, 1] {
                p.push(box(0.42, 1.2, 1.2, accent).move(sx * 3.3, 0.6, wz));
            }
            p.push(box(6.3, 0.28, 0.28, dark).move(0, 0.6, wz));
        }
    }
    p.push(box(0.9, 0.55, 0.7, steel).move(0, 1.05, -6.75));
    p.push(box(0.9, 0.55, 0.7, steel).move(0, 1.05, 6.75));

    // --- side walls, doorway, trim, windows ----------------------------------
    for s in [-1, 1] {
        let x = s * 3.28;
        p.push(box(0.45, 3.0, 5.0, secondary).move(x, 3.35, -4.0));
        p.push(box(0.45, 3.0, 5.0, secondary).move(x, 3.35, 4.0));
        p.push(box(0.55, 0.5, 13.0, primary).move(x, 2.12, 0));
        p.push(box(0.56, 0.46, 13.0, accent).move(x, 4.62, 0));
        p.push(box(0.62, 0.25, 13.1, roof).move(x, 4.93, 0));
        // panel seams
        for z in [-5.2, 5.2] {
            p.push(box(0.08, 1.5, 0.14, accent).move(x + s * 0.29, 3.1, z));
        }
        // door frame posts and lintel
        for z in [-1.72, 1.72] {
            p.push(box(0.6, 3.05, 0.42, accent).move(x, 3.38, z));
        }
        p.push(box(0.58, 0.38, 3.8, primary).move(x, 4.86, 0));
        // side windows: dark frame + cyan glass
        for wz in [-4.0, 4.0] {
            p.push(box(0.16, 1.62, 2.7, dark).move(x + s * 0.27, 3.62, wz));
            p.push(box(0.1, 1.28, 2.34, glass).move(x + s * 0.37, 3.62, wz));
        }
        // corner pillars with accent caps
        for z in [-6.18, 6.18] {
            p.push(box(0.62, 3.1, 0.62, primary).move(x, 3.38, z));
            p.push(box(0.68, 0.45, 0.68, accent).move(x, 4.78, z));
        }
        // boarding step
        p.push(box(0.7, 0.16, 2.2, wood).move(s * 3.72, 1.34, 0));
    }

    // --- end walls and end windows -------------------------------------------
    for sz in [-1, 1] {
        p.push(box(7.0, 3.0, 0.45, secondary).move(0, 3.35, sz * 6.28));
        p.push(box(7.0, 0.5, 0.56, primary).move(0, 2.12, sz * 6.28));
        p.push(box(7.0, 0.46, 0.56, accent).move(0, 4.62, sz * 6.28));
        p.push(box(7.1, 0.25, 0.62, roof).move(0, 4.93, sz * 6.28));
        p.push(box(2.0, 1.5, 0.16, dark).move(0, 3.62, sz * 6.54));
        p.push(box(1.65, 1.18, 0.1, glass).move(0, 3.62, sz * 6.62));
        p.push(box(1.3, 0.55, 0.35, steel).move(0, 1.35, sz * 6.62));
        p.push(box(0.38, 0.38, 0.22, cream).move(0, 4.25, sz * 6.6));
    }

    // --- layered voxel roof ---------------------------------------------------
    p.push(box(7.6, 0.32, 13.4, dark).move(0, 5.14, 0));
    p.push(box(7.2, 0.34, 13.0, roof).move(0, 5.46, 0));
    p.push(box(5.0, 0.34, 12.0, primary).move(0, 5.78, 0));
    p.push(box(2.4, 0.32, 10.2, accent).move(0, 6.08, 0));
    // roof vents
    for z in [-2.6, 2.6] {
        p.push(box(0.9, 0.42, 0.9, steel).move(0, 6.4, z));
    }
    // edge accent dashes
    for z in [-3.6, 3.6] {
        p.push(box(0.42, 0.12, 0.55, accent).move(0, 5.27, z));
    }
    p
}
