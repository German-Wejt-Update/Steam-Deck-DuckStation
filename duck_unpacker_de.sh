#!/bin/bash
# =================================================================
# PROJECT: DuckStation Game Mover (v.2.0)
# Moves PS1 games (.cue / .bin / .iso) into the DuckStation games folder.
# Dolphin menu: "Move game" (remembered folder) / "Move game to..." (pick a new one).
#
# What it does (same as v1.3):
#   * .cue / .bin  -> copies the game's files into the games folder
#                     and fixes file-name case inside the .cue (Linux is case-sensitive)
#   * .iso         -> mounts the image (udisksctl) and copies its contents
#   * the games folder gets chmod 777 (as in v1.3)
# New in v2.0:
#   * only the tracks listed inside the .cue are copied
#     ("Crash Bandicoot" no longer takes "Crash Bandicoot 2" with it)
#   * a .bin click finds its own .cue
#   * all FILE lines of the .cue are checked, not only the first one
#   * new PS1-style interface: stages, progress bar, speed, time left
#
# Everything lives in $HOME. Uses only rsync, udisksctl, kdialog, coreutils.
# Nothing is installed into /usr, so SteamOS updates don't break it.
# =================================================================

export DISPLAY=:0
export XDG_RUNTIME_DIR=/run/user/$(id -u)
[[ $(locale charmap 2>/dev/null) == "UTF-8" ]] || export LC_ALL=C.UTF-8

VERSION="2.0"
REAL_SCRIPT_PATH=$(realpath "${BASH_SOURCE[0]}")
CONFIG_FILE="$HOME/.duckstation_mover_config.conf"
MENU_FILE="$HOME/.local/share/kio/servicemenus/duck_unpacker.desktop"

# >>> STRINGS
T_SUBMENU="DuckStation-Manager"
T_ACT_AUTO="Spiel verschieben"
T_ACT_ASK="Verschieben nach..."
T_ACTIVATED="DuckStation-Manager v.$VERSION aktiviert."
T_PICK_DIR="Ordner für DuckStation-Spiele auswählen"
T_NOT_FOUND="Datei nicht gefunden:"
T_BAD_FORMAT="Diese Datei sieht nicht nach einem PS1-Spiel aus (.cue / .bin / .iso):"
T_NO_TOOL="Programm nicht gefunden:"
T_NO_SPACE="Nicht genug freier Speicher im Spieleordner:"
T_STAGES=("" "Vorbereitung" "Dateien verschieben" ".cue prüfen" "Abschluss")
T_STAGE="SCHRITT"
T_TARGET="ZIEL:"
T_PATH="PFAD:"
T_FILES="DATEIEN:"
T_SPEED="Tempo"
T_DONE_OF="Fertig"
T_LEFT="Rest"
T_STAGE_T="Schritt"
T_FMT_CUE="Format: CUE/BIN, Tracks in der .cue:"
T_FMT_BIN="Format: BIN ohne .cue, verschiebe eine einzelne Datei"
T_FMT_ISO="Format: ISO, Abbild wird eingehängt"
T_CUE_FOR_BIN="Passende .cue für diese .bin gefunden:"
T_TRACKS_OK="Alle Tracks gefunden, Dateien anderer Spiele bleiben unberührt"
T_TRACK_MISSING="Track aus der .cue nicht daneben gefunden:"
T_TRACK_ECM="Track ist ECM-komprimiert, verschiebe ihn unverändert:"
T_TRACK_MAPPED="Die .cue nennt diesen Track anders, nehme die Spieldatei:"
T_TRACK_EXTRA="Nehme eine Spieldatei, die nicht in der .cue steht:"
T_MISSING_WARN="Das Spiel wurde verschoben, aber einige Tracks aus der .cue wurden nicht gefunden. Ohne sie startet das Spiel eventuell nicht:"
T_CUE_EMPTY="Die .cue enthält keine FILE-Zeilen, verschiebe nur die .cue selbst"
T_MOUNTED="Abbild eingehängt:"
T_MOUNT_ERR="Fehler beim Mounten des virtuellen Datenträgers."
T_LOOP_ERR="Loop-Gerät für ISO konnte nicht erstellt werden."
T_COPY_ERR="Verschieben fehlgeschlagen (Code"
T_COPIED="Dateien verschoben"
T_CUE_FIXED="Name in der .cue korrigiert:"
T_CUE_OK="Namen in der .cue stimmen mit den Dateien überein"
T_CUE_SKIP="Schritt übersprungen: das Spiel hat keine .cue"
T_PERMS="Zugriffsrechte gesetzt"
T_SUCCESS="Status: Spiel erfolgreich übertragen!"
T_FAIL="Status: Verschieben fehlgeschlagen"
T_TIME="Zeit:"
T_AUTOCLOSE="[Auto-Schließen]: in %d Sek... "
# <<< STRINGS

# --- PS1 PALETTE (256 colors) ---
ESC=$'\033'
NC="${ESC}[0m"; BOLD="${ESC}[1m"
DIM="${ESC}[38;5;244m"; GREY="${ESC}[38;5;250m"; W="${ESC}[38;5;231m"
PR="${ESC}[38;5;203m"; PY="${ESC}[38;5;221m"; PG="${ESC}[38;5;78m"; PB="${ESC}[38;5;75m"; PP="${ESC}[38;5;212m"
G="$PG"; Y="$PY"; R="$PR"
SHAPES=("" "△" "○" "✕" "□")                  # PlayStation buttons = stages 1..4
SHAPE_C=("" 78 203 75 212)                   # green / red / blue / pink

msg_error() { kdialog --title "DuckStation Manager" --error "$1" 2>/dev/null; }

# =================================================================
# ANIMATED HEADER + FOOTER (Python 3, comes with SteamOS; without it a simple text header is used)
#   layout COLS LINES  |  ticker COLS LINES TIER ROWS DUCK_W STATE_FILE PROG_FILE
# =================================================================
PYBIN=$(command -v python3 || command -v python)
IFS= read -r -d '' DUCK_PY <<'DUCK_PY_EOF'
# DuckStation Unpacker - animated header (3D title wave + duck carrying folders) and footer.
# Drawn with quadrant block characters: one terminal cell = 2x2 pixels, max 2 colours per cell.
import sys, os, time

