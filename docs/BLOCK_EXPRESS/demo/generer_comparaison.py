#!/usr/bin/env python3
"""BLOCK EXPRESS - démo comparative : un coffre voxel en 1, 2, 4 ou 16 teintes par face.

Génère les images de docs/BLOCK_EXPRESS/demo/ :
  - coffre_1_couleur.png
  - coffre_2_teintes.png
  - coffre_4_teintes.png
  - coffre_16_teintes.png
  - coffre_reference_haute_densite.png
  - comparaison_coffre.png (planche 2x2 + zoom sur une face)
  - comparaison_coffre_4_16_hp.png (4 teintes vs 16 teintes vs référence haute densité)

Prérequis : Python 3.10+ et Pillow (pip install pillow). Aucune dépendance ajoutée au dépôt.
Lancer depuis la racine du dépôt :
    python3 docs/BLOCK_EXPRESS/demo/generer_comparaison.py

Règles simulées :
  - voxel de base = 4 studs ; budget du coffre : cible 150 triangles, max 350.
  - 1 face exposée = 2 triangles ; les faces cachées entre voxels sont supprimées
    (les 6 orientations comptent dans le total, même celles cachées à la caméra).
  - Dans Roblox, les 4 teintes d'une face viennent d'une tuile de texture 2x2
    (SurfaceAppearance, ColorMap, ResamplerMode = Pixelated) : 0 triangle en plus.
  - Variante E : 16 teintes par face via une tuile 4x4 (16 quadrants). Même maillage
    que C (144 triangles) ; les 16 teintes sont interpolées entre les 4 teintes du matériau.
  - Ici, les quadrants sont dessinés directement pour montrer le rendu attendu.
"""

from __future__ import annotations

import math
import os
from pathlib import Path

try:
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
except ImportError:  # pragma: no cover
    raise SystemExit(
        "Pillow est requis pour générer les images : python3 -m pip install pillow"
    ) from None

VOXEL_STUDS = 4.0  # taille d'un voxel de base, en studs

# 4 teintes par matériau : clair, base, foncé, très foncé (voir l'annexe budget de polygones).
PALETTES: dict[str, list[tuple[int, int, int]]] = {
    "bois": [(0xC9, 0x9A, 0x63), (0xA9, 0x78, 0x45), (0x83, 0x59, 0x2F), (0x5E, 0x3D, 0x1F)],
    "metal": [(0x8D, 0x96, 0xA3), (0x6A, 0x73, 0x80), (0x4A, 0x52, 0x5E), (0x2F, 0x35, 0x40)],
    "or": [(0xFF, 0xE9, 0x8A), (0xF2, 0xC1, 0x4E), (0xC9, 0x92, 0x2D), (0x8E, 0x64, 0x18)],
}

def mix_tone(palette: list[tuple[int, int, int]], t: float) -> tuple[int, int, int]:
    """Couleur interpolée entre les 4 teintes d'une palette (t : 0 = clair, 3 = très foncé)."""
    t = max(0.0, min(3.0, t))
    low = int(math.floor(t))
    high = min(3, low + 1)
    f = t - low
    a, b = palette[low], palette[high]
    return tuple(int(round(a[i] * (1 - f) + b[i] * f)) for i in range(3))


def sixteen_colors(material: str) -> list[list[tuple[int, int, int]]]:
    """Grille 4x4 de 16 teintes pour une face : grid[ligne][colonne], ligne 0 = bas.

    Dégradé diagonal : clair en haut à gauche, très foncé en bas à droite. Les 16 teintes
    sont interpolées entre les 4 teintes de la palette du matériau.
    """
    palette = PALETTES[material]
    grid: list[list[tuple[int, int, int]]] = []
    for row in range(4):
        line: list[tuple[int, int, int]] = []
        for col in range(4):
            diagonal = (col + (3 - row)) / 6.0  # 0 haut-gauche -> 1 bas-droite
            across = (col - (3 - row) + 3) / 6.0  # 0..1 : départage les égalités
            t = 3.0 * (0.85 * diagonal + 0.15 * across)
            line.append(mix_tone(palette, t))
        grid.append(line)
    return grid


# Thème UI BLOCK EXPRESS.
CREAM = (0xF6, 0xEE, 0xDB)
PANEL = (0xFF, 0xFD, 0xF7)
INK = (0x17, 0x3B, 0x4D)
INK_SOFT = (0x4A, 0x64, 0x73)
CORAL = (0xFF, 0x6B, 0x4A)

# Ombrage par orientation de face (la lumière vient du haut / de la gauche).
VISIBLE_ORIENTATIONS = ("+X", "+Y", "+Z")
FACE_SHADE = {"+Y": 1.00, "+Z": 0.88, "+X": 0.76}

