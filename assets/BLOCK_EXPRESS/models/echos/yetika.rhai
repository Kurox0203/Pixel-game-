// Yetika — Yéti curieux du Royaume glacé (Écho épique, budget 750/1000 tris).
// Voxel rebuild: broad white-furred yeti with layered mantle, long arms, teal horns,
// glowing ice shards on the back and a bright chest crystal.
import "voxel_kit" as k;

const TITLE = "Écho · Yetika";
const STYLE = "studio";
const VIEWS = ["three_quarter", "front", "side"];

const FUR = hx(0xE8F2FA);
const FUR_LIGHT = hx(0xFFFFFF);
const FUR_SHADE = hx(0xC8DCEC);
const ICE = hx(0xA0D4F2);
const ICY = hx(0x6FA8DC);
const DEEP = hx(0x4A6CA4);
const HORN = hx(0x96E2D6);
const GLOW = hx(0xA8F4F8);
const INK = hx(0x243A62);

fn build() {
    let p = [];

    // Torso, pale belly, shoulder mantle and chest tufts.
    p.push(k::vb(2.6, 2.3, 1.95, FUR, 0, 2.38, 0));
    p.push(k::vb(1.8, 1.55, 0.5, FUR_LIGHT, 0, 2.24, 0.86));
    p.push(k::vb(2.95, 0.62, 2.15, FUR_LIGHT, 0, 3.3, -0.05));
    p.push(k::vb(2.5, 0.46, 1.9, FUR_SHADE, 0, 1.36, -0.02));
    p += k::pair(0.62, 0.48, 0.36, FUR_LIGHT, 0.55, 3.02, 0.96);
    p.push(k::vb(0.7, 0.42, 0.34, FUR_LIGHT, 0, 2.68, 1.06));

    // Head, face plate, brows, muzzle, nose and smile.
    p.push(k::vb(1.94, 1.55, 1.58, FUR, 0, 4.28, 0.5));
    p.push(k::vb(1.46, 1.04, 0.36, FUR_LIGHT, 0, 4.22, 1.34));
    p += k::pair(0.6, 0.22, 0.34, FUR_SHADE, 0.48, 4.68, 1.44);
    p.push(k::vb(0.98, 0.56, 0.5, FUR_SHADE, 0, 4.0, 1.6));
    p.push(k::vb(0.42, 0.3, 0.24, INK, 0, 4.12, 1.9));
    p.push(k::vb(0.56, 0.16, 0.2, FUR_LIGHT, 0, 3.8, 1.8));
    p += k::eyes(0.44, 4.32, 1.54, 0.34, INK, hx(0x7CE6E0));
    p += k::vpair(0.1, 0.1, 0.12, FUR_LIGHT, 0.38, 4.42, 1.64);

    // Ears, side fur and teal horns.
    p += k::pair(0.46, 0.44, 0.36, FUR, 1.12, 4.42, 0.46);
    p += k::pair(0.34, 0.7, 0.5, FUR_SHADE, 1.04, 3.86, 0.56);
    p += k::pair(0.4, 0.72, 0.4, HORN, 0.66, 5.08, 0.62);
    p += k::pair(0.32, 0.58, 0.32, HORN, 0.86, 5.58, 0.58);
    p += k::vpair(0.22, 0.26, 0.22, GLOW, 0.98, 5.94, 0.54);

    // Long arms with big hands.
    p += k::pair(1.08, 1.12, 1.08, FUR, 1.64, 3.0, 0.28);
    p += k::pair(0.92, 1.36, 0.92, FUR_SHADE, 1.92, 2.1, 0.34);
    p += k::pair(0.86, 1.25, 0.86, FUR, 2.02, 1.2, 0.48);
    p += k::pair(0.94, 0.56, 0.84, FUR_LIGHT, 2.06, 0.5, 0.62);
    p += k::pair(0.26, 0.22, 0.3, FUR_SHADE, 2.06, 0.38, 1.06);

    // Short legs and broad feet.
    p += k::pair(0.92, 0.92, 1.0, FUR_SHADE, 0.72, 0.48, 0.02);
    p += k::pair(1.28, 0.36, 1.46, FUR, 0.72, 0.18, 0.32);
    p += k::pair(0.36, 0.22, 0.34, ICE, 0.72, 0.14, 1.02);

    // Glowing ice shards on the back.
    p.push(k::vb(0.6, 1.38, 0.6, ICE, 0, 3.52, -0.96));
    p.push(k::vg(0.38, 0.52, 0.38, GLOW, 0, 4.44, -0.96));
    p += k::pair(0.46, 1.05, 0.48, ICE, 0.7, 3.38, -0.86);
    p += k::vpair(0.3, 0.38, 0.32, GLOW, 0.7, 4.06, -0.86);
    p += k::pair(0.34, 0.78, 0.38, ICY, 1.18, 3.28, -0.62);
    p.push(k::vb(0.42, 0.88, 0.44, ICY, 0, 3.35, -1.44));
    p.push(k::vg(0.26, 0.3, 0.28, GLOW, 0, 3.94, -1.44));

    // Chest crystal and forehead gem.
    p.push(k::vb(0.62, 0.62, 0.24, DEEP, 0, 2.42, 1.12));
    p.push(k::vg(0.42, 0.42, 0.26, GLOW, 0, 2.42, 1.2));
    p.push(k::vg(0.3, 0.34, 0.24, GLOW, 0, 4.66, 1.56));

    // Fur tufts on the flanks.
    p += k::pair(0.4, 0.72, 0.55, FUR_LIGHT, 1.26, 1.88, -0.32);
    p += k::pair(0.34, 0.48, 0.48, FUR_SHADE, 1.18, 2.72, 0.86);

    join(p).named("yetika")
}