GLYPHS = {10: {'U': (8, [194, 199, 199, 199, 199, 199, 198, 230, 254, 124]), 'N': (8, [194, 227, 243, 243, 251, 219, 207, 207, 207, 199]), 'P': (7, [120, 126, 119, 99, 103, 127, 124, 96, 96, 96]), 'A': (9, [24, 56, 124, 124, 108, 238, 254, 254, 455, 387]), 'C': (7, [14, 63, 113, 96, 96, 96, 96, 112, 127, 31]), 'K': (8, [194, 206, 204, 248, 240, 240, 248, 220, 206, 199]), 'E': (6, [63, 63, 56, 48, 63, 63, 48, 48, 63, 63]), 'R': (8, [240, 252, 238, 206, 236, 252, 252, 206, 198, 199]), 'D': (8, [240, 254, 254, 199, 195, 195, 195, 199, 254, 252]), 'S': (7, [28, 126, 98, 96, 124, 62, 7, 7, 126, 126]), 'T': (8, [255, 255, 60, 24, 24, 24, 24, 24, 24, 24]), 'I': (2, [3, 3, 3, 3, 3, 3, 3, 3, 3, 3]), 'O': (8, [24, 126, 231, 195, 195, 195, 195, 199, 255, 126])}, 12: {'U': (9, [451, 451, 451, 451, 451, 451, 451, 451, 455, 231, 255, 126]), 'N': (10, [903, 967, 967, 999, 999, 951, 951, 959, 927, 927, 911, 911]), 'P': (9, [504, 510, 511, 455, 455, 463, 510, 508, 448, 448, 448, 448]), 'A': (11, [112, 120, 248, 248, 220, 476, 460, 462, 1022, 1022, 775, 1799]), 'C': (9, [62, 255, 243, 448, 448, 448, 448, 448, 448, 481, 255, 126]), 'K': (10, [903, 910, 924, 952, 1008, 992, 1008, 1016, 952, 924, 910, 903]), 'E': (8, [254, 255, 254, 224, 224, 254, 254, 224, 224, 224, 255, 255]), 'R': (10, [1008, 1020, 1020, 910, 908, 1020, 1016, 1020, 924, 910, 910, 903]), 'D': (10, [1008, 1020, 1022, 911, 903, 903, 903, 903, 903, 926, 1022, 1016]), 'S': (8, [62, 127, 231, 224, 240, 254, 127, 15, 3, 199, 255, 254]), 'T': (10, [1023, 1023, 1023, 112, 112, 112, 112, 112, 112, 112, 112, 112]), 'I': (3, [7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7]), 'O': (11, [240, 1020, 926, 1806, 1806, 1799, 1799, 1798, 1806, 1950, 1020, 504])}, 14: {'U': (11, [0, 1927, 1927, 1927, 1927, 1927, 1927, 1927, 1927, 1935, 911, 990, 1022, 508]), 'N': (11, [0, 1927, 1991, 1991, 2023, 2023, 1911, 1911, 1855, 1855, 1823, 1823, 1807, 1807]), 'P': (10, [0, 1020, 1022, 975, 967, 967, 975, 1023, 1022, 1008, 960, 960, 960, 960]), 'A': (12, [0, 240, 248, 248, 504, 476, 476, 924, 910, 1022, 2046, 2047, 1799, 3591]), 'C': (10, [0, 127, 511, 483, 960, 896, 896, 896, 896, 896, 960, 483, 255, 126]), 'K': (12, [0, 3870, 3900, 3960, 3952, 4064, 4032, 4032, 4064, 4080, 3960, 3900, 3870, 3855]), 'E': (9, [0, 511, 511, 510, 480, 480, 510, 510, 510, 480, 480, 511, 511, 511]), 'R': (11, [0, 2040, 2044, 1982, 1950, 1950, 1948, 2040, 2040, 1948, 1950, 1934, 1935, 1927]), 'D': (12, [0, 4080, 4092, 4094, 3870, 3854, 3855, 3855, 3855, 3854, 3870, 4092, 4092, 4080]), 'S': (10, [0, 254, 510, 966, 896, 960, 504, 510, 126, 14, 15, 910, 1022, 508]), 'T': (11, [0, 2047, 2047, 1022, 112, 112, 112, 112, 112, 112, 112, 112, 112, 112]), 'I': (4, [0, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15]), 'O': (12, [0, 504, 2044, 1950, 3855, 3599, 3591, 3591, 3591, 3599, 3855, 1950, 2044, 504])}}
TEXT = "UNPACKER DUCKSTATION"
DWELL = 3
LIFT = 1
SIDE = [244, 241, 239, 237, 236, 235]
FACE, EDGE = 16, 255
GLARE = [229, 222, 220, 214, 208]
TIERS = [(12, 14, 4), (10, 12, 3)]         # (normal cap, big cap, 3D depth) in pixels
DUCK_W = 36                                 # duck scene width in terminal columns
FOOT = 5

# ---------------- title ----------------
def _bits(cap, ch):
    w, rows = GLYPHS[cap][ch]
    return [[(r >> (w - 1 - x)) & 1 for x in range(w)] for r in rows]

_SPR = {}
def sprite(cap, ch, depth):
    key = (cap, ch, depth)
    if key not in _SPR:
        g = _bits(cap, ch); h, w = len(g), len(g[0])
        dil = set()
        face = []
        for y in range(h):
            for x in range(w):
                if g[y][x]:
                    face.append((x + 1, y + 1))
                    for dy in (0, 1, 2):
                        for dx in (0, 1, 2):
                            dil.add((x + dx, y + dy))
        side = []
        for e in range(depth, 0, -1):
            c = SIDE[min(e - 1, len(SIDE) - 1)]
            side.extend((x + e, y + e, c) for (x, y) in dil)
        _SPR[key] = (w + 2, h + 2, side, list(dil), face)
    return _SPR[key]

def title_size(tier):
    cn, cb, depth = tier
    w = 0
    for ch in TEXT:
        w += 4 if ch == ' ' else sprite(cn, ch, depth)[0]
    return w + depth + 2 + 3, cb + 2 + depth + LIFT     # (+3: room for the bigger letter)