# Caméra orthographique (yaw autour de Y, pitch vers le bas), en degrés.
YAW_DEG = 35.0
PITCH_DEG = 27.0


# ---------------------------------------------------------------------------
# Modèle voxel
# ---------------------------------------------------------------------------


def build_chest_base() -> dict[tuple[int, int, int], str]:
    """Coffre en voxels de 4 studs : 5 (largeur) x 4 (hauteur) x 2 (profondeur).

    Corps 5x3x2, couvercle bombé 3x1x2 au centre, colonnes de ferrures en x=1 et x=3,
    coins dorés en bas et serrure dorée au centre de la façade (z=1).
    """
    voxels: dict[tuple[int, int, int], str] = {}
    for y in range(0, 3):
        for x in range(0, 5):
            for z in range(0, 2):
                voxels[(x, y, z)] = "bois"
    for x in range(1, 4):
        for z in range(0, 2):
            voxels[(x, 3, z)] = "bois"

    # Deux bandes de ferrures verticales (colonnes x=1 et x=3).
    for (x, y, z) in list(voxels):
        if x in (1, 3):
            voxels[(x, y, z)] = "metal"

    # Coins dorés au sol + plaque de serrure et loquet sur la façade.
    gold_cells = [
        (0, 0, 0), (0, 0, 1), (4, 0, 0), (4, 0, 1),
        (2, 1, 1), (2, 2, 1), (2, 3, 1),
    ]
    for cell in gold_cells:
        voxels[cell] = "or"
    return voxels


def sub_tint(sx: int, sy: int, sz: int) -> int:
    """Teinte d'un sous-voxel de 2 studs (variante D) : 0=clair ... 3=très foncé.

    La lumière vient du haut, de la gauche (x petit) et de l'arrière (z petit).
    """
    score = (1 - sx) + sy + (1 - sz)  # 0..3
    return 3 - score


def build_chest_high_density(
    base: dict[tuple[int, int, int], str],
) -> dict[tuple[int, int, int], tuple[str, int]]:
    """Grille x2 (voxels de 2 studs) : 8 sous-voxels par voxel, 1 teinte unie chacun."""
    voxels: dict[tuple[int, int, int], tuple[str, int]] = {}
    for (x, y, z), material in base.items():
        for sx in (0, 1):
            for sy in (0, 1):
                for sz in (0, 1):
                    voxels[(2 * x + sx, 2 * y + sy, 2 * z + sz)] = (
                        material,
                        sub_tint(sx, sy, sz),
                    )
    return voxels


# ---------------------------------------------------------------------------
# Géométrie : faces exposées, comptage
# ---------------------------------------------------------------------------

# Coins de chaque face, dans un ordre autour du quad, par orientation.
FACE_CORNERS = {
    "+X": ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)),
    "-X": ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)),
    "+Y": ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)),
    "-Y": ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)),
    "+Z": ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)),
    "-Z": ((0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)),
}
FACE_NEIGHBOR = {
    "+X": (1, 0, 0),
    "-X": (-1, 0, 0),
    "+Y": (0, 1, 0),
    "-Y": (0, -1, 0),
    "+Z": (0, 0, 1),
    "-Z": (0, 0, -1),
}


def exposed_faces(voxels, visible_only: bool = False):
    """Faces exposées : (orientation, coins 3D, case, matériau, teinte fixe ou None)."""
    faces = []
    orientations = VISIBLE_ORIENTATIONS if visible_only else tuple(FACE_CORNERS)
    for (x, y, z), value in voxels.items():
        material, tint = value if isinstance(value, tuple) else (value, None)
        for orientation in orientations:
            dx, dy, dz = FACE_NEIGHBOR[orientation]
            if (x + dx, y + dy, z + dz) in voxels:
                continue
            corners = tuple(
                (x + cx, y + cy, z + cz) for (cx, cy, cz) in FACE_CORNERS[orientation]
            )
            faces.append((orientation, corners, (x, y, z), material, tint))
    return faces


def measure(voxels, zones_per_face: int, voxel_studs: float) -> dict:
    faces = exposed_faces(voxels, visible_only=False)
    return {
        "voxels": len(voxels),
        "voxel_studs": voxel_studs,
        "faces": len(faces),
        "triangles": 2 * len(faces),
        "zones_per_face": zones_per_face,
        "apparent_zones": zones_per_face * len(faces),
    }


# ---------------------------------------------------------------------------
# Rendu
# ---------------------------------------------------------------------------


