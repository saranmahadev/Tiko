"""Writes the Android icon layers for Tiko's logo.

The recipe of the Moment logo in Tiko's greys: a soft ground with three
orbs, a pane of glass, five dots and a tick that takes the sixth one's place.
The same numbers are in lib/design/logo.dart.

Run from the repository root: python3 tool/make_logo.py
"""

import math
from pathlib import Path

RES = Path("android/app/src/main/res/drawable")
ORBS = [  # centre x, centre y, radius, inner, outer
    (118, 124, 215, "8E8E8E", "A3A3A3"),
    (436, 300, 205, "C9C9C9", "BDBDBD"),
    (150, 468, 190, "6E6E6E", "8A8A8A"),
]
DOTS = [(0, "111111"), (2, "444444"), (3, "666666"), (4, "888888"), (5, "A3A3A3")]
TICK = "M208,262L244,298L328,196"
# A launcher shows the middle two thirds of each adaptive layer.
SHRINK = 'android:scaleX="0.6667" android:scaleY="0.6667" android:pivotX="256" android:pivotY="256"'


def circle(x, y, r):
    return f"M{x - r:.1f},{y:.1f}a{r},{r} 0,1 0,{2 * r},0a{r},{r} 0,1 0,{-2 * r},0"


def radial(x, y, r, stops):
    items = "".join(
        f'                <item android:offset="{at}" android:color="#{color}" />\n'
        for at, color in stops
    )
    return (
        f'        <path android:pathData="{circle(x, y, r)}">\n'
        '            <aapt:attr name="android:fillColor">\n'
        f'                <gradient android:type="radial" android:centerX="{x}" '
        f'android:centerY="{y}" android:gradientRadius="{r}">\n'
        f"{items}"
        "                </gradient>\n"
        "            </aapt:attr>\n"
        "        </path>\n"
    )


def vector(body, size=108, view=512, group=SHRINK):
    return (
        "<!-- Written by tool/make_logo.py. -->\n"
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    xmlns:aapt="http://schemas.android.com/aapt"\n'
        f'    android:width="{size}dp"\n'
        f'    android:height="{size}dp"\n'
        f'    android:viewportWidth="{view}"\n'
        f'    android:viewportHeight="{view}">\n'
        f"    <group {group}>\n{body}    </group>\n"
        "</vector>\n"
    )


def marks(mono=False):
    out = ""
    for i, color in DOTS:
        angle = math.radians(-90 + i * 60)
        x, y = 256 + 108 * math.cos(angle), 256 + 108 * math.sin(angle)
        fill = "111111" if mono else color
        out += f'        <path android:pathData="{circle(x, y, 15)}" android:fillColor="#{fill}" />\n'
    return out + (
        f'        <path android:pathData="{TICK}" android:strokeColor="#111111"\n'
        '            android:strokeWidth="34" android:strokeLineCap="round"\n'
        '            android:strokeLineJoin="round" />\n'
    )


ground = '        <path android:pathData="M-128,-128h768v768h-768z" android:fillColor="#F2F2F2" />\n'
for x, y, r, inner, outer in ORBS:
    ground += radial(x, y, r, [("0", "E6" + inner), ("0.6", "BF" + outer), ("1", "00" + outer)])

glass = radial(256, 270, 186, [("0", "38000000"), ("0.78", "33000000"), ("1", "00000000")])
glass += (
    f'        <path android:pathData="{circle(256, 256, 156)}" android:fillColor="#B8FFFFFF"\n'
    '            android:strokeColor="#F2FFFFFF" android:strokeWidth="3" />\n'
)

(RES / "ic_launcher_background.xml").write_text(vector(ground))
(RES / "ic_launcher_foreground.xml").write_text(vector(glass + marks()))
(RES / "ic_launcher_monochrome.xml").write_text(vector(marks(mono=True)))
