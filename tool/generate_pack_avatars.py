"""Draws the paid avatar packs (a25..a48) as SVG and renders them with a
headless Chromium browser.

    python tool/generate_pack_avatars.py <browser.exe> <out_dir>

Original artwork made for Guess Party. Needs Pillow for cropping.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

INK = "#0b1622"
W = "#ffffff"
SIZE = 384
S = f'stroke="{INK}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"'
T = f'stroke="{INK}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" fill="none"'


def eye(x, y, r=13, dx=3, dy=1, pupil=6):
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="{W}" {S}/>'
            f'<circle cx="{x+dx}" cy="{y+dy}" r="{pupil}" fill="{INK}"/>'
            f'<circle cx="{x+dx+2}" cy="{y+dy-2.5}" r="2" fill="{W}"/>')


def eyes(y=92, gap=19, **k):
    return eye(100 - gap, y, **k) + eye(100 + gap, y, **k)


def smile(y=118, w=12, d=9):
    return f'<path d="M{100-w} {y}Q100 {y+d} {100+w} {y}" {T}/>'


def bean(color, top=44, shade="rgba(0,0,0,.13)"):
    d = f'M52 210V{top+46}C52 {top+14} 74 {top} 100 {top}S148 {top+14} 148 {top+46}V210Z'
    return (f'<path d="{d}" fill="{color}"/>'
            f'<path d="M134 {top+22}C144 {top+32} 148 {top+40} 148 {top+50}V210H128C138 170 140 100 134 {top+22}Z" fill="{shade}"/>'
            f'<path d="{d}" fill="none" {S}/>')


def ears(kind, fill, inner):
    if kind == "point":
        one = (f'<path d="M50 88L46 34Q48 28 55 32L92 58Z" fill="{fill}" {S}/>'
               f'<path d="M58 70L56 46L76 60Z" fill="{inner}"/>')
    elif kind == "round":
        one = (f'<circle cx="55" cy="58" r="20" fill="{fill}" {S}/>'
               f'<circle cx="56" cy="59" r="10" fill="{inner}"/>')
    elif kind == "big":
        one = (f'<circle cx="42" cy="84" r="26" fill="{fill}" {S}/>'
               f'<circle cx="44" cy="86" r="14" fill="{inner}"/>')
    else:  # long
        one = (f'<path d="M78 74C54 60 52 12 68 12S92 48 90 70Z" fill="{fill}" {S}/>'
               f'<path d="M77 62C66 50 64 24 69 24S81 46 82 62Z" fill="{inner}"/>')
    return one + f'<g transform="translate(200 0) scale(-1 1)">{one}</g>'


def head(fill, cy=108, rx=58, ry=52):
    return f'<ellipse cx="100" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" {S}/>'


def body(fill):
    return f'<path d="M58 215C58 160 74 148 100 148S142 160 142 215Z" fill="{fill}" {S}/>'


def nose(y=112, w=8, c=INK):
    return f'<path d="M{100-w} {y}H{100+w}Q{100+w} {y+9} 100 {y+10}Q{100-w} {y+9} {100-w} {y}Z" fill="{c}"/>'


def mouth(y=122):
    return f'<path d="M100 {y}V{y+5}M86 {y+4}Q93 {y+13} 100 {y+5}Q107 {y+13} 114 {y+4}" {T}/>'


def whiskers(y=116):
    return (f'<path d="M58 {y}L36 {y-5}M58 {y+8}L37 {y+11}'
            f'M142 {y}L164 {y-5}M142 {y+8}L163 {y+11}" {T}/>')


RED, BLUE = "#ef4444", "#4a88c7"

DISGUISES = [
    # detective
    ("#1d556d", bean(BLUE) + eyes(96) + smile(124) +
     f'<path d="M40 74Q100 92 160 74Q150 62 138 62L132 36Q100 20 68 36L62 62Q50 62 40 74Z" fill="#b98a55" {S}/>'
     f'<path d="M63 60Q100 72 137 60" stroke="{INK}" stroke-width="9" fill="none"/>'
     f'<circle cx="119" cy="96" r="21" fill="rgba(255,255,255,.35)" {S}/>'
     f'<path d="M133 112L152 134" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>'),
    # ninja
    ("#f59e0b", bean("#26313f") +
     f'<rect x="56" y="78" width="88" height="30" rx="15" fill="#ffd9b0" {S}/>' + eyes(93, r=10, pupil=5) +
     f'<path d="M53 72Q100 58 147 72V60Q100 44 53 60Z" fill="{RED}" {S}/>'
     f'<path d="M146 62L176 46L170 62L180 74L147 70Z" fill="{RED}" {S}/>'
     f'<path d="M66 82L90 88M134 82L110 88" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'),
    # pirate
    ("#14b8a6", bean(RED) + eye(119, 98) +
     f'<path d="M52 82L148 92" stroke="{INK}" stroke-width="5"/><ellipse cx="80" cy="98" rx="16" ry="15" fill="{INK}"/>'
     f'<path d="M86 128Q104 138 120 124" {T}/>'
     f'<path d="M34 76Q100 96 166 76Q158 34 128 44Q100 14 72 44Q42 34 34 76Z" fill="#26313f" {S}/>'
     f'<circle cx="100" cy="56" r="11" fill="{W}"/><path d="M95 64H105V71H95Z" fill="{W}"/>'
     f'<circle cx="96" cy="56" r="2.6" fill="{INK}"/><circle cx="104" cy="56" r="2.6" fill="{INK}"/>'),
    # robot
    ("#8b5cf6", f'<path d="M100 44V24" {S}/><circle cx="100" cy="22" r="8" fill="{RED}" {S}/>'
     f'<path d="M62 210V152H138V210Z" fill="#94a3b8" {S}/>'
     f'<rect x="34" y="84" width="14" height="32" rx="5" fill="#94a3b8" {S}/><rect x="152" y="84" width="14" height="32" rx="5" fill="#94a3b8" {S}/>'
     f'<rect x="46" y="44" width="108" height="104" rx="22" fill="#cbd5e1" {S}/>'
     f'<rect x="58" y="66" width="84" height="40" rx="14" fill="{INK}"/>'
     f'<circle cx="82" cy="86" r="9" fill="#5eead4"/><circle cx="118" cy="86" r="9" fill="#5eead4"/>'
     f'<path d="M74 118H126V134H74ZM87 118V134M100 118V134M113 118V134" fill="{W}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
     f'<circle cx="100" cy="174" r="9" fill="#fbbf24" {S}/>'),
    # ghost
    ("#334e8a", f'<path d="M48 178V96C48 58 70 34 100 34S152 58 152 96V178Q143 190 134 178T117 178T100 178T83 178T66 178T48 178Z" fill="{W}" {S}/>'
     f'<ellipse cx="82" cy="90" rx="9" ry="13" fill="{INK}"/><ellipse cx="118" cy="90" rx="9" ry="13" fill="{INK}"/>'
     f'<circle cx="85" cy="85" r="3" fill="{W}"/><circle cx="121" cy="85" r="3" fill="{W}"/>'
     f'<ellipse cx="100" cy="120" rx="9" ry="12" fill="{INK}"/><path d="M93 125Q100 117 107 125Q104 132 100 132Q96 132 93 125Z" fill="#fb7185"/>'
     f'<ellipse cx="64" cy="108" rx="8" ry="5" fill="#fda4af"/><ellipse cx="136" cy="108" rx="8" ry="5" fill="#fda4af"/>'),
    # astronaut
    ("#1e293b", f'<circle cx="34" cy="62" r="3" fill="{W}"/><circle cx="168" cy="54" r="4" fill="{W}"/><circle cx="160" cy="138" r="3" fill="{W}"/><circle cx="30" cy="130" r="2.5" fill="{W}"/>'
     f'<path d="M50 215C50 168 70 150 100 150S150 168 150 215Z" fill="#e2e8f0" {S}/>'
     f'<circle cx="100" cy="92" r="64" fill="#f1f5f9" {S}/><rect x="52" y="56" width="96" height="74" rx="36" fill="#1d4e89" {S}/>'
     f'<path d="M66 122V98C66 80 80 70 100 70S134 80 134 98V122Q118 130 100 130T66 122Z" fill="{RED}"/>' + eyes(96, 15, r=11, pupil=5) +
     f'<path d="M64 80Q70 66 84 62" stroke="{W}" stroke-width="6" stroke-linecap="round" fill="none"/>'
     f'<rect x="82" y="166" width="36" height="18" rx="5" fill="#fbbf24" {S}/>'),
    # wizard
    ("#f472b6", bean(BLUE) + eyes(98) +
     f'<path d="M66 118C62 150 82 184 100 190C118 184 138 150 134 118Q118 128 108 116Q100 124 92 116Q82 128 66 118Z" fill="{W}" {S}/>'
     f'<path d="M36 82Q100 98 164 82Q154 70 140 70L116 14Q88 28 60 70Q46 70 36 82Z" fill="#6d28d9" {S}/>'
     f'<path d="M104 40l3.5 7 8 1-6 5.500 1.500 8-7-4-7 4 1.500-8-6-5.500 8-1Z" fill="#fbbf24"/><circle cx="80" cy="66" r="4" fill="#fbbf24"/><circle cx="124" cy="68" r="3.500" fill="#fbbf24"/>'),
    # chef
    ("#22c55e", bean("#f59e0b") + eyes(98) +
     f'<path d="M100 118Q84 106 70 120Q84 134 100 122Q116 134 130 120Q116 106 100 118Z" fill="{INK}"/>' + smile(134, 8, 6) +
     f'<path d="M60 78V56C36 52 42 18 68 26C78 6 122 6 132 26C158 18 164 52 140 56V78Q100 88 60 78Z" fill="{W}" {S}/>'
     f'<path d="M82 78V58M118 78V58" {T}/>'
     f'<path d="M72 164L100 176L128 164V188L100 176L72 188Z" fill="{RED}" {S}/>'),
    # king
    ("#7c3aed", bean(RED) + eyes(98) + smile(124, 14, 11) +
     f'<path d="M54 76L48 30L76 52L100 20L124 52L152 30L146 76Q100 90 54 76Z" fill="#fbbf24" {S}/>'
     f'<circle cx="100" cy="64" r="7" fill="#38bdf8" {S}/><circle cx="72" cy="64" r="4" fill="{RED}"/><circle cx="128" cy="64" r="4" fill="{RED}"/>'
     f'<circle cx="48" cy="29" r="6" fill="#fde68a" {S}/><circle cx="100" cy="19" r="6" fill="#fde68a" {S}/><circle cx="152" cy="29" r="6" fill="#fde68a" {S}/>'
     f'<path d="M50 162Q100 184 150 162V210H50Z" fill="{W}" {S}/><path d="M70 182v8M100 188v8M130 182v8" {T}/>'),
    # vampire
    ("#b91c1c", f'<path d="M26 215C24 160 34 128 40 114L74 140H126L160 114C166 128 176 160 174 215Z" fill="#1f1633" {S}/>'
     + bean("#d6c8f5") + eyes(94) +
     f'<path d="M80 118Q100 134 120 118Z" fill="{INK}"/><path d="M87 121L91 131L95 122ZM105 122L109 131L113 121Z" fill="{W}"/>'
     f'<path d="M52 88C48 54 72 40 100 40S152 54 148 88Q136 68 116 68L100 84L84 68Q64 68 52 88Z" fill="{INK}"/>'
     f'<path d="M40 114Q42 150 78 178L100 162L122 178Q158 150 160 114L140 150H60Z" fill="{RED}" {S}/>'),
    # cowboy
    ("#38bdf8", bean("#f59e0b") + eyes(98) +
     f'<path d="M24 66Q34 88 100 88T176 66Q160 76 142 68L134 32Q118 24 100 36Q82 24 66 32L58 68Q40 76 24 66Z" fill="#92572b" {S}/>'
     f'<path d="M59 66Q100 80 141 66" stroke="{INK}" stroke-width="8" fill="none"/>'
     f'<path d="M56 124Q100 142 144 124L124 158L100 178L76 158Z" fill="{RED}" {S}/>'
     f'<circle cx="84" cy="142" r="3" fill="{W}"/><circle cx="100" cy="150" r="3" fill="{W}"/><circle cx="116" cy="142" r="3" fill="{W}"/>'),
    # diver
    ("#0e7490", bean("#34d399") +
     f'<rect x="50" y="70" width="100" height="52" rx="24" fill="#fbbf24" {S}/><rect x="60" y="79" width="80" height="34" rx="16" fill="#bae6fd" {S}/>' + eyes(96, 17, r=10, pupil=5) +
     f'<path d="M148 136H164V34" stroke="{INK}" stroke-width="15" fill="none" stroke-linejoin="round"/><path d="M148 136H164V34" stroke="{RED}" stroke-width="7" fill="none" stroke-linejoin="round"/>'
     f'<path d="M84 132Q100 126 116 132Q150 128 150 136Q130 148 100 144Q84 144 84 132Z" fill="{INK}"/>'
     f'<circle cx="34" cy="66" r="7" fill="none" stroke="{W}" stroke-width="3"/><circle cx="46" cy="44" r="4" fill="none" stroke="{W}" stroke-width="3"/>'),
]

ORANGE = "#fb923c"
ANIMALS = [
    # cat
    ("#8b5cf6", body("#64748b") + ears("point", "#64748b", "#fda4af") + head("#64748b") +
     f'<path d="M100 58V76M86 61L88 75M114 61L112 75" {T}/>' + eyes(100, 23, r=14) +
     f'<ellipse cx="100" cy="128" rx="24" ry="17" fill="{W}"/>' + nose(116, 7, "#fb7185") + mouth(126) + whiskers(122)),
    # fox
    ("#14b8a6", body(ORANGE) + ears("point", ORANGE, INK) + head(ORANGE) +
     f'<path d="M43 112Q74 100 100 122Q126 100 157 112Q148 160 100 160T43 112Z" fill="{W}"/><ellipse cx="100" cy="108" rx="58" ry="52" fill="none" {S}/>'
     + eyes(98, 24, r=11) + nose(120, 9) + smile(140, 10, 7)),
    # panda
    ("#22c55e", body(INK) + ears("round", INK, INK) + head(W) +
     f'<ellipse cx="74" cy="102" rx="19" ry="22" transform="rotate(25 74 102)" fill="{INK}"/><ellipse cx="126" cy="102" rx="19" ry="22" transform="rotate(-25 126 102)" fill="{INK}"/>'
     + eyes(100, 23, r=9, pupil=5) + nose(118, 8) + mouth(127)),
    # owl
    ("#f59e0b", body("#8b5e3c") + f'<path d="M42 40Q60 58 74 58H126Q140 58 158 40Q168 90 158 116Q150 160 100 160T42 116Q32 90 42 40Z" fill="#8b5e3c" {S}/>'
     f'<circle cx="76" cy="98" r="29" fill="#fde68a" {S}/><circle cx="124" cy="98" r="29" fill="#fde68a" {S}/>'
     + eyes(98, 23, r=15, pupil=8) + f'<path d="M89 116H111L100 136Z" fill="{ORANGE}" {S}/><path d="M82 146l6 6 6-6M106 146l6 6 6-6" {T}/>'),
    # bear
    ("#f472b6", body("#92572b") + ears("round", "#92572b", "#e0b07f") + head("#92572b") +
     f'<ellipse cx="100" cy="128" rx="28" ry="21" fill="#e7bd8c" {S}/>' + eyes(96, 23, r=11) + nose(115, 9) + mouth(125)),
    # rabbit
    ("#4a88c7", body(W) + ears("long", W, "#fda4af") + head(W, 114, 52, 46) + eyes(106, 21, r=12) +
     f'<ellipse cx="66" cy="126" rx="8" ry="5" fill="#fda4af"/><ellipse cx="134" cy="126" rx="8" ry="5" fill="#fda4af"/>'
     f'<path d="M92 136H108V148Q100 152 92 148ZM100 136V149" fill="{W}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>' + nose(119, 6, "#fb7185") + mouth(127)),
    # lion
    ("#1d556d", body("#fbbf24") + "".join(
        f'<circle cx="100" cy="40" r="19" fill="#b45309" {S} transform="rotate({a} 100 106)"/>' for a in range(0, 360, 30)) +
     '<circle cx="100" cy="106" r="58" fill="#b45309"/>' + head("#fbbf24", 108, 48, 45) + eyes(98, 20, r=11) +
     f'<ellipse cx="100" cy="126" rx="21" ry="15" fill="#fef3c7"/>' + nose(114, 8) + mouth(124)),
    # frog
    ("#fb7185", body("#4ade80") + head("#4ade80", 114, 62, 44) +
     f'<circle cx="68" cy="68" r="24" fill="#4ade80" {S}/><circle cx="132" cy="68" r="24" fill="#4ade80" {S}/>'
     '<ellipse cx="100" cy="82" rx="42" ry="12" fill="#4ade80"/>' + eyes(68, 32, r=14, pupil=7) +
     f'<path d="M58 116Q100 152 142 116" {T}/><circle cx="92" cy="104" r="2.500" fill="{INK}"/><circle cx="108" cy="104" r="2.500" fill="{INK}"/>'
     f'<path d="M104 134Q112 156 122 146Q126 138 119 129Z" fill="{RED}" {S}/>'),
    # penguin
    ("#38bdf8", f'<path d="M46 215V104C46 62 68 38 100 38S154 62 154 104V215Z" fill="#26313f" {S}/>'
     f'<path d="M100 76C88 58 60 66 60 96C60 118 70 124 70 150V215H130V150C130 124 140 118 140 96C140 66 112 58 100 76Z" fill="{W}"/>' + eyes(98, 20, r=11) +
     f'<path d="M84 114Q100 104 116 114Q108 130 100 130T84 114Z" fill="{ORANGE}" {S}/>'
     f'<path d="M50 150Q100 172 150 150V168Q100 190 50 168Z" fill="{RED}" {S}/><path d="M118 170L134 166V206H118Z" fill="{RED}" {S}/>'),
    # koala
    ("#34d399", body("#94a3b8") + ears("big", "#94a3b8", "#fbcfe8") + head("#94a3b8") + eyes(100, 26, r=11) +
     f'<ellipse cx="100" cy="112" rx="13" ry="20" fill="{INK}"/><ellipse cx="96" cy="103" rx="3.500" ry="6" fill="#64748b"/>' + smile(140, 11, 8)),
    # tiger
    ("#3b5bdb", body(ORANGE) + ears("round", ORANGE, W) + head(ORANGE) +
     f'<path d="M100 57V80M86 59L90 76M114 59L110 76M44 100L62 106M45 118L62 119M156 100L138 106M155 118L138 119" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
     f'<ellipse cx="100" cy="130" rx="27" ry="19" fill="{W}"/>' + eyes(100, 22, r=12) + nose(117, 8, "#fb7185") + mouth(127)),
    # monkey
    ("#fbbf24", body("#7c4a2d") + ears("big", "#7c4a2d", "#f2c9a0") + head("#7c4a2d", 104, 54, 54) +
     f'<path d="M100 84C88 64 56 72 58 100C59 112 66 114 64 126C62 150 84 156 100 156S138 150 136 126C134 114 141 112 142 100C144 72 112 64 100 84Z" fill="#f2c9a0" {S}/>'
     + eyes(100, 19, r=11) + f'<circle cx="95" cy="118" r="2.500" fill="{INK}"/><circle cx="105" cy="118" r="2.500" fill="{INK}"/>'
     f'<path d="M80 130Q100 136 120 130Q116 148 100 148T80 130Z" fill="{W}" {S}/>'),
]


def main(browser, out):
    items = DISGUISES + ANIMALS
    assert len(items) == 24
    cells = "".join(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="{SIZE}" height="{SIZE}">'
        f'<rect width="200" height="200" fill="{bg}"/>{art}</svg>' for bg, art in items)
    html = (f'<style>*{{margin:0;padding:0}}body{{width:{SIZE*6}px;font-size:0;line-height:0}}'
            f'svg{{display:inline-block;vertical-align:top}}</style>{cells}')
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page, shot = Path(tmp) / "sheet.html", Path(tmp) / "sheet.png"
        page.write_text(html, encoding="utf-8")
        subprocess.run([browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                        f"--user-data-dir={tmp}/profile", f"--window-size={SIZE*6},{SIZE*4}",
                        f"--screenshot={shot}", page.as_uri()], check=True, timeout=50,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with Image.open(shot) as sheet:
            sheet = sheet.convert("RGB")
            for i in range(24):
                x, y = (i % 6) * SIZE, (i // 6) * SIZE
                sheet.crop((x, y, x + SIZE, y + SIZE)).quantize(128).save(
                    out / f"a{25 + i:02d}.png", optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