def camera():
    yaw = math.radians(YAW_DEG)
    pitch = math.radians(PITCH_DEG)
    # Direction du centre vers la caméra.
    d = (math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
    # right = normalize(cross(up, d))
    rx, ry, rz = d[2], 0.0, -d[0]
    rn = math.sqrt(rx * rx + ry * ry + rz * rz)
    right = (rx / rn, ry / rn, rz / rn)
    # up_cam = cross(d, right)
    u = (
        d[1] * right[2] - d[2] * right[1],
        d[2] * right[0] - d[0] * right[2],
        d[0] * right[1] - d[1] * right[0],
    )
    return d, right, u


def shade(rgb, factor):
    return tuple(max(0, min(255, int(round(c * factor)))) for c in rgb)


def bilinear(p00, p10, p11, p01, u, v):
    """p00 = bas-gauche, p10 = bas-droite, p11 = haut-droite, p01 = haut-gauche."""
    bx = p00[0] * (1 - u) + p10[0] * u
    by = p00[1] * (1 - u) + p10[1] * u
    tx = p01[0] * (1 - u) + p11[0] * u
    ty = p01[1] * (1 - u) + p11[1] * u
    return (bx * (1 - v) + tx * v, by * (1 - v) + ty * v)


def sub_quad(p00, p10, p11, p01, u0, u1, v0, v1):
    return [
        bilinear(p00, p10, p11, p01, u0, v0),
        bilinear(p00, p10, p11, p01, u1, v0),
        bilinear(p00, p10, p11, p01, u1, v1),
        bilinear(p00, p10, p11, p01, u0, v1),
    ]


def screen_quad_basis(points_2d):
    """Ordonne 4 coins écran : bas-gauche, bas-droite, haut-droite, haut-gauche."""
    ordered = sorted(points_2d, key=lambda p: p[1])
    top = sorted(ordered[:2], key=lambda p: p[0])
    bottom = sorted(ordered[2:], key=lambda p: p[0])
    tl, tr = top
    bl, br = bottom
    return bl, br, tr, tl  # p00, p10, p11, p01


def render_mesh(
    voxels,
    mode: str,
    width: int,
    height: int,
    area_top: int,
    area_bottom: int,
    supersample: int = 2,
):
    """Rend le maillage en RGBA (fond transparent)."""
    d, right, up = camera()
    faces = exposed_faces(voxels, visible_only=True)
    voxel_studs = VOXEL_STUDS if mode != "sub" else VOXEL_STUDS / 2.0

    # Centre du volume : grille 5 x 4 x 2 voxels de 4 studs (ou 10 x 8 x 4 de 2 studs).
    grid_dims = (5, 4, 2) if mode != "sub" else (10, 8, 4)
    center = (
        grid_dims[0] * voxel_studs / 2.0,
        grid_dims[1] * voxel_studs / 2.0,
        grid_dims[2] * voxel_studs / 2.0,
    )

    def project_raw(point):
        px = point[0] * voxel_studs - center[0]
        py = point[1] * voxel_studs - center[1]
        pz = point[2] * voxel_studs - center[2]
        return (
            px * right[0] + py * right[1] + pz * right[2],
            -(px * up[0] + py * up[1] + pz * up[2]),
        )

    # Cadrage automatique sur les faces visibles.
    raw_points = [project_raw(corner) for face in faces for corner in face[1]]
    min_x = min(p[0] for p in raw_points)
    max_x = max(p[0] for p in raw_points)
    min_y = min(p[1] for p in raw_points)
    max_y = max(p[1] for p in raw_points)
    bw = max(1e-6, max_x - min_x)
    bh = max(1e-6, max_y - min_y)

    margin_x = 70
    margin_y = 26
    area_h = area_bottom - area_top
    scale = min((width - 2 * margin_x) / bw, (area_h - 2 * margin_y) / bh)
    off_x = (width - bw * scale) / 2.0 - min_x * scale
    off_y = area_top + (area_h - bh * scale) / 2.0 - min_y * scale

    def to_screen(raw):
        return (off_x + raw[0] * scale, off_y + raw[1] * scale)

    # Tri du plus lointain au plus proche (depth = dot(centroid, d)).
    def face_depth(face):
        corners = face[1]
        cx = sum(c[0] for c in corners) / 4.0
        cy = sum(c[1] for c in corners) / 4.0
        cz = sum(c[2] for c in corners) / 4.0
        return cx * d[0] + cy * d[1] + cz * d[2]

    faces_sorted = sorted(faces, key=face_depth)

    ss = supersample
    canvas = Image.new("RGBA", (width * ss, height * ss), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)

    for orientation, corners, cell, material, fixed_tint in faces_sorted:
        palette = PALETTES[material]
        shade_factor = FACE_SHADE[orientation]
        raw_2d = [project_raw(c) for c in corners]
        pts = [(x * ss, y * ss) for x, y in (to_screen(p) for p in raw_2d)]
        bl, br, tr, tl = screen_quad_basis(pts)
        p00, p10, p11, p01 = bl, br, tr, tl

        if mode == "flat":
            draw.polygon(
                [p00, p10, p11, p01], fill=shade(palette[1], shade_factor) + (255,)
            )
        elif mode == "two":
            # Deux zones : moitié haute = clair, moitié basse = foncé (2 des 4 teintes).
            draw.polygon(
                sub_quad(p00, p10, p11, p01, 0, 1, 0.0, 0.5),
                fill=shade(palette[2], shade_factor) + (255,),
            )
            draw.polygon(
                sub_quad(p00, p10, p11, p01, 0, 1, 0.5, 1.0),
                fill=shade(palette[0], shade_factor) + (255,),
            )
        elif mode == "four":
            # Quatre quadrants 2x2 : clair (haut-gauche), base (haut-droit),
            # foncé (bas-gauche), très foncé (bas-droit).
            quads = [
                (0.0, 0.5, 0.0, 0.5, palette[2]),  # bas-gauche : foncé
                (0.5, 1.0, 0.0, 0.5, palette[3]),  # bas-droit : très foncé
                (0.0, 0.5, 0.5, 1.0, palette[0]),  # haut-gauche : clair
                (0.5, 1.0, 0.5, 1.0, palette[1]),  # haut-droit : base
            ]
            for u0, u1, v0, v1, color in quads:
                draw.polygon(
                    sub_quad(p00, p10, p11, p01, u0, u1, v0, v1),
                    fill=shade(color, shade_factor) + (255,),
                )
        elif mode == "sixteen":
            # Seize quadrants 4x4 par face : 16 teintes interpolées, 0 triangle en plus.
            grid = sixteen_colors(material)
            eps = 0.012  # léger recouvrement pour éviter les coutures entre quadrants
            for row in range(4):
                for col in range(4):
                    u0 = max(0.0, col / 4.0 - eps)
                    u1 = min(1.0, (col + 1) / 4.0 + eps)
                    v0 = max(0.0, row / 4.0 - eps)
                    v1 = min(1.0, (row + 1) / 4.0 + eps)
                    draw.polygon(
                        sub_quad(p00, p10, p11, p01, u0, u1, v0, v1),
                        fill=shade(grid[row][col], shade_factor) + (255,),
                    )
        elif mode == "sub":
            # 1 teinte unie par sous-voxel de 2 studs.
            tint = 1 if fixed_tint is None else fixed_tint
            draw.polygon(
                [p00, p10, p11, p01],
                fill=shade(palette[tint], shade_factor) + (255,),
            )
        else:  # pragma: no cover
            raise ValueError(f"mode inconnu : {mode}")

    mesh = canvas.resize((width, height), Image.Resampling.LANCZOS)

    # Ombre au sol douce, sous le coffre.
    base_corners = [
        (0, 0, 0),
        (grid_dims[0], 0, 0),
        (grid_dims[0], 0, grid_dims[2]),
        (0, 0, grid_dims[2]),
    ]
    base_pts = [to_screen(project_raw(c)) for c in base_corners]
    bx0 = min(p[0] for p in base_pts)
    bx1 = max(p[0] for p in base_pts)
    by0 = min(p[1] for p in base_pts)
    by1 = max(p[1] for p in base_pts)
    shadow = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow)
    cx = (bx0 + bx1) / 2.0
    cy = by0 + (by1 - by0) * 0.62
    rx = (bx1 - bx0) * 0.56
    ry = max(14.0, (by1 - by0) * 0.24)
    sdraw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(23, 59, 77, 46))
    shadow = shadow.filter(ImageFilter.GaussianBlur(12))

    out = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    out.alpha_composite(shadow)
    out.alpha_composite(mesh)
    return out


