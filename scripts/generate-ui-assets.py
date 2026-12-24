#!/usr/bin/env python3
"""Generate the BLOCK EXPRESS phase 8 UI assets (SVG) and their manifest.

45 icons (20 resources, 8 navigation, 5 rarity, 4 actions, 4 items, 4 status), the logo and the
illustrated biome map. In game the client uses procedural glyphs from IconDefs; these SVGs are the
source files ready to upload to Roblox on a PC. English comments/ids, French map labels.

Usage: python3 scripts/generate-ui-assets.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "BLOCK_EXPRESS", "ui")
ICONS_DIR = os.path.join(OUT_DIR, "icons")

PALETTE = {
    "cream": "#f6ecd9", "ink": "#1d2433", "coral": "#e46a4f", "coralDeep": "#b8422f",
    "gold": "#d9a441", "gain": "#3f9b63", "warn": "#c44536", "muted": "#7b8794",
    "nature": "#4f8a5b", "crystal": "#8b7fd1", "ice": "#7fb6d9", "sky": "#5b8fc9",
    "fire": "#d96b3c", "teal": "#3f8f8a", "purple": "#7a5cc4", "white": "#fffaf0",
    "surface": "#fbf4e6", "off": "#d8cfbf", "coralDeep2": "#b8422f",
}

# id: (glyph, tone, category, label FR)
ICONS = {
    "BoisDeSylve": ("B", "nature", "resource", "Bois de Sylve"),
    "Sporange": ("S", "coral", "resource", "Sporange"),
    "FibreDeMousse": ("F", "gain", "resource", "Fibre de Mousse"),
    "SeveCristalline": ("V", "ice", "resource", "Sève Cristalline"),
    "SableDeVerre": ("G", "gold", "resource", "Sable de Verre"),
    "EclatDAmbre": ("A", "fire", "resource", "Éclat d'Ambre"),
    "EclatDeQuartz": ("Q", "sky", "resource", "Éclat de Quartz"),
    "CoeurDeSoleil": ("O", "gold", "resource", "Cœur de Soleil"),
    "GlaceBleue": ("I", "ice", "resource", "Glace Bleue"),
    "NeigeTassee": ("N", "white", "resource", "Neige Tassée"),
    "MineraiDeGivre": ("M", "sky", "resource", "Minerai de Givre"),
    "EclatDAurore": ("R", "purple", "resource", "Éclat d'Aurore"),
    "BoisFlottant": ("D", "nature", "resource", "Bois Flottant"),
    "PlumeDeNuage": ("P", "white", "resource", "Plume de Nuage"),
    "EtherLeger": ("E", "crystal", "resource", "Éther Léger"),
    "EclatDEtoile": ("T", "gold", "resource", "Éclat d'Étoile"),
    "Basalte": ("K", "ink", "resource", "Basalte"),
    "Soufre": ("U", "gold", "resource", "Soufre"),
    "BraiseVive": ("W", "fire", "resource", "Braise Vive"),
    "CoeurDeMagma": ("C", "coralDeep", "resource", "Cœur de Magma"),
    "nav_menu": ("☰", "ink", "nav", "Menu"),
    "nav_inventory": ("▣", "teal", "nav", "Inventaire"),
    "nav_map": ("◈", "sky", "nav", "Carte"),
    "nav_train": ("▤", "coralDeep", "nav", "Train"),
    "nav_bestiary": ("◉", "nature", "nav", "Bestiaire"),
    "nav_shop": ("◆", "gold", "nav", "Boutique"),
    "nav_quests": ("★", "purple", "nav", "Quêtes"),
    "nav_settings": ("⚙", "muted", "nav", "Paramètres"),
    "rarity_common": ("●", "muted", "rarity", "Commune"),
    "rarity_rare": ("◆", "ice", "rarity", "Rare"),
    "rarity_epic": ("✦", "purple", "rarity", "Épique"),
    "rarity_legendary": ("★", "gold", "rarity", "Légendaire"),
    "rarity_chroma": ("✧", "crystal", "rarity", "Chroma"),
    "act_emote": ("☺", "teal", "action", "Émote"),
    "act_invite": ("✉", "sky", "action", "Inviter"),
    "act_heart": ("♥", "coralDeep", "action", "Cœur"),
    "act_loot": ("▣", "gold", "action", "Butin"),
    "item_hammer": ("⚒", "coralDeep", "item", "Marteau"),
    "item_bait": ("◎", "gain", "item", "Appât"),
    "item_scanner": ("⌖", "sky", "item", "Scanner"),
    "item_seed": ("✿", "nature", "item", "Graine"),
    "status_lock": ("⚿", "muted", "status", "Verrouillé"),
    "status_check": ("✓", "gain", "status", "Validé"),
    "status_warn": ("!", "warn", "status", "Alerte"),
    "status_close": ("×", "warn", "status", "Fermer"),
}


def icon_svg(icon_id, glyph, tone):
    bg = PALETTE.get(tone, PALETTE["gold"])
    dark = PALETTE["ink"]
    fg = PALETTE["ink"] if tone in ("gold", "ice", "white", "off", "cream") else PALETTE["white"]
    size = 64
    safe_glyph = {"&": "&amp;", "<": "&lt;", ">": "&gt;"}.get(glyph, glyph)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 64 64" role="img" aria-label="{icon_id}">\n'
        f'  <rect x="2" y="2" width="60" height="60" rx="12" fill="{bg}" stroke="{dark}" stroke-width="3"/>\n'
        f'  <text x="32" y="43" text-anchor="middle" font-family="Georgia, serif" font-size="34" font-weight="700" fill="{fg}">{safe_glyph}</text>\n'
        f"</svg>\n"
    )


def logo_svg():
    ink = PALETTE["ink"]
    cream = PALETTE["cream"]
    coral = PALETTE["coralDeep"]
    gold = PALETTE["gold"]
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="192" viewBox="0 0 512 192" role="img" aria-label="BLOCK EXPRESS">
  <rect x="4" y="4" width="504" height="184" rx="24" fill="{ink}" stroke="{gold}" stroke-width="4"/>
  <g transform="translate(28 44)">
    <rect x="0" y="26" width="78" height="44" rx="10" fill="{coral}" stroke="{cream}" stroke-width="3"/>
    <rect x="12" y="38" width="20" height="18" rx="4" fill="{cream}"/>
    <rect x="44" y="44" width="24" height="12" rx="6" fill="{gold}"/>
    <circle cx="20" cy="78" r="10" fill="{ink}" stroke="{cream}" stroke-width="3"/>
    <circle cx="58" cy="78" r="10" fill="{ink}" stroke="{cream}" stroke-width="3"/>
    <rect x="90" y="42" width="36" height="28" rx="7" fill="{gold}" stroke="{cream}" stroke-width="3"/>
    <circle cx="108" cy="76" r="8" fill="{ink}" stroke="{cream}" stroke-width="3"/>
  </g>
  <text x="180" y="88" font-family="Georgia, serif" font-size="38" font-weight="700" fill="{cream}">BLOCK</text>
  <text x="180" y="132" font-family="Georgia, serif" font-size="38" font-weight="700" fill="{gold}">EXPRESS</text>
  <line x1="180" y1="100" x2="480" y2="100" stroke="{coral}" stroke-width="4" stroke-dasharray="14 8"/>
</svg>
'''


def map_svg():
    ink = PALETTE["ink"]
    cream = PALETTE["cream"]
    surface = PALETTE["surface"]
    nodes = [
        ("Foret", "Forêt de Sylve", 96, 330, PALETTE["nature"]),
        ("Givre", "Givre d'Argent", 214, 210, PALETTE["ice"]),
        ("Nuages", "Îles des Nuages", 330, 320, PALETTE["sky"]),
        ("Fournaise", "Fournaise d'Aurore", 420, 170, PALETTE["fire"]),
        ("Sylve", "Cœur de la Sylve", 470, 345, PALETTE["purple"]),
    ]
    path = "M 96 330 L 214 210 L 330 320 L 420 170 L 470 345"
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="640" height="440" viewBox="0 0 640 440" role="img" aria-label="Carte des biomes">',
             f'  <rect x="4" y="4" width="632" height="432" rx="18" fill="{surface}" stroke="{ink}" stroke-width="4"/>',
             f'  <text x="24" y="38" font-family="Georgia, serif" font-size="22" font-weight="700" fill="{ink}">Carte des 5 biomes</text>',
             f'  <path d="M 24 410 C 170 372 260 430 386 398 C 490 372 548 412 616 386" fill="none" stroke="{PALETTE["ice"]}" stroke-width="10" opacity="0.55"/>',
             f'  <path d="{path}" fill="none" stroke="{ink}" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>',
             f'  <path d="{path}" fill="none" stroke="{cream}" stroke-width="3" stroke-dasharray="10 10"/>']
    for node_id, name, x, y, color in nodes:
        parts.append(f'  <circle cx="{x}" cy="{y}" r="34" fill="{color}" stroke="{ink}" stroke-width="4"/>')
        parts.append(f'  <text x="{x}" y="{y + 6}" text-anchor="middle" font-family="Georgia, serif" font-size="15" font-weight="700" fill="{cream}">{node_id[:3].upper()}</text>')
        parts.append(f'  <text x="{x}" y="{y + 58}" text-anchor="middle" font-family="sans-serif" font-size="14" fill="{ink}">{name}</text>')
    parts.append("</svg>")
    return "\n".join(parts) + "\n"


def main():
    os.makedirs(ICONS_DIR, exist_ok=True)
    manifest = {
        "version": 1,
        "phase": 8,
        "generatedBy": "scripts/generate-ui-assets.py",
        "palette": PALETTE,
        "counts": {"icons": len(ICONS), "logo": 1, "map": 1},
        "icons": [],
        "illustrations": [
            {"id": "logo", "file": "logo.svg", "width": 512, "height": 192, "description": "Logo BLOCK EXPRESS"},
            {"id": "map", "file": "map.svg", "width": 640, "height": 440, "description": "Carte illustrée des 5 biomes"},
        ],
    }
    for icon_id, (glyph, tone, category, label) in ICONS.items():
        path = os.path.join(ICONS_DIR, icon_id + ".svg")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(icon_svg(icon_id, glyph, tone))
        manifest["icons"].append({
            "id": icon_id,
            "category": category,
            "tone": tone,
            "glyph": glyph,
            "label": label,
            "file": "icons/" + icon_id + ".svg",
        })
    with open(os.path.join(OUT_DIR, "logo.svg"), "w", encoding="utf-8") as handle:
        handle.write(logo_svg())
    with open(os.path.join(OUT_DIR, "map.svg"), "w", encoding="utf-8") as handle:
        handle.write(map_svg())
    with open(os.path.join(OUT_DIR, "ui-manifest.json"), "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    print(f"UI assets: {len(ICONS)} icons + logo + map -> {OUT_DIR}")


if __name__ == "__main__":
    main()
