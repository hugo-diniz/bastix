#!/usr/bin/env python3
"""Génère le fond d'écran Bastix (SVG) : bastions concentriques sur ardoise.

Usage : gen-wallpaper.py LARGEUR HAUTEUR > wallpaper.svg
"""
import sys


def bastion(cx, cy, s):
    pts = [(cx - 0.7 * s, cy - 0.76 * s), (cx + 0.7 * s, cy - 0.76 * s),
           (cx + 0.7 * s, cy + 0.12 * s), (cx, cy + 0.84 * s),
           (cx - 0.7 * s, cy + 0.12 * s)]
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


def wallpaper(w, h):
    cx, cy = w * 0.68, h * 0.48
    base, step, rings = h * 0.17, h * 0.065, 12
    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">',
        '<defs>',
        '<linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
        '<stop offset="0" stop-color="#232733"/><stop offset="1" stop-color="#14171D"/></linearGradient>',
        f'<radialGradient id="r" cx="{cx / w:.3f}" cy="{cy / h:.3f}" r="0.5">'
        '<stop offset="0" stop-color="#0088CC" stop-opacity="0.22"/>'
        '<stop offset="1" stop-color="#0088CC" stop-opacity="0"/></radialGradient>',
        '</defs>',
        f'<rect width="{w}" height="{h}" fill="url(#g)"/>',
        f'<rect width="{w}" height="{h}" fill="url(#r)"/>',
    ]
    for i in range(rings):
        s = base + i * step
        op = max(0.04, 0.45 - i * 0.035)
        out.append(f'<path d="{bastion(cx, cy, s)}" fill="none" stroke="#60AAFF" '
                   f'stroke-opacity="{op:.2f}" stroke-width="{h / 540:.1f}"/>')
    s = base * 0.55
    out.append(f'<path d="{bastion(cx, cy, s)}" fill="#0088CC"/>')

    def p(a, b):
        return f"{cx + a * s:.1f} {cy + b * s:.1f}"
    out.append(f'<path d="M{p(-0.38, -0.30)} L{p(-0.08, -0.02)} L{p(-0.38, 0.26)} '
               f'M{p(0.04, 0.26)} L{p(0.40, 0.26)}" fill="none" stroke="#F3F5F8" '
               f'stroke-width="{0.16 * s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>')
    out.append('</svg>')
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    width, height = (int(a) for a in sys.argv[1:3])
    sys.stdout.write(wallpaper(width, height))