# ---------------------------------------------------------------------------
# Composition des planches
# ---------------------------------------------------------------------------


# Polices : il faut une police TrueType qui contient les accents français.
# Le script cherche dans DEMO_FONT_DIR (variable d'environnement), ~/.fonts,
# ~/.local/share/fonts, puis les dossiers système usuels (Linux, macOS, Windows).
FONT_DIRS = [
    os.environ.get("DEMO_FONT_DIR", ""),
    str(Path.home() / ".fonts"),
    str(Path.home() / ".local/share/fonts"),
    "/usr/share/fonts/truetype/dejavu",
    "/usr/share/fonts/dejavu",
    "/usr/share/fonts/TTF",
    "/usr/share/fonts/truetype/liberation",
    "/usr/share/fonts/truetype/liberation2",
    "/Library/Fonts",
    "/System/Library/Fonts/Supplemental",
    "/System/Library/Fonts",
    "C:/Windows/Fonts",
]
FONT_NAMES_REGULAR = [
    "DejaVuSans.ttf",
    "LiberationSans-Regular.ttf",
    "Arial.ttf",
    "arial.ttf",
    "segoeui.ttf",
    "Helvetica.ttc",
]
FONT_NAMES_BOLD = [
    "DejaVuSans-Bold.ttf",
    "LiberationSans-Bold.ttf",
    "Arial Bold.ttf",
    "arialbd.ttf",
    "segoeuib.ttf",
    "Helvetica.ttc",
]


