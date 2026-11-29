"""Bill Samjho brand assets: SVG sources -> PNGs (rsvg-convert).

Mark: a volt-yellow paper bill with a torn (zig-zag) bottom edge, an ink
lightning bolt in the middle and two short "text lines" at the top, slightly
tilted, on the app's ink-blue.
"""
import subprocess
from pathlib import Path

INK = "#102A43"
VOLT = "#F7C948"
PAPER = "#EEF2F6"

OUT = Path("/home/claude/brand/out")
OUT.mkdir(parents=True, exist_ok=True)

# Glyph local box: 520 x 660
GW, GH = 520, 660


def receipt_path() -> str:
    r = 56
    teeth = 6
    tooth_h = 34
    bottom = GH - tooth_h
    seg = GW / teeth
    d = [f"M0,{r}", f"Q0,0 {r},0", f"L{GW - r},0", f"Q{GW},0 {GW},{r}",
         f"L{GW},{bottom}"]
    x = GW
    for _ in range(teeth):
        d.append(f"L{x - seg / 2:.1f},{GH}")
        x -= seg
        d.append(f"L{x:.1f},{bottom}")
    d.append("Z")
    return " ".join(d)


BOLT = "306,214 148,432 248,432 212,604 374,350 280,350"


def glyph(scale: float, cx: float, cy: float, tilt: float = -7,
          bill=VOLT, ink=INK) -> str:
    """Glyph centred on (cx, cy)."""
    return f"""
  <g transform="translate({cx},{cy}) rotate({tilt}) scale({scale})
                translate({-GW / 2},{-GH / 2})">
    <path d="{receipt_path()}" fill="{bill}" stroke="{bill}"
          stroke-width="10" stroke-linejoin="round"/>
    <rect x="78" y="78" width="236" height="36" rx="18" fill="{ink}"/>
    <rect x="78" y="134" width="132" height="36" rx="18" fill="{ink}"/>
    <polygon points="{BOLT}" fill="{ink}" stroke="{ink}" stroke-width="22"
             stroke-linejoin="round"/>
  </g>"""


def svg(w: int, h: int, body: str, bg: str | None = None, radius: int = 0) -> str:
    bg_el = (f'<rect width="{w}" height="{h}" rx="{radius}" fill="{bg}"/>'
             if bg else "")
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" '
            f'height="{h}" viewBox="0 0 {w} {h}">{bg_el}{body}</svg>')


def render(name: str, content: str) -> Path:
    src = OUT / f"{name}.svg"
    png = OUT / f"{name}.png"
    src.write_text(content)
    subprocess.run(["rsvg-convert", str(src), "-o", str(png)], check=True)
    return png


# 1) App icon (iOS / legacy Android / web): full-bleed ink square.
render("app_icon", svg(1024, 1024, glyph(0.92, 512, 520), bg=INK))

# 2) Android adaptive foreground: transparent, glyph inside the 66% safe zone.
render("app_icon_foreground", svg(1024, 1024, glyph(0.62, 512, 516)))

# 3) Splash (Android < 12, web, iOS): transparent, shown on ink background.
render("splash_logo", svg(768, 768, glyph(0.95, 384, 388)))

# 4) Splash Android 12+: 1152 canvas, glyph inside the 768px visible circle.
render("splash_android12", svg(1152, 1152, glyph(0.78, 576, 580)))

# 5) Wordmark logos for README / slides.
TILE = 420


def wordmark(text_color: str, bg: str | None) -> str:
    tile = (f'<rect x="40" y="30" width="{TILE}" height="{TILE}" rx="104" '
            f'fill="{INK}"/>' + glyph(0.45, 40 + TILE / 2, 30 + TILE / 2 + 4))
    text = (f'<text x="{40 + TILE + 64}" y="{30 + TILE / 2 + 70}" '
            f'font-family="Bricolage Grotesque" font-weight="800" '
            f'font-size="196" letter-spacing="-6" fill="{text_color}">'
            f'Bill Samjho</text>')
    return svg(1900, 480, tile + text, bg=bg)


render("logo_light", wordmark(INK, None))
render("logo_dark", wordmark("#FFFFFF", INK))

# 6) Preview sheet (for checking only).
preview = f"""
<svg xmlns="http://www.w3.org/2000/svg" width="1400" height="900">
  <rect width="1400" height="900" fill="{PAPER}"/>
  <image href="{OUT}/app_icon.png" x="40" y="40" width="300" height="300"/>
  <rect x="380" y="40" width="300" height="300" rx="150" fill="{INK}"/>
  <image href="{OUT}/app_icon_foreground.png" x="380" y="40" width="300" height="300"/>
  <rect x="720" y="40" width="300" height="300" rx="70" fill="{INK}"/>
  <image href="{OUT}/app_icon_foreground.png" x="720" y="40" width="300" height="300"/>
  <image href="{OUT}/app_icon.png" x="1060" y="40" width="96" height="96"/>
  <image href="{OUT}/app_icon.png" x="1180" y="40" width="48" height="48"/>
  <image href="{OUT}/app_icon.png" x="1250" y="40" width="32" height="32"/>
  <rect x="1060" y="160" width="300" height="180" fill="{INK}"/>
  <image href="{OUT}/splash_logo.png" x="1150" y="190" width="120" height="120"/>
  <image href="{OUT}/logo_light.png" x="40" y="390" width="950" height="240"/>
  <image href="{OUT}/logo_dark.png" x="40" y="640" width="950" height="240"/>
</svg>"""
render("preview_sheet", preview)
print("done:", sorted(p.name for p in OUT.glob("*.png")))