def draw_title(cv, ox, oy, f, tier):
    cn, cb, depth = tier
    H = title_size(tier)[1]
    n = sum(1 for c in TEXT if c != ' ')
    period = (n + 4) * DWELL
    ph = f % period
    peak, sub = ph // DWELL - 2, ph % DWELL
    placed, x, k = [], 0, 0
    for ch in TEXT:
        if ch == ' ':
            x += 4; continue
        d = abs(k - peak)
        big = d == 0
        sp = sprite(cb if big else cn, ch, depth)
        lift = LIFT if d == 1 else 0
        placed.append((x, H - depth - sp[1] - lift, sp, big))
        x += sp[0]; k += 1
    HH, WW = len(cv), len(cv[0])
    def put(X, Y, c):
        X += ox; Y += oy
        if 0 <= Y < HH and 0 <= X < WW:
            cv[Y][X] = c
    for (x0, y0, sp, big) in placed:
        for (x, y, c) in sp[2]:
            put(x0 + x, y0 + y, c)
    for (x0, y0, sp, big) in placed:
        for (x, y) in sp[3]:
            put(x0 + x, y0 + y, EDGE)
        for (x, y) in sp[4]:
            put(x0 + x, y0 + y, FACE)
        if big:                                     # golden glare sweeping across the big letter
            gx = x0 + (sub * (sp[0] + 4)) // DWELL - 2
            gy = y0 + sp[1] // 3
            for dx in range(-9, 10):
                put(gx + dx, gy, 230 if abs(dx) < 2 else GLARE[min(4, (abs(dx) - 2) // 2)])
            for dy in (-2, -1, 1, 2):
                put(gx, gy + dy, 230 if abs(dy) == 1 else 222)

# ---------------- duck ----------------
DUCK = ["....YYYY...", "...YYYYYY..", "...YYYKYYOO", "....YYYYYO.", ".....YYY...",
        "Y...YYYYY..", "YYYYYYYYYY.", "YYYWWWWYYY.", ".YYYYYYYYy.", "..yYYYYYy.."]
LEGS = [["...O...O...", "..OO..OO..."], ["....O.O....", "...OO.OO..."],
        ["...O...O...", "..OO..OO..."], ["..O.....O..", ".OO....OO.."]]
DCOL = {'Y': 221, 'y': 178, 'W': 214, 'O': 208, 'K': 16}
FOLDER = ["FF...", "FFFFF", "FfffF", "FFFFF"]
FCOL = [{'F': 75, 'f': 117}, {'F': 69, 'f': 111}]
SCENE_H = 14

def draw_duck(cv, ox, oy, f, sw):
    """sw = scene width in duck pixels (1 duck pixel = 2 screen pixels wide)"""
    HH, WW = len(cv), len(cv[0])
    def put(x, y, c):
        if 0 <= x < sw:
            for k in (0, 1):
                X, Y = ox + 2 * x + k, oy + y
                if 0 <= Y < HH and 0 <= X < WW:
                    cv[Y][X] = c
    def spr(rows, cmap, x0, y0, mirror=False):
        for yy, row in enumerate(rows):
            if mirror:
                row = row[::-1]
            for xx, ch in enumerate(row):
                if ch != '.':
                    put(x0 + xx, y0 + yy, cmap[ch])
    ground = SCENE_H - 1
    for x in range(0, sw, 2):
        put(x, ground, 240)
    dw = len(DUCK[0])
    xmin, xmax = 6, sw - 6 - dw
    trip, pause = max(1, xmax - xmin), 4
    cycle = 2 * (trip + pause)
    t = f % cycle
    n_drop = (f // cycle) % 4
    if t < trip:
        x, face, carry, moving = xmin + t, 1, False, True
    elif t < trip + pause:
        x, face, carry, moving = xmax, 1, t >= trip + pause // 2, False
    elif t < 2 * trip + pause:
        x, face, carry, moving = xmax - (t - trip - pause), -1, True, True
    else:
        x, face, carry, moving = xmin, -1, t < 2 * trip + pause + pause // 2, False
        if not carry:
            n_drop += 1
    for i in range(min(n_drop, 3)):
        spr(FOLDER, FCOL[i % 2], 0, ground - 4 * (i + 1))
    spr(FOLDER, FCOL[0], sw - 5, ground - 4)
    bob = 1 if moving and (f // 2) % 2 else 0
    y0 = ground - 12 - bob
    legs = LEGS[(f // 2) % 4] if moving else LEGS[0]
    spr(DUCK + legs, DCOL, x, y0, mirror=(face < 0))
    if carry:
        spr(FOLDER, FCOL[0], x + dw - 1 if face > 0 else x - 4, y0 + 1, mirror=(face < 0))

# ---------------- quadrant output ----------------
QCH = {0: ' ', 8: '▘', 4: '▝', 2: '▖', 1: '▗', 12: '▀', 3: '▄', 10: '▌',
       5: '▐', 9: '▚', 6: '▞', 14: '▛', 13: '▜', 11: '▙', 7: '▟', 15: '█'}

def _rgb(n):
    if n < 16:
        return (0, 0, 0) if n == 0 or n == 16 else (128, 128, 128)
    if n < 232:
        n -= 16; v = (0, 95, 135, 175, 215, 255)
        return (v[n // 36], v[(n // 6) % 6], v[n % 6])
    g = 8 + (n - 232) * 10
    return (g, g, g)

def to_rows(cv, cols):
    out = []
    for y in range(0, len(cv), 2):
        a, b = cv[y], cv[y + 1]
        s, cur = [], None
        for cx in range(cols):
            px = (a[2 * cx], a[2 * cx + 1], b[2 * cx], b[2 * cx + 1])
            cnt = {}
            for p in px:
                cnt[p] = cnt.get(p, 0) + 1
            keep = sorted(cnt, key=lambda q: (-cnt[q], q is None))[:2]
            if len(keep) == 2 and None in keep:
                fg, bg = [q for q in keep if q is not None][0], None
            elif len(keep) == 2:
                fg, bg = keep
            else:
                fg, bg = keep[0], None
            mask = 0
            for i, p in enumerate(px):
                if p is None:
                    continue
                if p != fg and p != bg:                    # 3rd colour: snap to the nearer one
                    if bg is None:
                        p = fg
                    else:
                        r = _rgb(p)
                        p = fg if sum((u - v) ** 2 for u, v in zip(r, _rgb(fg))) <= sum((u - v) ** 2 for u, v in zip(r, _rgb(bg))) else bg
                if p == fg and fg is not None:
                    mask |= 8 >> i
            if fg is None or mask == 0:
                key, ch = (None, bg), (' ' if bg is None else '█')
                if bg is not None:
                    key = (bg, None)
            else:
                key, ch = (fg, bg), QCH[mask]
            if key != cur:
                if key == (None, None):
                    s.append('\033[0m')
                elif key[1] is None:
                    s.append('\033[0;38;5;%dm' % key[0])
                else:
                    s.append('\033[0;38;5;%d;48;5;%dm' % key)
                cur = key
            s.append(ch)
        s.append('\033[0m')
        out.append(''.join(s))
    return out

# ---------------- layout ----------------
def layout(cols, lines):
    """-> tier index (-1 = plain text), banner rows, duck width"""
    for duck in (True, False):
        for i, tier in enumerate(TIERS):
            tw, th = title_size(tier)
            tcols = (tw + 1) // 2 + 2
            rows = (max(th, SCENE_H if duck else 0) + 1) // 2
            need = tcols + (3 + DUCK_W if duck else 0)
            if cols >= need and lines >= rows + 6 + FOOT + 6:
                return i, rows, (DUCK_W if duck else 0)
    return -1, 1, 0

# ---------------- footer ----------------
SPIN = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"
SHAPES = ["", "△", "○", "✕", "□"]
SHAPE_C = [0, 78, 203, 75, 212]
PAL = [203, 209, 215, 221, 185, 149, 113, 78, 75, 69]
BLOCKS = " ▏▎▍▌▋▊▉"

def iec(n):
    n = float(n)
    for u in ("B", "KiB", "MiB", "GiB", "TiB"):
        if n < 1024 or u == "TiB":
            return ("%d%s" % (n, u)) if u == "B" else ("%.1f%s" % (n, u))
        n /= 1024

def ticker(cols, lines, tier_i, rows, duck_w, state_file, prog_file):
    E = '\033'
    T = os.environ
    t_stage, t_speed, t_done, t_left, t_st = (T.get(k, d) for k, d in (
        ("DM_STAGE", "STAGE"), ("DM_SPEED", "Speed"), ("DM_DONE", "Done"), ("DM_LEFT", "Left"), ("DM_STAGE_T", "Stage")))
    top = lines - FOOT + 1
    barw = max(12, min(76, cols - 10))
    sep = "━" * cols
    tier = TIERS[tier_i] if tier_i >= 0 else None
    if tier:
        tw, th = title_size(tier)
        tcols = (tw + 1) // 2 + 2
    W = cols * 2
    H = rows * 2
    frame, last_stage, t0 = 0, None, time.time()
    st = ("1", "", "0", "none")
    prog = None
    while True:
        tick = time.time()
        try:
            with open(state_file) as fh:
                p = fh.read().strip().split("|")
            if len(p) == 4 and p[3]:
                st = p
        except OSError:
            pass
        stage_idx, stage_name, total, mode = int(st[0] or 1), st[1], int(st[2] or 0), st[3]
        if stage_idx != last_stage:
            last_stage, t0, prog = stage_idx, time.time(), None
        if mode == "rsync" and frame % 3 == 0:
            try:
                with open(prog_file) as fh:
                    q = fh.read().strip().split("|")
                if len(q) == 4 and q[1]:
                    prog = q
            except OSError:
                pass
        out = [E + "7" + E + "[?25l"]
        # banner
        if tier:
            cv = [[None] * W for _ in range(H)]
            draw_title(cv, 4, H - th, frame, tier)
            if duck_w:
                draw_duck(cv, 2 * (tcols + 3), H - SCENE_H, frame, duck_w)
            for i, r in enumerate(to_rows(cv, cols)):
                out.append("%s[%d;1H%s" % (E, 2 + i, r))
        # footer
        el = int(time.time() - t0)
        el_s = "%02d:%02d" % (el // 60, el % 60)
        have, pct, speed_s, done_s, total_s, eta_s = False, 0, "—", "—", "—", "--:--"
        if mode == "done":
            have, pct = True, 100
        elif mode == "rsync" and prog:
            have = True
            pct = min(100, int(prog[1]))
            speed_s = prog[2]
            eta_s = prog[3][2:] if prog[3].startswith("0:") else prog[3]
            done_s, total_s = iec(int(prog[0] or 0)), iec(total)
        tl = ""
        for i in range(1, 5):
            if i < stage_idx:
                tl += "%s[1;38;5;%dm%s%s[0m " % (E, SHAPE_C[i], SHAPES[i], E)
            elif i == stage_idx:
                tl += ("%s[1;38;5;%dm%s%s[0m " % (E, SHAPE_C[i], SHAPES[i], E)) if (frame // 4) % 2 else ("%s[1;38;5;231m%s%s[0m " % (E, SHAPES[i], E))
            else:
                tl += "%s[38;5;244m%s%s[0m " % (E, SHAPES[i], E)
        p = (frame * 3) % (cols + 12)
        if 6 <= p and p - 6 < cols:
            s0 = p - 6
            l1 = "%s[38;5;250m%s%s[38;5;231m%s%s[38;5;250m%s%s[0m" % (E, sep[:s0], E, sep[s0:s0 + 6], E, sep[s0 + 6:], E)
        else:
            l1 = "%s[38;5;250m%s%s[0m" % (E, sep, E)
        dots = ("", ".", "..", "...")[(frame // 3) % 4]
        l2 = " %s[38;5;75m%s%s[0m %s[1m%s %d/4%s[0m %s[38;5;244m▸%s[0m %s[38;5;231m%s%s[0m%s   %s" % (
            E, SPIN[frame % 10], E, E, t_stage, stage_idx, E, E, E, E, stage_name, E, dots, tl)
        bar = []
        if not have:
            span = barw - 8
            q = frame % (2 * span)
            if q > span:
                q = 2 * span - q
            for i in range(barw):
                if q <= i < q + 8:
                    bar.append("%s[38;5;%dm█" % (E, PAL[(i - q) * len(PAL) // 8]))
                else:
                    bar.append("%s[38;5;238m░" % E)
            pct_s = " ···"
        else:
            eighths = pct * barw * 8 // 100
            filled, frac = eighths // 8, eighths % 8
            sh = (frame * 2) % (filled + 10)
            for i in range(barw):
                c = PAL[i * len(PAL) // barw]
                if i < filled:
                    bar.append("%s[38;5;%dm█" % (E, 231 if abs(i - sh) < 2 else c))
                elif i == filled and frac:
                    bar.append("%s[38;5;%dm%s" % (E, c, BLOCKS[frac]))
                else:
                    bar.append("%s[38;5;238m░" % E)
            pct_s = "%3d%%" % pct
        l3 = " %s%s[0m %s[1;38;5;231m%s%s[0m" % ("".join(bar), E, E, pct_s, E)
        D = E + "[38;5;244m"; N = E + "[0m"
        if mode == "rsync":
            l4 = " %s%s%s %s  %s│%s  %s%s%s %s / %s  %s│%s  %s%s%s %s  %s│%s  %s%s%s %s" % (
                D, t_speed, N, speed_s, D, N, D, t_done, N, done_s, total_s, D, N, D, t_left, N, eta_s, D, N, D, t_st, N, el_s)
        else:
            l4 = " %s%s:%s %s" % (D, t_st, N, el_s)
        l5 = "%s%s%s" % (D, sep, N)
        for i, l in enumerate((l1, l2, l3, l4, l5)):
            out.append("%s[%d;1H%s[2K%s" % (E, top + i, E, l))
        out.append(E + "8")
        try:
            os.write(1, "".join(out).encode("utf-8"))
        except OSError:
            return
        frame += 1
        time.sleep(max(0.0, 0.1 - (time.time() - tick)))

if __name__ == "__main__":
    a = sys.argv
    if a[1] == "layout":
        print("%d %d %d" % layout(int(a[2]), int(a[3])))
    elif a[1] == "ticker":
        ticker(int(a[2]), int(a[3]), int(a[4]), int(a[5]), int(a[6]), a[7], a[8])
DUCK_PY_EOF

# =================================================================
# DOLPHIN MENU (run the script once without arguments; it also repairs itself
# when the script was moved or the menu comes from an older version)
# =================================================================
MENU_REV="2"
write_menu() {
    mkdir -p ~/.local/share/kio/servicemenus
    cat > "$MENU_FILE" <<EOF
# menu-rev: ${MENU_REV}
[Desktop Entry]
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
MimeType=application/x-cd-image;model/x.iti.iso;application/x-cue;
Actions=unpackAuto;unpackChangePath;
X-KDE-Submenu=${T_SUBMENU}
X-KDE-Priority=TopLevel
Icon=drive-removable-media-usb

[Desktop Action unpackAuto]
Name=${T_ACT_AUTO}
Icon=archive-extract
Exec=konsole -e "${REAL_SCRIPT_PATH}" %u --auto

[Desktop Action unpackChangePath]
Name=${T_ACT_ASK}
Icon=document-export
Exec=konsole -e "${REAL_SCRIPT_PATH}" %u --change-path
EOF
    chmod +x "$MENU_FILE" 2>/dev/null
    if [ -d ~/.local/share/kservices5/ServiceMenus ]; then
        cp "$MENU_FILE" ~/.local/share/kservices5/ServiceMenus/ 2>/dev/null
    fi
}
ensure_menu() {
    [ -f "$MENU_FILE" ] && grep -qF "\"$REAL_SCRIPT_PATH\"" "$MENU_FILE" && grep -qF "menu-rev: ${MENU_REV}" "$MENU_FILE" && return 0
    write_menu
}

if [ -z "$1" ]; then
    write_menu
    kdialog --msgbox "$T_ACTIVATED" &
    exit 0
fi

# =================================================================
# INPUT
# =================================================================
RAW_URL="$1"
MODE="$2"
PATH_ENC="${RAW_URL#file://}"
REAL_PATH=$(printf '%b' "${PATH_ENC//%/\\x}")

if [ ! -f "$REAL_PATH" ]; then msg_error "$T_NOT_FOUND
$REAL_PATH"; exit 1; fi

SRC_DIR=$(dirname "$REAL_PATH")
FILE_NAME=$(basename "$REAL_PATH")
FILE_EXT="${FILE_NAME##*.}"
EXT_LC="${FILE_EXT,,}"
BASE_NAME="${FILE_NAME%.*}"

case "$EXT_LC" in
    cue|bin|iso) ;;
    *) msg_error "$T_BAD_FORMAT
$FILE_NAME"; exit 1 ;;
esac
for t in rsync numfmt df stat; do
    command -v "$t" >/dev/null || { msg_error "$T_NO_TOOL $t"; exit 1; }
done
ensure_menu

# --- PATH MANAGEMENT (same config file as v1.3, the saved folder is kept) ---
touch "$CONFIG_FILE" 2>/dev/null
SAVED_PATH=$(grep "^TARGET_DIR=" "$CONFIG_FILE" 2>/dev/null | tail -n 1 | cut -d'=' -f2-)
if [ "$MODE" == "--change-path" ] || [ -z "$SAVED_PATH" ] || [ ! -d "$SAVED_PATH" ]; then
    USER_PATH=$(kdialog --title "$T_PICK_DIR" --getexistingdirectory "$HOME")
    if [ -n "$USER_PATH" ]; then
        sed -i '/^TARGET_DIR=/d' "$CONFIG_FILE" 2>/dev/null
        echo "TARGET_DIR=$USER_PATH" >> "$CONFIG_FILE"
        SAVED_PATH="$USER_PATH"
    else
        exit 1
    fi
fi
DEST="$SAVED_PATH"

# =================================================================
# STATE, CLEANUP
# =================================================================
STATE_FILE=$(mktemp /tmp/duckmv.XXXXXX)
PROG_FILE=$(mktemp /tmp/duckmv.XXXXXX)
LOOP_DEV=""
TICKER_PID=""
CLEANED=0

cleanup() {
    [ "$CLEANED" = 1 ] && return
    CLEANED=1
    [ -n "$TICKER_PID" ] && kill "$TICKER_PID" 2>/dev/null
    printf '\033[0m\033[r\033[?25h'
    if [ -n "$LOOP_DEV" ]; then
        udisksctl unmount -b "$LOOP_DEV" --no-user-interaction &>/dev/null
        udisksctl loop-delete -b "$LOOP_DEV" --no-user-interaction &>/dev/null
    fi
    rm -f "$STATE_FILE" "$PROG_FILE"
}
trap cleanup EXIT
trap 'echo; exit 130' INT TERM HUP

# =================================================================
# INTERFACE: log, header, animated footer
# =================================================================
COLS=$(tput cols 2>/dev/null); LINES_N=$(tput lines 2>/dev/null)
[[ "$COLS" =~ ^[0-9]+$ ]] && ((COLS >= 40)) || COLS=80
[[ "$LINES_N" =~ ^[0-9]+$ ]] && ((LINES_N >= 20)) || LINES_N=24
FOOT=5
TIER=-1; BROWS=1; DUCK_W=0
if [ -n "$PYBIN" ]; then
    read -r TIER BROWS DUCK_W < <("$PYBIN" -c "$DUCK_PY" layout "$COLS" "$LINES_N" 2>/dev/null)
    [[ "$TIER" =~ ^-?[0-9]+$ && "$BROWS" =~ ^[0-9]+$ && "$DUCK_W" =~ ^[0-9]+$ ]] || { TIER=-1; BROWS=1; DUCK_W=0; }
fi
HEAD=$((BROWS + 6))                 # border, banner, version, border, target, path, files
ROW_FILES=$((BROWS + 6))
LOG_W=$((COLS - 12))

log_line() { printf '%s%(%H:%M:%S)T%s %s%s%s %s\n' "$DIM" -1 "$NC" "$1" "$2" "$NC" "$3"; }
log_info() { log_line "$PB" "●" "$*"; }
log_ok()   { log_line "$PG" "✔" "$*"; }
log_warn() { log_line "$PY" "▲" "$*"; }
log_err()  { log_line "$PR" "✖" "$*"; }
log_head() { printf '\n%s━━ %s%s%s %s%s%s ━━%s\n' "$GREY" "${ESC}[38;5;${SHAPE_C[$1]}m" "${SHAPES[$1]}" "$NC" "$W$BOLD" "$2" "$NC$GREY" "$NC"; }

set_state() { printf '%s|%s|%s|%s\n' "$1" "$2" "${3:-0}" "${4:-none}" > "$STATE_FILE"; }
begin_stage() { log_head "$1" "$T_STAGE $1/4 ▸ ${T_STAGES[$1]}"; : > "$PROG_FILE"; set_state "$1" "${T_STAGES[$1]}" "${2:-0}" "${3:-none}"; }
hdr_set() { printf '%s7\033[%d;3H\033[K%s%s8' "$ESC" "$1" "$2" "$ESC"; }

draw_header() {
    local line; printf -v line '%*s' "$COLS" ''; line=${line// /━}
    local r=$((BROWS + 2))
    clear
    printf '\033[1;1H%s%s%s' "$GREY" "$line" "$NC"
    printf '\033[%d;3H%sv.%s  ·  PS1  ·  CUE-Fix  ·  Multi-Track  ·  ISO-Mount%s   %s△ %s○ %s✕ %s□%s' \
        "$r" "$DIM" "$VERSION" "$NC" "$PG" "$PR" "$PB" "$PP" "$NC"
    printf '\033[%d;1H%s%s%s' "$((r + 1))" "$GREY" "$line" "$NC"
    local dshow="${DEST/#$HOME/\~}"
    printf '\033[%d;3H%s%s%s %s%s%s' "$((r + 2))" "$PB" "$T_TARGET" "$NC" "$PG" "${BASE_NAME:0:LOG_W}" "$NC"
    printf '\033[%d;3H%s%s%s %s' "$((r + 3))" "$PB" "$T_PATH" "$NC" "${dshow:0:LOG_W}"
}

# simple header (small window or no python3): the title lights up letter by letter
intro_animation() {
    local title="UNPACKER  DUCKSTATION" n pos i d col out
    n=${#title}
    printf '\033[?25l'
    for ((pos = -3; pos <= n + 3; pos++)); do
        out=""
        for ((i = 0; i < n; i++)); do
            d=$((i - pos)); ((d < 0)) && d=$((-d))
            if ((i > pos + 2)); then col=240
            elif ((d == 0)); then col=220
            elif ((d == 1)); then col=231
            else col=255; fi
            out+="${ESC}[1;38;5;${col}m${title:i:1}"
        done
        printf '\033[2;3H%s%s' "$out" "$NC"
        sleep 0.025
    done
}

ticker() {
    local frame=0 last_stage=-1 s_i s_n s_tot s_m p_b p_pct p_sp p_eta
    local stage_idx=1 stage_name="" total=0 mode=none
    local pct=0 stage_t0=$SECONDS el=0 have=0
    local speed_s="—" done_s="—" total_s="—" eta_s="--:--" el_s="00:00" pct_s="  0%"
    local spin=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
    local pal=(203 209 215 221 185 149 113 78 75 69); local npal=${#pal[@]}
    local dots=("" "." ".." "...")
    local blocks=(" " ▏ ▎ ▍ ▌ ▋ ▊ ▉)
    local top=$((LINES_N - FOOT + 1))
    local barw=$((COLS - 10)); ((barw > 76)) && barw=76; ((barw < 12)) && barw=12
    local sep; printf -v sep '%*s' "$COLS" ''; sep=${sep// /━}
    local i c d p s0 sh filled frac span eighths bar tl l1 l2 l3 l4 l5

    while :; do
        if IFS='|' read -r s_i s_n s_tot s_m < "$STATE_FILE" && [ -n "$s_m" ]; then
            stage_idx=$s_i; stage_name=$s_n; total=${s_tot:-0}; mode=$s_m
        fi
        if [ "$stage_idx" != "$last_stage" ]; then
            last_stage=$stage_idx; pct=0; have=0; stage_t0=$SECONDS
            speed_s="—"; done_s="—"; total_s="—"; eta_s="--:--"
        fi
        if ((frame % 5 == 0)); then
            if [ "$mode" = rsync ] && IFS='|' read -r p_b p_pct p_sp p_eta < "$PROG_FILE" && [ -n "$p_pct" ]; then
                have=1; pct=$p_pct; ((pct > 100)) && pct=100
                speed_s=$p_sp; eta_s=${p_eta#0:}
                done_s=$(numfmt --to=iec-i --suffix=B "$p_b" 2>/dev/null || echo "$p_b")
                total_s=$(numfmt --to=iec-i --suffix=B "$total" 2>/dev/null || echo "$total")
            elif [ "$mode" = done ]; then
                have=1; pct=100; eta_s="00:00"
            fi
            el=$((SECONDS - stage_t0)); printf -v el_s '%02d:%02d' $((el / 60)) $((el % 60))
            printf -v pct_s '%3d%%' "$pct"
        fi

        # stage timeline: done = coloured shape, current = blinking, next = dim
        tl=""
        for ((i = 1; i <= 4; i++)); do
            if ((i < stage_idx)); then tl+="${ESC}[1;38;5;${SHAPE_C[i]}m${SHAPES[i]}${NC} "
            elif ((i == stage_idx)); then
                if (((frame / 4) % 2)); then tl+="${ESC}[1;38;5;${SHAPE_C[i]}m${SHAPES[i]}${NC} "; else tl+="${W}${SHAPES[i]}${NC} "; fi
            else tl+="${DIM}${SHAPES[i]}${NC} "; fi
        done

        # top separator with a running highlight
        p=$(((frame * 3) % (COLS + 12)))
        if ((p >= 6 && p - 6 < COLS)); then
            s0=$((p - 6))
            l1="${GREY}${sep:0:s0}${W}${sep:s0:6}${GREY}${sep:s0+6}${NC}"
        else
            l1="${GREY}${sep}${NC}"
        fi

        l2=" ${PB}${spin[frame % 10]}${NC} ${BOLD}${T_STAGE} ${stage_idx}/4${NC} ${DIM}▸${NC} ${W}${stage_name}${NC}${dots[(frame / 3) % 4]}   ${tl}"

        bar=""
        if ((have == 0)); then
            span=$((barw - 8)); p=$((frame % (2 * span))); ((p > span)) && p=$((2 * span - p))
            for ((i = 0; i < barw; i++)); do
                if ((i >= p && i < p + 8)); then c=${pal[(i - p) * npal / 8]}; bar+="${ESC}[38;5;${c}m█"
                else bar+="${ESC}[38;5;238m░"; fi
            done
            pct_s=" ···"
        else
            eighths=$((pct * barw * 8 / 100)); filled=$((eighths / 8)); frac=$((eighths % 8))
            sh=$(((frame * 2) % (filled + 10)))
            for ((i = 0; i < barw; i++)); do
                c=${pal[i * npal / barw]}
                if ((i < filled)); then
                    d=$((i - sh)); ((d < 0)) && d=$((-d)); ((d < 2)) && c=231
                    bar+="${ESC}[38;5;${c}m█"
                elif ((i == filled && frac > 0)); then bar+="${ESC}[38;5;${c}m${blocks[frac]}"
                else bar+="${ESC}[38;5;238m░"; fi
            done
        fi
        l3=" ${bar}${NC} ${BOLD}${W}${pct_s}${NC}"

        if [ "$mode" = rsync ]; then
            l4=" ${DIM}${T_SPEED}${NC} ${speed_s}  ${DIM}│${NC}  ${DIM}${T_DONE_OF}${NC} ${done_s} / ${total_s}  ${DIM}│${NC}  ${DIM}${T_LEFT}${NC} ${eta_s}  ${DIM}│${NC}  ${DIM}${T_STAGE_T}${NC} ${el_s}"
        else
            l4=" ${DIM}${T_STAGE_T}:${NC} ${el_s}"
        fi
        l5="${DIM}${sep}${NC}"

        printf '%s' "${ESC}7${ESC}[?25l${ESC}[${top};1H${ESC}[2K${l1}${ESC}[$((top + 1));1H${ESC}[2K${l2}${ESC}[$((top + 2));1H${ESC}[2K${l3}${ESC}[$((top + 3));1H${ESC}[2K${l4}${ESC}[$((top + 4));1H${ESC}[2K${l5}${ESC}8"
        ((frame++))
        sleep 0.1
    done
}

celebrate() {
    local i j out k
    local sym=(△ ○ ✕ □ · ' ' ' ' ' ')
    local col=(78 203 75 212 250 250 250 250)
    for ((i = 0; i < 14; i++)); do
        out=""
        for ((j = 0; j < 44; j++)); do
            k=$((RANDOM % 8))
            out+="${ESC}[38;5;${col[k]}m${sym[k]}"
        done
        printf '\r  %s%s' "$out" "$NC"
        sleep 0.09
    done
    printf '\n'
}

# rsync --info=name1,progress2: names end with \n, progress updates end with \r
stream_rsync() {
    local chunk part
    local -a parts
    while IFS= read -r -d $'\r' chunk || [ -n "$chunk" ]; do
        mapfile -t parts <<< "$chunk"
        for part in "${parts[@]}"; do
            # bytes may use "," "." or spaces as thousands separators, depending on the system language
            if [[ "$part" =~ ^[[:space:]]*([0-9][0-9.,\ ]*)[[:space:]]+([0-9]{1,3})%[[:space:]]+([^[:space:]]+)[[:space:]]+([0-9]+:[0-9]{2}:[0-9]{2}) ]]; then
                printf '%s|%s|%s|%s\n' "${BASH_REMATCH[1]//[^0-9]/}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "${BASH_REMATCH[4]}" > "$PROG_FILE"
            elif [[ -n "${part// }" && "$part" != */ && "$part" != "sending incremental file list" ]]; then
                printf '  %s▸%s %s%s%s\n' "$PG" "$NC" "$DIM" "${part:0:LOG_W}" "$NC"
            fi
        done
    done
}

free_bytes() { df --output=avail -B1 "$1" 2>/dev/null | tail -n 1 | tr -d ' '; }
need_space() {
    local f; f=$(free_bytes "$1")
    [[ "$f" =~ ^[0-9]+$ ]] || return 0
    ((f > $2 + 52428800))
}

# the header and footer keep animating until the window closes; the final text goes into the log area
finish_screen() { printf '\n'; }

fail() {
    log_err "$1"
    finish_screen
    echo -e "\n${PR}${BOLD}${T_FAIL}${NC}"
    msg_error "$1"
    exit 1
}

# =================================================================
# .CUE HELPERS
# =================================================================
glob_escape() { printf '%s' "$1" | sed 's/[][*?\\]/\\&/g'; }

# exact name first, then the same name in any letter case
find_ci() {
    [ -f "$1/$2" ] && { printf '%s\n' "$1/$2"; return 0; }
    local hit
    hit=$(find "$1" -maxdepth 1 -type f -iname "$(glob_escape "$2")" -print -quit 2>/dev/null)
    [ -n "$hit" ] && { printf '%s\n' "$hit"; return 0; }
    return 1
}

# prints the file names from every FILE line of a .cue
cue_tracks() {
    local line name
    while IFS= read -r line || [ -n "$line" ]; do
        line=${line%$'\r'}; line=${line#$'\xEF\xBB\xBF'}
        if [[ "$line" =~ ^[[:space:]]*[Ff][Ii][Ll][Ee][[:space:]]+\"([^\"]+)\" ]]; then
            name=${BASH_REMATCH[1]}
        elif [[ "$line" =~ ^[[:space:]]*[Ff][Ii][Ll][Ee][[:space:]]+([^[:space:]\"]+) ]]; then
            name=${BASH_REMATCH[1]}
        else
            continue
        fi
        name=${name##*/}; name=${name##*\\}
        printf '%s\n' "$name"
    done < "$1"
}

# rewrites FILE names in the copied .cue to the real names on disk
fix_cue() {
    local cue="$1" dir tmp line cr pre name post base real changed=0
    dir=$(dirname "$cue"); tmp="$cue.duckmv.$$"
    : > "$tmp" || return 1
    while IFS= read -r line || [ -n "$line" ]; do
        cr=""; [[ "$line" == *$'\r' ]] && { cr=$'\r'; line=${line%$'\r'}; }
        name=""
        if [[ "$line" =~ ^([^[:alpha:]\"]*[Ff][Ii][Ll][Ee][[:space:]]+\")([^\"]+)(\".*)$ ]]; then
            pre=${BASH_REMATCH[1]}; name=${BASH_REMATCH[2]}; post=${BASH_REMATCH[3]}
        elif [[ "$line" =~ ^([^[:alpha:]\"]*[Ff][Ii][Ll][Ee][[:space:]]+)([^[:space:]\"]+)(.*)$ ]]; then
            pre=${BASH_REMATCH[1]}; name=${BASH_REMATCH[2]}; post=${BASH_REMATCH[3]}
        fi
        if [ -n "$name" ] && [ ! -f "$dir/$name" ]; then
            base=${name##*/}; base=${base##*\\}
            if [ -n "${RENAME_MAP[$name]}" ] && [ -f "$dir/${RENAME_MAP[$name]}" ]; then
                real="$dir/${RENAME_MAP[$name]}"
            else
                real=$(find_ci "$dir" "$base") || real=""
            fi
            if [ -n "$real" ]; then
                real=$(basename "$real")
                if [ "$real" != "$name" ]; then
                    line="${pre}${real}${post}"; changed=$((changed + 1))
                    log_ok "$T_CUE_FIXED ${W}${name}${NC} → ${W}${real}${NC}"
                fi
            fi
        fi
        printf '%s%s\n' "$line" "$cr" >> "$tmp"
    done < "$cue"
    if ((changed > 0)); then
        cat "$tmp" > "$cue" && rm -f "$tmp"
    else
        rm -f "$tmp"
        log_ok "$T_CUE_OK"
    fi
}

declare -A RENAME_MAP=()

add_copy() {
    local q
    for q in "${COPY_LIST[@]}"; do [ "$q" == "$1" ] && return 0; done
    COPY_LIST+=("$1")
}

# files of this game that the .cue doesn't name correctly: names start with the .cue name,
# are not .cue files, are not already taken, and don't belong to another .cue in the folder
# ("Crash Bandicoot 2.bin" belongs to "Crash Bandicoot 2.cue", not to "Crash Bandicoot.cue")
game_files() {
    local cue="$1" dir base_lc f n n_lc c cb owned q t
    local -a others=() other_tracks=()
    dir=$(dirname "$cue"); base_lc=$(basename "$cue"); base_lc=${base_lc%.*}; base_lc=${base_lc,,}
    shopt -s nullglob nocaseglob
    for c in "$dir"/*.cue; do
        [ "$c" == "$cue" ] && continue
        cb=$(basename "$c"); cb=${cb%.*}; others+=("${cb,,}")
        while IFS= read -r t; do other_tracks+=("${t,,}"); done < <(cue_tracks "$c")
    done
    for f in "$dir"/*; do
        [ -f "$f" ] || continue
        n=$(basename "$f"); n_lc=${n,,}
        [[ "$n_lc" == *.cue || "$n_lc" == *.m3u ]] && continue
        [[ "$n_lc" == "$base_lc"* ]] || continue
        owned=0
        for q in "${COPY_LIST[@]}"; do [ "$q" == "$f" ] && owned=1; done
        for t in "${other_tracks[@]}"; do [ "$t" == "$n_lc" ] && owned=1; done
        for cb in "${others[@]}"; do
            ((${#cb} > ${#base_lc})) && [[ "$n_lc" == "$cb"* ]] && owned=1
        done
        ((owned)) || printf '%s\n' "$f"
    done | sort -V
    shopt -u nullglob nocaseglob
}

# =================================================================
# START
# =================================================================
draw_header
[ "$TIER" -lt 0 ] && intro_animation
printf '\033[%d;%dr' "$((HEAD + 1))" "$((LINES_N - FOOT))"
printf '\033[%d;1H' "$((HEAD + 1))"
if [ -n "$PYBIN" ]; then
    DM_STAGE="$T_STAGE" DM_SPEED="$T_SPEED" DM_DONE="$T_DONE_OF" DM_LEFT="$T_LEFT" DM_STAGE_T="$T_STAGE_T" \
        "$PYBIN" -c "$DUCK_PY" ticker "$COLS" "$LINES_N" "$TIER" "$BROWS" "$DUCK_W" "$STATE_FILE" "$PROG_FILE" 2>/dev/null &
else
    ticker &
fi
TICKER_PID=$!
disown "$TICKER_PID" 2>/dev/null

mkdir -p "$DEST"
chmod 777 "$DEST" 2>/dev/null

# ---------------- STAGE 1: preparation ----------------
begin_stage 1
COPY_LIST=()
MISSING_LIST=""
CUE_SRC=""
ISO_MOUNT=""

if [ "$EXT_LC" = cue ] || [ "$EXT_LC" = bin ]; then
    if [ "$EXT_LC" = cue ]; then
        CUE_SRC="$REAL_PATH"
    else
        # a .bin was clicked: find the .cue that lists it (same base name first)
        shopt -s nullglob nocaseglob
        cands=("$SRC_DIR"/*.cue)
        shopt -u nullglob nocaseglob
        for c in "${cands[@]}"; do
            cb=$(basename "$c"); cb=${cb%.*}
            [ "${cb,,}" == "${BASE_NAME,,}" ] && cands=("$c" "${cands[@]}") && break
        done
        for c in "${cands[@]}"; do
            while IFS= read -r t; do
                if [ "${t,,}" == "${FILE_NAME,,}" ]; then CUE_SRC="$c"; break 2; fi
            done < <(cue_tracks "$c")
        done
        if [ -z "$CUE_SRC" ]; then              # no .cue lists this .bin: take the .cue whose name is the
            best=0                               # longest beginning of the .bin name ("Tekken 3 (Track 2).bin" -> "Tekken 3.cue")
            for c in "${cands[@]}"; do
                cb=$(basename "$c"); cb=${cb%.*}; cb=${cb,,}
                if [[ "${BASE_NAME,,}" == "$cb"* ]] && ((${#cb} > best)); then CUE_SRC="$c"; best=${#cb}; fi
            done
        fi
        [ -n "$CUE_SRC" ] && log_info "$T_CUE_FOR_BIN ${W}$(basename "$CUE_SRC")${NC}"
    fi

    if [ -n "$CUE_SRC" ]; then
        COPY_LIST+=("$CUE_SRC")
        mapfile -t TRACKS < <(cue_tracks "$CUE_SRC")
        CUE_DIR=$(dirname "$CUE_SRC")
        missing_tracks=()
        for t in "${TRACKS[@]}"; do
            if p=$(find_ci "$CUE_DIR" "$t"); then
                add_copy "$p"
            elif p=$(find_ci "$CUE_DIR" "$t.ecm"); then     # track packed with ECM (X.bin -> X.bin.ecm)
                add_copy "$p"
                log_info "$T_TRACK_ECM ${W}$(basename "$p")${NC}"
            else
                missing_tracks+=("$t")
            fi
        done
        if ((${#missing_tracks[@]} > 0)); then
            # the .cue names files that aren't there (renamed game): look for this game's own files
            mapfile -t spare_all < <(game_files "$CUE_SRC")
            spare=(); extras=()
            for f in "${spare_all[@]}"; do
                case "${f,,}" in
                    *.bin|*.img|*.iso|*.wav|*.flac|*.ape|*.mp3|*.ogg) spare+=("$f") ;;
                    *) extras+=("$f") ;;                       # .sbi, .sub and other companions
                esac
            done
            for f in "${extras[@]}"; do add_copy "$f"; done
            if ((${#spare[@]} == ${#missing_tracks[@]})); then
                for i in "${!missing_tracks[@]}"; do
                    add_copy "${spare[i]}"
                    RENAME_MAP["${missing_tracks[i]}"]=$(basename "${spare[i]}")
                    log_warn "$T_TRACK_MAPPED ${W}${missing_tracks[i]}${NC} → ${W}$(basename "${spare[i]}")${NC}"
                done
                missing_tracks=()
            else
                for f in "${spare[@]}"; do add_copy "$f"; log_warn "$T_TRACK_EXTRA ${W}$(basename "$f")${NC}"; done
            fi
        fi
        missing=${#missing_tracks[@]}
        for t in "${missing_tracks[@]}"; do
            log_warn "$T_TRACK_MISSING ${W}${t}${NC}"; MISSING_LIST+="
$t"
        done
        if ((${#TRACKS[@]} == 0)); then
            log_warn "$T_CUE_EMPTY"
        else
            log_info "$T_FMT_CUE ${W}${#TRACKS[@]}${NC}"
            ((missing == 0)) && log_ok "$T_TRACKS_OK"
        fi
    else
        COPY_LIST+=("$REAL_PATH")
        log_info "$T_FMT_BIN"
    fi
    TOTAL=$(du -cb "${COPY_LIST[@]}" 2>/dev/null | tail -n 1 | cut -f1)
    n_bin=$(( ${#COPY_LIST[@]} - (${#CUE_SRC} > 0 ? 1 : 0) ))
    if [ -n "$CUE_SRC" ]; then files_s="1 .cue + ${n_bin} .bin"; else files_s="1 .bin"; fi
else
    log_info "$T_FMT_ISO"
    LOOP_DEV=$(udisksctl loop-setup -f "$REAL_PATH" --no-user-interaction 2>/dev/null | grep -o '/dev/loop[0-9]*')
    [ -n "$LOOP_DEV" ] || fail "$T_LOOP_ERR"
    MOUNT_INFO=$(udisksctl mount -b "$LOOP_DEV" --no-user-interaction 2>/dev/null)
    ISO_MOUNT=$(sed -n 's/^Mounted .* at \(.*\)$/\1/p' <<<"$MOUNT_INFO")
    [ -d "$ISO_MOUNT" ] || ISO_MOUNT=${ISO_MOUNT%.}
    [ -d "$ISO_MOUNT" ] || fail "$T_MOUNT_ERR"
    log_ok "$T_MOUNTED ${DIM}${ISO_MOUNT}${NC}"
    TOTAL=$(du -sb "$ISO_MOUNT" 2>/dev/null | cut -f1)
    files_s="ISO"
fi
TOTAL=${TOTAL:-0}
hdr_set "$ROW_FILES" "${PB}${T_FILES}${NC} ${files_s}  ·  $(numfmt --to=iec-i --suffix=B "$TOTAL" 2>/dev/null)"
need_space "$DEST" "$TOTAL" || fail "$T_NO_SPACE
$DEST"

# ---------------- STAGE 2: transfer ----------------
begin_stage 2 "$TOTAL" rsync
if [ -n "$ISO_MOUNT" ]; then
    LC_NUMERIC=C rsync -rlt --chmod=Du+rwx,Fu+rw --info=name1,progress2 "$ISO_MOUNT/" "$DEST/" 2>&1 | stream_rsync
    rc=${PIPESTATUS[0]}
    sync
    udisksctl unmount -b "$LOOP_DEV" --no-user-interaction &>/dev/null
    udisksctl loop-delete -b "$LOOP_DEV" --no-user-interaction &>/dev/null
    LOOP_DEV=""
else
    LC_NUMERIC=C rsync -t --chmod=Fu+rw --info=name1,progress2 -- "${COPY_LIST[@]}" "$DEST/" 2>&1 | stream_rsync
    rc=${PIPESTATUS[0]}
    sync
fi
[ "$rc" -eq 0 ] || fail "$T_COPY_ERR $rc)"
printf '%s|100|—|0:00:00\n' "$TOTAL" > "$PROG_FILE"
log_ok "$T_COPIED"
sleep 0.4

# ---------------- STAGE 3: .cue check ----------------
begin_stage 3
if [ -n "$CUE_SRC" ]; then
    fix_cue "$DEST/$(basename "$CUE_SRC")"
else
    log_info "$T_CUE_SKIP"
fi
sleep 0.3

# ---------------- STAGE 4: finalisation ----------------
begin_stage 4
chmod -R 777 "$DEST" 2>/dev/null          # as in v1.3: the whole games folder
sync
log_ok "$T_PERMS"
set_state 4 "${T_STAGES[4]}" 0 done
sleep 0.6

finish_screen

echo -e "\n${GREY}====================================================${NC}"
echo -e "${PG}${BOLD}${T_SUCCESS}${NC}"
printf '%s%s %02d:%02d%s\n' "$DIM" "$T_TIME" $((SECONDS / 60)) $((SECONDS % 60)) "$NC"
echo -e "${GREY}====================================================${NC}"
celebrate
[ -n "$MISSING_LIST" ] && kdialog --title "DuckStation Manager" --sorry "${T_MISSING_WARN}${MISSING_LIST}" 2>/dev/null &

for i in {3..1}; do printf "\r${PY}${T_AUTOCLOSE}${NC}" "$i"; sleep 1; done
cleanup
if [ -n "$KONSOLE_VERSION" ]; then
    kill -9 $PPID 2>/dev/null
fi
exit 0