def _find_font(names: list[str]) -> str | None:
    for directory in FONT_DIRS:
        if not directory:
            continue
        for name in names:
            candidate = Path(directory) / name
            if candidate.is_file():
                return str(candidate)
    return None


_REGULAR_PATH = _find_font(FONT_NAMES_REGULAR)
_BOLD_PATH = _find_font(FONT_NAMES_BOLD) or _REGULAR_PATH
_FONT_CACHE: dict[tuple[int, bool], ImageFont.FreeTypeFont] = {}


def font(size: int, bold: bool = False):
    key = (size, bold)
    if key in _FONT_CACHE:
        return _FONT_CACHE[key]
    path = _BOLD_PATH if bold else _REGULAR_PATH
    if path is not None:
        loaded = ImageFont.truetype(path, size=size)
    else:
        # Repli : la police par défaut de Pillow peut ne pas afficher les accents.
        try:
            loaded = ImageFont.load_default(size=size)
        except TypeError:  # Pillow ancien
            loaded = ImageFont.load_default()
    _FONT_CACHE[key] = loaded
    return loaded


def text_width(draw: ImageDraw.ImageDraw, text: str, fnt) -> int:
    box = draw.textbbox((0, 0), text, font=fnt)
    return box[2] - box[0]


def draw_panel(title: str, subtitle: str, metrics: str, mesh_img: Image.Image, size=(900, 760)):
    w, h = size
    img = Image.new("RGB", (w, h), CREAM)
    draw = ImageDraw.Draw(img)

    # Barre d'accent + titres.
    draw.rounded_rectangle([40, 34, 48, 86], radius=4, fill=CORAL)
    draw.text((64, 30), title, font=font(33, bold=True), fill=INK)
    draw.text((66, 77), subtitle, font=font(20), fill=INK_SOFT)

    img.paste(mesh_img, (0, 0), mesh_img)

    # Pied de panneau : mesures.
    f_metric = font(21)
    tw = text_width(draw, metrics, f_metric)
    draw.rounded_rectangle(
        [(w - tw) / 2 - 22, h - 58, (w + tw) / 2 + 22, h - 18],
        radius=20,
        fill=PANEL,
        outline=(0xD9, 0xCD, 0xB6),
        width=2,
    )
    draw.text(((w - tw) / 2, h - 50), metrics, font=f_metric, fill=INK)
    return img


