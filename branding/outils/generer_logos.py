#!/usr/bin/env python3
"""Génère les logos EpitaCorp (SVG, texte converti en tracés).

Usage : python3 generer_logos.py <police Space Grotesk .ttf/.woff2> <dossier de sortie>
Dépendance : fontTools (pip install fonttools brotli)
"""
import sys
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

NUIT = "#060912"
CADRE = "#0E1530"
TRAIT = "#33407A"
BLANC = "#EEF1FA"
DEGRADE = ("#B4C6FF", "#8E98FF", "#7B62F0")
NOM = "EpitaCorp"


def texte_en_trace(police: TTFont, texte: str, taille: float, x0: float, y0: float, poids: int = 700):
    """Renvoie (path d, largeur) du texte, ligne de base en y0."""
    if "fvar" in police:
        from fontTools.varLib.instancer import instantiateVariableFont
        police = instantiateVariableFont(police, {"wght": poids}, inplace=False)
    gs = police.getGlyphSet()
    cmap = police.getBestCmap()
    echelle = taille / police["head"].unitsPerEm
    stylo = SVGPathPen(gs)
    x = 0.0
    for car in texte:
        nom = cmap[ord(car)]
        t = TransformPen(stylo, (echelle, 0, 0, -echelle, x0 + x * echelle, y0))
        gs[nom].draw(t)
        x += gs[nom].width - 18  # léger resserrement, comme le titrage du site
    return stylo.getCommands(), (x + 18) * echelle


def symbole(x: float, y: float, cote: float, fond: bool, uid: str) -> str:
    """Carré arrondi + orbite inclinée + satellite."""
    r = cote * 0.24
    c = cote / 2
    s = cote / 48  # le dessin est pensé sur une grille de 48
    defs = (
        f'<linearGradient id="g{uid}" x1="0" y1="0" x2="1" y2="1">'
        f'<stop offset="0" stop-color="{DEGRADE[0]}"/><stop offset=".55" stop-color="{DEGRADE[1]}"/>'
        f'<stop offset="1" stop-color="{DEGRADE[2]}"/></linearGradient>'
    )
    cadre = (
        f'<rect x="{x + .75*s}" y="{y + .75*s}" width="{cote - 1.5*s}" height="{cote - 1.5*s}" rx="{r}" '
        f'fill="{CADRE if fond else "none"}" stroke="{TRAIT if fond else f"url(#g{uid})"}" stroke-width="{1.5*s}"/>'
    )
    orbite = (
        f'<ellipse cx="{x + c}" cy="{y + c}" rx="{15*s}" ry="{7.5*s}" fill="none" stroke="url(#g{uid})" '
        f'stroke-width="{2.6*s}" transform="rotate(-28 {x + c} {y + c})"/>'
    )
    noyau = f'<circle cx="{x + c}" cy="{y + c}" r="{4.2*s}" fill="{BLANC if fond else DEGRADE[1]}"/>'
    satellite = f'<circle cx="{x + c + 11.2*s}" cy="{y + c - 8.9*s}" r="{2.6*s}" fill="{DEGRADE[0]}"/>'
    return defs, cadre + orbite + noyau + satellite


def svg(largeur, hauteur, defs, corps, titre="EpitaCorp"):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {largeur:.1f} {hauteur:.1f}" '
        f'width="{largeur:.0f}" height="{hauteur:.0f}" role="img" aria-label="{titre}">'
        f"<title>{titre}</title><defs>{defs}</defs>{corps}</svg>\n"
    )


def main():
    police = TTFont(sys.argv[1])
    sortie = Path(sys.argv[2])
    sortie.mkdir(parents=True, exist_ok=True)

    # Symbole seul (favicon, avatars)
    for nom, fond in (("epitacorp-symbole.svg", True), ("epitacorp-symbole-trait.svg", False)):
        d, corps = symbole(0, 0, 48, fond, "s")
        (sortie / nom).write_text(svg(48, 48, d, corps))

    # Logo horizontal : symbole + nom + point en dégradé
    for nom, couleur in (("epitacorp-logo.svg", BLANC), ("epitacorp-logo-encre.svg", NUIT)):
        d, corps = symbole(0, 0, 48, True, "h")
        trace, larg = texte_en_trace(police, NOM, 30, 62, 34.5)
        point_x = 62 + larg + 4
        corps += f'<path d="{trace}" fill="{couleur}"/>'
        corps += f'<circle cx="{point_x}" cy="31.6" r="3.2" fill="url(#gh)"/>'
        (sortie / nom).write_text(svg(point_x + 6, 48, d, corps))

    print("Logos écrits dans", sortie)


if __name__ == "__main__":
    main()