def draw_zoom_tile(draw: ImageDraw.ImageDraw, x: int, y: int, size_px: int, kind: str):
    palette = PALETTES["bois"]
    shade_factor = FACE_SHADE["+Z"]
    col = lambda i: shade(palette[i], shade_factor)  # noqa: E731
    x0, y0, x1, y1 = x, y, x + size_px, y + size_px
    mx = (x0 + x1) // 2
    my = (y0 + y1) // 2
    if kind == "flat":
        draw.rectangle([x0, y0, x1, y1], fill=col(1))
    elif kind == "two":
        draw.rectangle([x0, y0, x1, my], fill=col(0))
        draw.rectangle([x0, my, x1, y1], fill=col(2))
    elif kind == "sixteen":
        # 16 quadrants 4x4 : ligne 0 de la grille = bas de la face.
        grid = sixteen_colors("bois")
        cell = size_px / 4.0
        for r in range(4):
            for c in range(4):
                cx0 = int(round(x0 + c * cell))
                cx1 = int(round(x0 + (c + 1) * cell))
                cy0 = int(round(y0 + r * cell))
                cy1 = int(round(y0 + (r + 1) * cell))
                draw.rectangle([cx0, cy0, cx1, cy1], fill=shade(grid[3 - r][c], shade_factor))
    elif kind == "hp":
        # Référence haute densité : 4 vrais sous-voxels de 2 studs (face avant, z = 1).
        draw.rectangle([x0, y0, mx, my], fill=shade(palette[sub_tint(0, 1, 1)], shade_factor))
        draw.rectangle([mx, y0, x1, my], fill=shade(palette[sub_tint(1, 1, 1)], shade_factor))
        draw.rectangle([x0, my, mx, y1], fill=shade(palette[sub_tint(0, 0, 1)], shade_factor))
        draw.rectangle([mx, my, x1, y1], fill=shade(palette[sub_tint(1, 0, 1)], shade_factor))
    else:
        draw.rectangle([x0, y0, mx, my], fill=col(0))  # haut-gauche : clair
        draw.rectangle([mx, y0, x1, my], fill=col(1))  # haut-droit : base
        draw.rectangle([x0, my, mx, y1], fill=col(2))  # bas-gauche : foncé
        draw.rectangle([mx, my, x1, y1], fill=col(3))  # bas-droit : très foncé
    draw.rounded_rectangle([x0, y0, x1, y1], radius=10, outline=INK, width=3)
    # Axes discrets pour montrer les zones (sans masquer les couleurs).
    if kind == "two":
        draw.line([x0 + 4, my, x1 - 4, my], fill=INK, width=2)
    elif kind in ("four", "hp"):
        draw.line([mx, y0 + 4, mx, y1 - 4], fill=INK, width=2)
        draw.line([x0 + 4, my, x1 - 4, my], fill=INK, width=2)


def draw_compare_4_16_hp_panel() -> Image.Image:
    """Panneau « zoom + chiffres » de la planche 4 teintes / 16 teintes / HP."""
    w, h = 900, 760
    img = Image.new("RGB", (w, h), CREAM)
    draw = ImageDraw.Draw(img)

    draw.rounded_rectangle([40, 34, 48, 86], radius=4, fill=CORAL)
    draw.text((64, 30), "Zoom sur une face de bois", font=font(33, bold=True), fill=INK)
    draw.text(
        (66, 77),
        "4 teintes (2 × 2), 16 teintes (4 × 4) et vrais voxels de 2 studs",
        font=font(20),
        fill=INK_SOFT,
    )

    tile = 170
    tile_y = 126
    xs = (60, 365, 670)
    items = [
        ("four", "C · 4 teintes (2 × 2)", "4 zones · 144 tris"),
        ("sixteen", "E · 16 teintes (4 × 4)", "16 zones · 144 tris"),
        ("hp", "D · HP : 4 vrais voxels", "4 zones · 576 tris"),
    ]
    f_label = font(19, bold=True)
    f_small = font(17)
    for x, (kind, label, sub) in zip(xs, items):
        draw_zoom_tile(draw, x, tile_y, tile, kind)
        lw = text_width(draw, label, f_label)
        draw.text((x + (tile - lw) / 2, tile_y + tile + 12), label, font=f_label, fill=INK)
        sw = text_width(draw, sub, f_small)
        draw.text((x + (tile - sw) / 2, tile_y + tile + 40), sub, font=f_small, fill=INK_SOFT)

    f_line = font(18)
    lines = [
        "C · 4 teintes : 4 zones par face → 288 zones perçues · 144 tris · 0,50 tri/zone.",
        "E · 16 teintes : 16 zones par face → 1 152 zones perçues · 144 tris · 0,125 tri/zone.",
        "D · HP 2 studs : 288 voxels réels → 288 zones · 576 tris · 2,00 tris/zone.",
        "E garde le maillage de C (0 triangle en plus) : 4× plus de zones que C et que D,",
        "avec 4× moins de triangles que D, soit 16× meilleur rapport triangles / zone que D.",
    ]
    for i, line in enumerate(lines):
        draw.text((48, 372 + i * 34), line, font=f_line, fill=INK)

    draw.rounded_rectangle(
        [48, 536, w - 48, 724], radius=16, fill=PANEL, outline=(0xD9, 0xCD, 0xB6), width=2
    )
    f_note = font(17)
    notes = [
        "Roblox : E se fait avec une tuile de 16 × 16 px (16 cases de 4 px) dans l'atlas héros dédié",
        "128 × 128 px (64 tuiles) ; C : 256 tuiles de 8 × 8 px dans l'atlas commun 128 × 128 px.",
        "Limites : 4 par défaut · 16 max (liste fermée héros) · 2 (≤ 80 tris) · 1 placeholder.",
        "C et E : même maillage, même coût GPU ; seule la texture change.",
        "Budget coffre (cible 150, max 350) : C et E = 144 tris (OK) ; D = 576 tris (hors budget).",
    ]
    for i, note in enumerate(notes):
        draw.text((70, 548 + i * 34), note, font=f_note, fill=INK_SOFT)
    return img


def build_compare_4_16_hp(panels: dict[str, Image.Image], info_panel: Image.Image, out_path: Path):
    """Planche : C (4 teintes) vs E (16 teintes) vs D (référence haute densité)."""
    w = 1800
    header_h = 128
    panel_w, panel_h = 900, 760
    h = header_h + 2 * panel_h

    img = Image.new("RGB", (w, h), CREAM)
    draw = ImageDraw.Draw(img)
    draw.text(
        (40, 26),
        "BLOCK EXPRESS — Coffre voxel : 4 teintes, 16 teintes et référence haute densité",
        font=font(32, bold=True),
        fill=INK,
    )
    draw.text(
        (42, 80),
        "Même géométrie de voxels de 4 studs, même cadrage, mêmes palettes. Seule la texture change. "
        "C et E : 144 triangles · D (2 studs) : 576 triangles.",
        font=font(21),
        fill=INK_SOFT,
    )

    positions = {
        "four": (0, header_h),
        "sixteen": (panel_w, header_h),
        "sub": (0, header_h + panel_h),
    }
    for key, (px, py) in positions.items():
        img.paste(panels[key], (px, py))
    img.paste(info_panel, (panel_w, header_h + panel_h))

    img.save(out_path, optimize=True)
    return img


def build_composite(panels: dict[str, Image.Image], out_path: Path):
    w = 1800
    header_h = 128
    panel_w, panel_h = 900, 760
    zoom_h = 292
    h = header_h + 2 * panel_h + zoom_h

    img = Image.new("RGB", (w, h), CREAM)
    draw = ImageDraw.Draw(img)

    draw.text((40, 24), "BLOCK EXPRESS — Un coffre voxel : 1, 2 ou 4 teintes par face", font=font(38, bold=True), fill=INK)
    draw.text(
        (42, 80),
        "Même géométrie de voxels de 4 studs, même cadrage, mêmes palettes. Seule la couleur change. "
        "Budget du coffre : cible 150 triangles, max 350.",
        font=font(21),
        fill=INK_SOFT,
    )

    order = [("flat", "A"), ("two", "B"), ("four", "C"), ("sub", "D")]
    for index, (mode, _letter) in enumerate(order):
        col = index % 2
        row = index // 2
        img.paste(panels[mode], (col * panel_w, header_h + row * panel_h))

    # Bande de zoom : motif d'une face de bois pour chaque méthode.
    y0 = header_h + 2 * panel_h
    draw.line([40, y0, w - 40, y0], fill=(0xD9, 0xCD, 0xB6), width=2)
    draw.text((40, y0 + 18), "Zoom sur une face de bois (tuile de texture 2×2, 0 triangle en plus)", font=font(25, bold=True), fill=INK)

    tile = 150
    gap = 74
    start_x = 48
    tile_y = y0 + 72
    items = [
        ("flat", "1 couleur", "1 zone", "144 tris"),
        ("two", "2 teintes", "2 zones", "144 tris"),
        ("four", "4 teintes (2 × 2)", "4 zones", "144 tris"),
    ]
    f_label = font(20, bold=True)
    f_small = font(17)
    for i, (kind, label, zones, tris) in enumerate(items):
        tx = start_x + i * (tile + gap)
        draw_zoom_tile(draw, tx, tile_y, tile, kind)
        draw.text((tx, tile_y + tile + 10), label, font=f_label, fill=INK)
        draw.text((tx, tile_y + tile + 38), f"{zones} · {tris}", font=f_small, fill=INK_SOFT)

    # Rappel à droite du zoom.
    note_x = start_x + 3 * tile + 2 * gap + 36
    notes = [
        "A · 1 couleur : plat, aucune variation par face.",
        "B · 2 teintes : contraste haut/bas, lecture correcte en petit.",
        "C · 4 teintes : 4 quadrants par face → illusion de 4 sous-blocs de 2 studs.",
        "D · référence : vrais voxels de 2 studs, 1 teinte unie chacun = 576 triangles.",
    ]
    f_note = font(19)
    for i, line in enumerate(notes):
        draw.text((note_x, tile_y + 6 + i * 33), line, font=f_note, fill=INK)

    img.save(out_path, optimize=True)
    return img


def main():
    here = Path(__file__).resolve().parent
    base = build_chest_base()
    high_density = build_chest_high_density(base)

    variants = {
        "flat": {
            "voxels": base,
            "mode": "flat",
            "zones": 1,
            "voxel_studs": VOXEL_STUDS,
            "title": "A · 1 couleur par voxel",
            "subtitle": "1 teinte unie par face — la géométrie reste identique",
            "file": "coffre_1_couleur.png",
        },
        "two": {
            "voxels": base,
            "mode": "two",
            "zones": 2,
            "voxel_studs": VOXEL_STUDS,
            "title": "B · 2 teintes par face",
            "subtitle": "Moitié haute claire, moitié basse foncée",
            "file": "coffre_2_teintes.png",
        },
        "four": {
            "voxels": base,
            "mode": "four",
            "zones": 4,
            "voxel_studs": VOXEL_STUDS,
            "title": "C · 4 teintes par face (2 × 2)",
            "subtitle": "Quatre quadrants par face : clair, base, foncé, très foncé",
            "file": "coffre_4_teintes.png",
        },
        "sixteen": {
            "voxels": base,
            "mode": "sixteen",
            "zones": 16,
            "voxel_studs": VOXEL_STUDS,
            "title": "E · 16 teintes par face (4 × 4)",
            "subtitle": "Seize quadrants par face : 16 teintes interpolées, même géométrie",
            "file": "coffre_16_teintes.png",
        },
        "sub": {
            "voxels": high_density,
            "mode": "sub",
            "zones": 1,
            "voxel_studs": VOXEL_STUDS / 2.0,
            "title": "D · Référence haute densité",
            "subtitle": "Voxels de 2 studs (× 8 de voxels), 1 teinte unie par voxel",
            "file": "coffre_reference_haute_densite.png",
        },
    }

    panels = {}
    measures = {}
    for key, variant in variants.items():
        voxels = variant["voxels"]
        m = measure(voxels, variant["zones"], variant["voxel_studs"])
        measures[key] = m
        mesh_img = render_mesh(
            voxels,
            variant["mode"],
            width=900,
            height=760,
            area_top=118,
            area_bottom=696,
        )
        zones_txt = f"{m['apparent_zones']:,}".replace(",", " ")
        metrics = (
            f"{m['voxels']} voxels · {m['faces']} faces exposées · "
            f"{m['triangles']} triangles · {zones_txt} zones perçues"
        )
        panel = draw_panel(variant["title"], variant["subtitle"], metrics, mesh_img)
        panels[key] = panel
        panel.save(here / variant["file"], optimize=True)

    build_composite(panels, here / "comparaison_coffre.png")
    build_compare_4_16_hp(
        panels, draw_compare_4_16_hp_panel(), here / "comparaison_coffre_4_16_hp.png"
    )

    if _REGULAR_PATH is None:
        print("AVERTISSEMENT : aucune police TrueType trouvée ; les accents peuvent manquer.")
        print("Définir DEMO_FONT_DIR vers un dossier contenant DejaVuSans.ttf (et DejaVuSans-Bold.ttf).")

    # Rapport texte dans la console (sert au README).
    print("Mesures du coffre voxel")
    print(f"{'Variante':<36} {'Voxels':>7} {'Faces':>6} {'Tris':>6} {'Zones':>6} {'Tris/zone':>10}")
    labels = {
        "flat": "A · 1 couleur par voxel (4 studs)",
        "two": "B · 2 teintes par face (4 studs)",
        "four": "C · 4 teintes par face (4 studs)",
        "sixteen": "E · 16 teintes par face (4 studs)",
        "sub": "D · référence 2 studs (1 teinte)",
    }
    for key in ("flat", "two", "four", "sixteen", "sub"):
        m = measures[key]
        ratio = m["triangles"] / m["apparent_zones"]
        print(
            f"{labels[key]:<36} {m['voxels']:>7} {m['faces']:>6} {m['triangles']:>6} "
            f"{m['apparent_zones']:>6} {ratio:>10.2f}"
        )
    print()
    print("Budget coffre : cible 150 triangles, max 350.")
    for key in ("flat", "two", "four", "sixteen"):
        ok = measures[key]["triangles"] <= 350
        print(f"  {key}: {measures[key]['triangles']} triangles -> {'OK' if ok else 'DÉPASSEMENT'}")
    print(f"  D (référence) : {measures['sub']['triangles']} triangles -> DÉPASSEMENT du budget (démonstration)")
    print()
    for name in (
        "coffre_1_couleur.png",
        "coffre_2_teintes.png",
        "coffre_4_teintes.png",
        "coffre_16_teintes.png",
        "coffre_reference_haute_densite.png",
        "comparaison_coffre.png",
        "comparaison_coffre_4_16_hp.png",
    ):
        p = here / name
        print(f"  {name}: {p.stat().st_size / 1024:.0f} Ko")


if __name__ == "__main__":
    main()
