#!/usr/bin/env python3
"""Renders Gruv TUI mockups on an exact character cell grid via headless Chromium.

Every cell is 8.4px wide (JetBrains Mono 14px advance) by 22px tall, matching a real
terminal grid. Every text run is placed at an exact integer-cell pixel offset.
"""
import json
import os
import subprocess
from html import escape

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DESIGN_DIR = os.path.join(ROOT, "design")
OUT_DIR = os.path.join(DESIGN_DIR, "mockups")
TMP_DIR = "/tmp/gruv-mockups"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(TMP_DIR, exist_ok=True)

with open(os.path.join(DESIGN_DIR, "palette.json")) as f:
    PAL = json.load(f)

UI = PAL["ui"]
SY = PAL["syntax"]
DF = PAL["diff"]
DG = PAL["diagnostic"]

CW = 8.4
RH = 22.0
FONT_REG = "/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-Regular.ttf"
FONT_BOLD = "/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-Bold.ttf"
FONT_ITAL = "/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-Italic.ttf"
FONT_BI = "/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-BoldItalic.ttf"


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgb_hex(rgb):
    return "#%02x%02x%02x" % tuple(max(0, min(255, int(round(v)))) for v in rgb)


def srgb_to_lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def lin_to_srgb(c):
    v = 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055
    return 255.0 * v


def blend(fg_hex, bg_hex, t):
    """Blend fg toward bg in linear RGB by factor t."""
    a = [srgb_to_lin(v) for v in hex_rgb(fg_hex)]
    b = [srgb_to_lin(v) for v in hex_rgb(bg_hex)]
    return rgb_hex([lin_to_srgb(a[i] * (1 - t) + b[i] * t) for i in range(3)])


class Cell:
    __slots__ = ("ch", "fg", "bg", "bold", "italic", "uline", "wavy")

    def __init__(self, bg):
        self.ch = " "
        self.fg = UI["fg"]
        self.bg = bg
        self.bold = False
        self.italic = False
        self.uline = None
        self.wavy = None

    def reset(self, bg):
        self.ch = " "
        self.fg = UI["fg"]
        self.bg = bg
        self.bold = False
        self.italic = False
        self.uline = None
        self.wavy = None

    def key(self):
        return (self.fg, self.bg, self.bold, self.italic, self.uline, self.wavy)


class Grid:
    def __init__(self, cols, rows, bg=UI["bg_base"]):
        self.cols = cols
        self.rows = rows
        self.cells = [[Cell(bg) for _ in range(cols)] for _ in range(rows)]

    def rect(self, r0, c0, w, h, bg):
        for r in range(max(0, r0), min(self.rows, r0 + h)):
            for c in range(max(0, c0), min(self.cols, c0 + w)):
                self.cells[r][c].bg = bg

    def clear_rect(self, r0, c0, w, h, bg):
        for r in range(max(0, r0), min(self.rows, r0 + h)):
            for c in range(max(0, c0), min(self.cols, c0 + w)):
                self.cells[r][c].reset(bg)

    def put(self, r, c, s, fg=UI["fg"], bg=None, bold=False, italic=False, uline=None, wavy=None):
        for i, ch in enumerate(s):
            cc = c + i
            if 0 <= r < self.rows and 0 <= cc < self.cols:
                cell = self.cells[r][cc]
                cell.ch = ch
                if fg is not None:
                    cell.fg = fg
                if bg is not None:
                    cell.bg = bg
                cell.bold = bold
                cell.italic = italic
                cell.uline = uline
                cell.wavy = wavy
        return c + len(s)

    def blend(self, r0, c0, w, h, t, target=UI["bg_base"]):
        for r in range(max(0, r0), min(self.rows, r0 + h)):
            for c in range(max(0, c0), min(self.cols, c0 + w)):
                cell = self.cells[r][c]
                cell.fg = blend(cell.fg, target, t)
                cell.bg = blend(cell.bg, target, t * 0.35)
                if cell.uline:
                    cell.uline = blend(cell.uline, target, t)
                if cell.wavy:
                    cell.wavy = blend(cell.wavy, target, t)

    def hline(self, r, c0, w, ch="─", fg=UI["border"], bg=None):
        self.put(r, c0, ch * w, fg=fg, bg=bg)

    def vline(self, c, r0, h, ch="│", fg=UI["border"], bg=None):
        for r in range(r0, r0 + h):
            self.put(r, c, ch, fg=fg, bg=bg)

    def rounded_box(self, r, c, w, h, fg_border=UI["border_bright"], bg=UI["bg_lens"], shadow=True):
        if shadow:
            for rr in range(r + 1, r + h + 1):
                cc = c + w
                if 0 <= rr < self.rows and 0 <= cc < self.cols:
                    self.cells[rr][cc].reset(UI["bg_shadow"])
            for cc in range(c + 2, c + w + 1):
                rr = r + h
                if 0 <= rr < self.rows and 0 <= cc < self.cols:
                    self.cells[rr][cc].reset(UI["bg_shadow"])
        self.clear_rect(r, c, w, h, bg)
        for cc in range(c + 1, c + w - 1):
            self.put(r, cc, "─", fg=fg_border, bg=bg)
            self.put(r + h - 1, cc, "─", fg=fg_border, bg=bg)
        for rr in range(r + 1, r + h - 1):
            self.put(rr, c, "│", fg=fg_border, bg=bg)
            self.put(rr, c + w - 1, "│", fg=fg_border, bg=bg)
        self.put(r, c, "╭", fg=fg_border, bg=bg)
        self.put(r, c + w - 1, "╮", fg=fg_border, bg=bg)
        self.put(r + h - 1, c, "╰", fg=fg_border, bg=bg)
        self.put(r + h - 1, c + w - 1, "╯", fg=fg_border, bg=bg)

    def braille_bezier(self, p0, p1, p2, p3, fg):
        """Rasterize cubic bezier (in px) into braille cells; only overwrites space or hairline."""
        masks = {}

        def set_px(px, py):
            col = int(px // CW)
            row = int(py // RH)
            if not (0 <= col < self.cols and 0 <= row < self.rows):
                return
            lx = px - col * CW
            ly = py - row * RH
            dx = 0 if lx < CW / 2 else 1
            dy = min(3, int(ly // (RH / 4)))
            bit = {(0, 0): 0x01, (0, 1): 0x02, (0, 2): 0x04,
                   (1, 0): 0x08, (1, 1): 0x10, (1, 2): 0x20,
                   (0, 3): 0x40, (1, 3): 0x80}[(dx, dy)]
            masks[(row, col)] = masks.get((row, col), 0) | bit

        for i in range(1601):
            t = i / 1600
            mt = 1 - t
            x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
            y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
            set_px(x, y)

        for (row, col), m in masks.items():
            existing = self.cells[row][col].ch
            if existing not in (" ", "│"):
                continue
            self.put(row, col, chr(0x2800 + m), fg=fg)

    def to_html(self, title):
        parts = []
        for r in range(self.rows):
            runs = []
            c = 0
            while c < self.cols:
                cell = self.cells[r][c]
                k = cell.key()
                start = c
                buf = [cell.ch]
                c += 1
                while c < self.cols and self.cells[r][c].key() == k:
                    buf.append(self.cells[r][c].ch)
                    c += 1
                n = c - start
                css = [
                    f"left:{start * CW:.2f}px",
                    f"width:{n * CW + 0.06:.2f}px",
                    f"top:{r * RH:.2f}px",
                    f"height:{RH:.2f}px",
                    f"line-height:{RH:.2f}px",
                    f"color:{cell.fg}",
                    f"background:{cell.bg}",
                ]
                if cell.bold:
                    css.append("font-weight:700")
                if cell.italic:
                    css.append("font-style:italic")
                if cell.wavy:
                    css.append(f"text-decoration:underline wavy {cell.wavy}")
                    css.append("text-decoration-thickness:1.6px")
                    css.append("text-underline-offset:5px")
                elif cell.uline:
                    css.append(f"text-decoration:underline {cell.uline}")
                    css.append("text-decoration-thickness:1.4px")
                    css.append("text-underline-offset:4px")
                runs.append(f'<span class="run" style="{";".join(css)}">{escape("".join(buf))}</span>')
            parts.append(f'<div class="row">{"".join(runs)}</div>')

        return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
@font-face {{ font-family: 'JBM'; src: url('file://{FONT_REG}'); font-weight: 400; font-style: normal; }}
@font-face {{ font-family: 'JBM'; src: url('file://{FONT_BOLD}'); font-weight: 700; font-style: normal; }}
@font-face {{ font-family: 'JBM'; src: url('file://{FONT_ITAL}'); font-weight: 400; font-style: italic; }}
@font-face {{ font-family: 'JBM'; src: url('file://{FONT_BI}'); font-weight: 700; font-style: italic; }}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
html, body {{ width: {self.cols * CW}px; background: #0d0b09; overflow: hidden; }}
.bezel {{
  height: 34px; background: #0e0c0a; border-bottom: 1px solid #211c17;
  display: flex; align-items: center; justify-content: space-between;
  padding: 0 14px; font-family: 'DejaVu Sans', sans-serif; font-size: 11.5px; color: #7d7164;
}}
.dots {{ display: flex; gap: 7px; }}
.dot {{ width: 10px; height: 10px; border-radius: 50%; background: #2d2620; }}
.screen {{
  position: relative; width: {self.cols * CW}px; height: {self.rows * RH}px;
  background: {UI['bg_base']};
}}
.row {{ position: relative; height: {RH}px; width: {self.cols * CW}px; }}
.run {{
  position: absolute; display: inline-block; overflow: hidden;
  font-family: 'JBM', monospace; font-size: 14px; font-weight: 400; font-style: normal;
  letter-spacing: 0; white-space: pre; text-align: left;
}}
</style></head><body>
<div class="bezel">
  <div class="dots"><div class="dot"></div><div class="dot"></div><div class="dot"></div></div>
  <div>{escape(title)}</div>
  <div style="color:#564c42">164 × 44</div>
</div>
<div class="screen">
{''.join(parts)}
</div>
</body></html>"""


# ---------------------------------------------------------------------------
# Lightweight Blood syntax painter (approximates Gruv's pkg/syntax tone map)
# ---------------------------------------------------------------------------
KEYWORDS = {
    "pub", "priv", "fn", "let", "struct", "enum", "namespace", "needs", "fails",
    "provide", "defer", "mut", "move", "linear", "trait", "impl", "with", "use",
}
CONTROL = {"if", "else", "for", "in", "while", "match", "return", "fail", "loop", "break", "continue", "catch", "try"}
BUILTIN_TYPES = {"u8", "u16", "u32", "u64", "i64", "usize", "bool", "str", "Self", "Option", "Some", "None", "Result", "Ok", "Err", "Vec", "Map", "Set", "Ordering", "Copy", "Eq", "Show", "Hash", "Default", "IoError", "Document", "Token", "Node", "Target", "Unit", "Span"}
MODULES = {"std", "ui", "tui", "gruv", "syntax", "terminal", "tree_sitter"}


def paint_code(g: Grid, r: int, start_col: int, line: str):
    """Write syntax-colored text at (r, start_col) preserving existing cell bg."""
    i = 0
    n = len(line)
    comment_at = line.find("//")
    while i < n:
        if comment_at != -1 and i == comment_at:
            g.put(r, start_col + i, line[i:], fg=SY["comment"], italic=True)
            return
        ch = line[i]
        if ch.isspace():
            i += 1
            continue
        if ch == '"':
            j = i + 1
            while j < n and line[j] != '"':
                j += 2 if line[j] == "\\" else 1
            j = min(n, j + 1)
            g.put(r, start_col + i, line[i:j], fg=SY["string"])
            i = j
            continue
        if ch == "@" and i + 1 < n and line[i + 1].isalpha():
            j = i + 1
            while j < n and (line[j].isalnum() or line[j] == "_"):
                j += 1
            g.put(r, start_col + i, line[i:j], fg=SY["attribute"])
            i = j
            continue
        if ch.isdigit():
            j = i
            while j < n and (line[j].isalnum() or line[j] in "_x."):
                j += 1
            g.put(r, start_col + i, line[i:j], fg=SY["number"])
            i = j
            continue
        if ch.isalpha() or ch == "_":
            j = i
            while j < n and (line[j].isalnum() or line[j] == "_"):
                j += 1
            word = line[i:j]
            rest = line[j:].lstrip()
            after_colon = line[:i].rstrip().endswith((":", "->"))
            if word in CONTROL:
                fg, bold = SY["control"], True
            elif word in KEYWORDS:
                fg, bold = SY["keyword"], False
            elif word in BUILTIN_TYPES or word[0].isupper():
                fg, bold = SY["type"], False
            elif word in MODULES and rest.startswith("."):
                fg, bold = SY["namespace"], False
            elif rest.startswith("("):
                fg, bold = SY["function"], False
            elif after_colon:
                fg, bold = SY["type"], False
            else:
                prev = line[:i].rstrip()
                if prev.endswith(".") and not prev.endswith(".."):
                    fg, bold = SY["field"], False
                else:
                    fg, bold = SY["variable"], False
            g.put(r, start_col + i, word, fg=fg, bold=bold)
            i = j
            continue
        fg = SY["punctuation"] if ch in "(){}[],:;" else SY["operator"]
        g.put(r, start_col + i, ch, fg=fg)
        i += 1


SEL_LINES = [
    "namespace gruv.selection",
    "",
    "pub struct Span {",
    "    pub start: u64 = 0",
    "    pub end: u64 = 0",
    "}",
    "",
    "@derive(Copy, Eq)",
    "pub enum Unit {",
    "    Token, Expr, Call, Statement, Block, Item,",
    "}",
    "",
    "pub struct Target {",
    "    pub span: Span,",
    "    pub unit: Unit = .Token,",
    "}",
    "",
    "/// Climb one structural level from the current target.",
    "pub fn widen(tree: [Node], sel: Target) -> Target {",
    "    let current = sel.span",
    "    let next = parent_of(tree, current)",
    "    let unit = classify(tree, next)",
    "    Target { span: next, unit: unit }",
    "}",
    "",
    "pub fn narrow(history: [Target], depth: u64) -> Target {",
    "    let fallback = history[0]",
    "    let prev = history.len() - depth",
    "    if prev > 0 { history[prev - 1] } else { fallback }",
    "}",
    "",
    "fn classify(tree: [Node], span: Span) -> Unit {",
    "    let depth = tree.len()",
    "    .Expr",
    "}",
]
BASE_LN = 14
SIDEBAR_W = 26
CODE_X = SIDEBAR_W

APP_LINES = [
    "namespace gruv.app",
    "",
    "use gruv.session",
    "",
    "pub struct App {",
    "    pub session: Session,",
    "    pub columns: Vec<Column>,",
    "}",
    "",
    "pub fn start(opts: AppOptions) -> App {",
    "    let opened = Session.open(opts.session)",
    "    let session = opened ?? Session.empty()",
    "    App {",
    "        session: session,",
    "        columns: [Column.new(session.path())],",
    "    }",
    "}",
    "",
    "pub fn reopen_last(mut app: App) -> bool {",
    "    let path = app.session.last_closed_path()",
    "    match Session.open(path) {",
    "        .Ok(next) => {",
    "            app.session = next",
    "            true",
    "        },",
    "        .Err(_) => false,",
    "    }",
    "}",
]

SESS_LINES = [
    "namespace gruv.session",
    "",
    "pub struct Session {",
    "    pub path: str,",
    "    pub rev: u64 = 0,",
    "    pub dirty: bool = false,",
    "}",
    "",
    "pub struct OpenOptions {",
    "    pub recover: bool = true,",
    "    pub readonly: bool = false,",
    "}",
    "",
    "impl Session {",
    "    pub fn open(opts: OpenOptions) -> Result<Session, IoError> {",
    "        let text = std.sys.Fs.read_text(opts.path())?",
    "        let doc = Document.new(text, .Default)",
    "        .Ok(Session {",
    "            path: opts.path().clone(),",
    "            rev: doc.rev(),",
    "            dirty: false,",
    "        })",
    "    }",
    "}",
]

SESS_FULL = SESS_LINES + [
    "",
    "    pub fn save(mut self: Self) needs { std.sys.Fs } {",
    "        std.sys.write_text(self.path, self.doc_text())?",
    "        self.dirty = false",
    "    }",
    "",
    "    pub fn close(self: Self) -> str {",
    "        self.path",
    "    }",
    "}",
    "",
    "pub fn reopen_last(dir: str) -> Option<Session> {",
    "    .None",
    "}",
]


def draw_spine_line(g: Grid, r: int, ln, is_cur=False, rail="│", rail_fg=UI["border_scope"], pip=None, origin_c=0, bg=None):
    num_fg = UI["ln_active"] if is_cur else UI["ln"]
    if ln is not None:
        s = str(ln).rjust(3)
        g.put(r, origin_c + 4, s, fg=num_fg, bg=bg, bold=is_cur)
    if pip:
        ch, pfg = pip
        g.put(r, origin_c + 3, ch, fg=pfg, bg=bg)
    if rail:
        g.put(r, origin_c + 7, rail, fg=rail_fg, bg=bg)


def draw_sidebar(g: Grid, active_focus=False):
    sb_bg = "#14110E"
    g.clear_rect(0, 0, SIDEBAR_W, g.rows, sb_bg)
    g.vline(SIDEBAR_W - 1, 0, g.rows - 1, "│", fg="#2E2720", bg=sb_bg)
    g.put(0, 2, "files", fg=UI["fg_dim"], bg=sb_bg, bold=True)
    hdr_fg = UI["fg"] if active_focus else UI["fg_muted"]
    g.put(1, 2, "EXPLORER", fg=hdr_fg, bg=sb_bg, bold=True)
    g.put(1, SIDEBAR_W - 7, "alt+e", fg=UI["accent"] if active_focus else UI["fg_dim"], bg=sb_bg)

    rows_spec = [
        (0, "dir_open", "gruv", ""),
        (1, "dir_open", "src", ""),
        (2, "file", "app.blood", ""),
        (2, "file", "palette.blood", ""),
        (2, "active", "selection.blood", "M"),
        (2, "file", "widen.blood", ""),
        (1, "dir_closed", "tests", ""),
        (0, "dir_open", "design", ""),
        (1, "file", "palette.json", ""),
        (1, "file", "01-calm.png", ""),
        (0, "dir_closed", "tools", ""),
        (0, "file", "DESIGN.md", ""),
        (0, "file", "package.blood", ""),
    ]
    sb_focus_bg = "#2A2119"
    for idx, (indent, kind, name, badge) in enumerate(rows_spec):
        r = 2 + idx
        if kind == "active":
            bg = sb_focus_bg if active_focus else "#231D17"
            g.rect(r, 0, SIDEBAR_W - 1, 1, bg)
            g.put(r, 0, "▎", fg=UI["accent"], bg=bg)
            c0 = 2 + indent * 2
            c = g.put(r, c0, name, fg=UI["fg"], bg=bg, bold=True)
            if badge:
                g.put(r, SIDEBAR_W - 4, badge, fg="#EDB55E", bg=bg)
        elif kind == "dir_open":
            c0 = 1 + indent * 2
            c = g.put(r, c0, "▾ ", fg=UI["accent_soft"], bg=sb_bg)
            g.put(r, c, name, fg=UI["fg"], bg=sb_bg, bold=True)
        elif kind == "dir_closed":
            c0 = 1 + indent * 2
            c = g.put(r, c0, "▸ ", fg=UI["fg_dim"], bg=sb_bg)
            g.put(r, c, name, fg=UI["fg_muted"], bg=sb_bg)
        else:
            c0 = 4 + indent * 2
            ext = name.split(".")[-1]
            dot_fg = SY["keyword"] if ext == "blood" else SY["string"] if ext in ("json", "md") else UI["fg_dim"]
            g.put(r, c0, "· ", fg=dot_fg, bg=sb_bg)
            g.put(r, c0 + 2, name, fg="#B5A794", bg=sb_bg)

    ftr_r = g.rows - 2
    g.put(ftr_r, 2, "1 open · 13 files", fg=UI["fg_dim"], bg=sb_bg)


def trail_bar(g: Grid, active_label: str, others: list, dirty=False, right_note="git: main", preview=None, sb_w=0):
    g.clear_rect(0, sb_w, g.cols - sb_w, 1, UI["bg_base"])
    if sb_w > 0: g.put(0, sb_w, "│", fg="#2E2720", bg="#14110E")
    c = g.put(0, sb_w + 2, "gruv", fg=UI["accent"], bold=True)
    c = g.put(0, c, "  ›  ", fg=UI["fg_faint"])
    if active_label:
        pill_bg = "#26201A"
        label = ("● " if dirty else "") + active_label
        g.clear_rect(0, c, len(label) + 3, 1, pill_bg)
        c = g.put(0, c, "▎", fg=UI["accent"], bg=pill_bg)
        c = g.put(0, c + 1, label, fg=UI["fg"], bg=pill_bg, bold=True)
        c += 1
    for o in others:
        c = g.put(0, c + 3, o, fg=UI["fg_dim"])
    if preview:
        c = g.put(0, c + 3, preview, fg="#D8A36A", italic=True)
    if right_note:
        rw = len(right_note)
        assert c + 3 < g.cols - rw - 2, f"trail bar overlap: {c} vs {g.cols - rw}"
        g.put(0, g.cols - rw - 3, right_note, fg=blend("#9AD089", UI["bg_base"], 0.25))


def ribbon(g: Grid, left_scope, center_items, right_items):
    r = g.rows - 1
    bg = UI["bg_ribbon"]
    g.clear_rect(r, 0, g.cols, 1, bg)
    c = g.put(r, 2, left_scope[0], fg=UI["fg_muted"], bg=bg)
    for part in left_scope[1:]:
        c = g.put(r, c, part, fg=UI["accent_soft"], bg=bg, bold=True)
    left_end = c

    rw = sum(len(t) for t, _ in right_items)
    rc = g.cols - rw - 3
    assert rc - 3 > left_end + 4, f"ribbon too crowded: left_end={left_end}, rc={rc}"

    cc = max(left_end + 4, 34)
    for text, fg, bold, bgc in center_items:
        w = len(text)
        assert cc + w < rc - 2, f"center overflow at {text!r}: {cc + w} >= {rc}"
        if bgc:
            g.rect(r, cc, w, 1, bgc)
        g.put(r, cc, text, fg=fg, bg=bgc if bgc else bg, bold=bold)
        cc += w
    for text, fg in right_items:
        rc = g.put(r, rc, text, fg=fg, bg=bg)


def render(name: str, g: Grid, title: str):
    html_path = os.path.join(TMP_DIR, name + ".html")
    png_path = os.path.join(OUT_DIR, name + ".png")
    with open(html_path, "w") as f:
        f.write(g.to_html(title))
    cmd = [
        "chromium", "--headless", "--no-sandbox", "--disable-gpu",
        "--hide-scrollbars", "--force-device-scale-factor=2",
        "--virtual-time-budget=2500",
        f"--window-size={int(g.cols * CW)},{int(g.rows * RH) + 34}",
        f"--screenshot={png_path}",
        "file://" + html_path,
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("wrote", png_path)


def mockup_calm():
    g = Grid(164, 44)
    start_row = 2
    cur_idx = 20
    cur_row = start_row + cur_idx
    g.rect(cur_row, SIDEBAR_W, 164 - SIDEBAR_W, 1, UI["bg_cursor_line"])
    draw_sidebar(g, active_focus=False)

    for idx, line in enumerate(SEL_LINES):
        r = start_row + idx
        ln = BASE_LN + idx
        is_cur = (r == cur_row)
        rail, rail_fg = None, UI["border_scope"]
        if 18 <= idx <= 23:
            rail = "│"
            if idx == 18:
                rail_fg = "#7A6148"
            if is_cur:
                rail, rail_fg = "├", "#E8B478"
        pip = None
        if idx in (12, 13, 14, 15):
            pip = ("▎", DF["add_fg"])
        elif idx in (19, 20, 21):
            pip = ("▎", DF["change_fg"])
        draw_spine_line(g, r, ln, is_cur=is_cur, rail=rail, rail_fg=rail_fg, pip=pip, origin_c=CODE_X, bg=UI["bg_cursor_line"] if is_cur else None)
        paint_code(g, r, CODE_X + 10, line)

    target_line = SEL_LINES[cur_idx]
    cpos = target_line.index("parent_of")
    g.put(cur_row, CODE_X + 10 + cpos, "p", fg=UI["accent_fg"], bg=UI["accent"], bold=True)
    sig_hint = "fn parent_of(tree: [Node], span: Span) -> Span"
    g.put(cur_row, CODE_X + 10 + len(target_line) + 4, sig_hint, fg="#8C7B66", italic=True)

    diag_idx = 32
    dr = start_row + diag_idx
    dline = SEL_LINES[diag_idx]
    dc = dline.index("depth")
    g.put(dr, CODE_X + 10 + dc, "depth", fg=SY["variable"], wavy=DG["warning"])
    g.put(dr, CODE_X + 10 + len(dline) + 3, "▪", fg=DG["warning"])
    g.put(dr, CODE_X + 10 + len(dline) + 5, "unused local 'depth'", fg="#C9A25B", italic=True)

    trail_bar(g, "selection.blood", ["span.blood", "syntax.blood", "+2"], dirty=True, right_note="git: main", sb_w=SIDEBAR_W)
    ribbon(
        g,
        ["src/selection.blood", " › widen"],
        [
            ("alt+w", UI["fg"], True, None), (" widen    ", UI["fg_dim"], False, None),
            ("alt+enter", UI["fg"], True, None), (" open column    ", UI["fg_dim"], False, None),
            ("ctrl+space", UI["fg"], True, None), (" lens    ", UI["fg_dim"], False, None),
            ("alt+e", UI["fg"], True, None), (" files", UI["fg_dim"], False, None),
        ],
        [("● lsp", "#9AD089"), ("   34:19   ", UI["fg_dim"]), ("2sp", "#73685C")],
    )
    render("01-calm", g, "gruv — src/selection.blood")


def mockup_widen():
    g = Grid(164, 44)
    start_row = 2
    cur_idx = 20
    cur_row = start_row + cur_idx
    line = SEL_LINES[cur_idx]

    g.rect(cur_row, SIDEBAR_W, 164 - SIDEBAR_W, 1, UI["bg_cursor_line"])
    draw_sidebar(g, active_focus=False)
    for idx, l in enumerate(SEL_LINES):
        r = start_row + idx
        ln = BASE_LN + idx
        in_scope = 18 <= idx <= 23
        rail, rail_fg = ("│", UI["border_scope"]) if in_scope else (None, UI["border_scope"])
        draw_spine_line(g, r, ln, is_cur=(r == cur_row), rail=rail, rail_fg=rail_fg, origin_c=CODE_X, bg=UI["bg_cursor_line"] if r == cur_row else None)

    t0 = line.index("parent_of")
    t1 = len(line)
    sel_bg = UI["bg_selection"]
    g.rect(cur_row, CODE_X + 10 + t0, t1 - t0, 1, sel_bg)
    for idx, l in enumerate(SEL_LINES):
        paint_code(g, start_row + idx, CODE_X + 10, l)

    g.put(cur_row, CODE_X + 10 + t0 - 1, "▐", fg=UI["accent"], bg=sel_bg)
    for cc in range(CODE_X + 10 + t0, CODE_X + 10 + t1):
        g.cells[cur_row][cc].uline = UI["accent_soft"]

    # Ghost next-target bracket in the 2-col gap (cols 8, 9)
    ghost_fg = UI["next_target_hint"]
    g.put(cur_row, CODE_X + 8, "╭", fg=ghost_fg, bold=True)
    g.put(cur_row, CODE_X + 9, "┄", fg=ghost_fg, bold=True)

    tag = "target: call expr    ·    next (w): statement    ·    then: block"
    g.put(cur_row, CODE_X + 10 + len(line) + 5, tag, fg="#D8A36A", bg=UI["bg_cursor_line"], italic=True)

    trail_bar(g, "selection.blood", ["span.blood", "syntax.blood", "+2"], dirty=True, right_note="ALT · thumb layer", sb_w=SIDEBAR_W)

    r = g.rows - 1
    bg = UI["bg_ribbon"]
    g.clear_rect(r, 0, g.cols, 1, bg)
    x = g.put(r, 2, " ALT ", fg=UI["accent_fg"], bg=UI["accent"], bold=True)
    g.put(r, x + 1, "held", fg=UI["fg_muted"], bg=bg)

    items = [
        ("w", "wider"), ("W", "narrow"), ("h l", "sibling"), ("j k", "stmt"), ("|", ""),
        ("c", "change"), ("d", "cut"), ("y", "yank"), ("o", "wrap"), ("|", ""),
        ("n", "next"), ("r", "rename"),
    ]
    cc = 15
    for k, label in items:
        if k == "|":
            cc = g.put(r, cc, "│", fg="#6B5B4A", bg=bg) + 2
            continue
        kfg = UI["accent"] if k == "c" else UI["fg"]
        kw = len(k) + 2
        g.rect(r, cc, kw, 1, UI["bg_hover"])
        g.put(r, cc + 1, k, fg=kfg, bg=UI["bg_hover"], bold=True)
        cc += kw + 1
        cc = g.put(r, cc, label, fg=UI["fg"] if k == "c" else UI["fg_muted"], bg=bg) + 2

    right_s = "call expr   34:23"
    assert cc + 4 < g.cols - len(right_s), f"thumb verbs overlap right status: {cc}"
    g.put(r, g.cols - len(right_s) - 3, right_s, fg="#EDB55E", bg=bg)

    render("02-widen", g, "gruv — Thumb Layer (Alt held) · structural selection")


def mockup_columns():
    g = Grid(164, 44)
    colA_w = 82
    colB_x = 84
    startA = 2
    startB = 4
    curB_idx = 14
    curB_row = startB + curB_idx

    # Column headers (aligned at row 1)
    hdrA_bg = "#1D1915"
    g.clear_rect(1, 0, colA_w, 1, hdrA_bg)
    g.put(1, 2, "app.blood", fg=UI["fg_muted"], bg=hdrA_bg)
    g.put(1, 13, " › start", fg="#B08B56", bg=hdrA_bg)
    g.put(1, colA_w - 14, "source column", fg="#8C7E6E", bg=hdrA_bg, italic=True)

    hdrB_bg = UI["bg_elevated"]
    g.clear_rect(1, colB_x, 80, 1, hdrB_bg)
    c = g.put(1, colB_x + 1, "▎", fg=UI["accent"], bg=hdrB_bg)
    c = g.put(1, c + 1, "session.blood", fg=UI["fg"], bg=hdrB_bg, bold=True)
    c = g.put(1, c, "  ›  open", fg=SY["function"], bg=hdrB_bg)
    g.put(1, c + 2, "●", fg=DF["change_fg"], bg=hdrB_bg)
    right_hdr = "Alt+Enter full · Alt+q fold"
    g.put(1, colB_x + 78 - len(right_hdr), right_hdr, fg=UI["fg_dim"], bg=hdrB_bg)

    # Column A code
    src_idx = 10
    src_row = startA + src_idx
    src_line = APP_LINES[src_idx]
    sym_off = src_line.index("Session.open")
    sym_len = len("Session.open")
    sym_bg = "#3B2C1F"

    g.rect(src_row, 0, colA_w, 1, "#1C1814")
    for i, line in enumerate(APP_LINES):
        r = startA + i
        ln = 5 + i
        rail = "│" if 9 <= i <= 16 else None
        draw_spine_line(g, r, ln, is_cur=(i == src_idx), rail=rail, rail_fg="#5E4E3C" if i != src_idx else "#9A7650", bg="#1C1814" if i == src_idx else None)
        paint_code(g, r, 10, line)

    g.rect(src_row, 10 + sym_off, sym_len, 1, sym_bg)
    paint_code(g, src_row, 10, src_line)
    for cc in range(10 + sym_off, 10 + sym_off + sym_len):
        g.cells[src_row][cc].bg = sym_bg

    # Column divider hairline
    g.vline(83, 2, 41, "│", fg="#3A3128")

    # Column B code
    g.rect(curB_row, colB_x, 80, 1, UI["bg_cursor_line"])
    for i, line in enumerate(SESS_LINES):
        r = startB + i
        ln = i + 1
        is_cur = (i == curB_idx)
        rail, rail_fg = None, UI["border_scope"]
        if 13 <= i <= 22:
            rail = "│"
            if is_cur:
                rail, rail_fg = "├", UI["accent"]
        pip = ("▎", DF["add_fg"]) if i in (9, 10) else None
        draw_spine_line(g, r, ln, is_cur=is_cur, rail=rail, rail_fg=rail_fg, pip=pip, origin_c=colB_x, bg=UI["bg_cursor_line"] if is_cur else None)
        paint_code(g, r, colB_x + 10, line)

    bline = SESS_LINES[curB_idx]
    bpos = bline.index("open(opts")
    g.put(curB_row, colB_x + 10 + bpos, "o", fg=UI["accent_fg"], bg=UI["accent"], bold=True)

    # Trail bar: chips mirror visual columns left-to-right (B focused)
    g.clear_rect(0, 0, 164, 1, UI["bg_base"])
    c = g.put(0, 2, "gruv", fg=UI["accent"], bold=True)
    c = g.put(0, c, "  ›  ", fg=UI["fg_faint"])
    c = g.put(0, c + 1, "app.blood", fg=UI["fg_dim"])
    c = g.put(0, c + 3, "›", fg=UI["fg_faint"])
    g.clear_rect(0, c + 2, 17, 1, "#26201A")
    g.put(0, c + 2, "▎", fg=UI["accent"], bg="#26201A")
    cc2 = g.put(0, c + 4, "session.blood", fg=UI["fg"], bg="#26201A", bold=True)
    g.put(0, cc2 + 1, "●", fg=DF["change_fg"], bg="#26201A")
    g.put(0, 147, "2 columns", fg=UI["fg_dim"])

    # Dim unfocused column A gently, then re-emphasize origin symbol pill
    g.blend(1, 0, colA_w, 42, 0.20)
    for cc in range(10 + sym_off, 10 + sym_off + sym_len):
        cell = g.cells[src_row][cc]
        cell.bg = sym_bg
        cell.fg = blend(cell.fg, UI["fg"], 0.45)

    # Braille tether: starts at right edge of the origin symbol pill, passes behind
    # trailing code cells (skips non-space glyphs), arcs through blank right margin of A
    # and rises up the gutter corridor to Column B's header left edge.
    x0 = (10 + sym_off + sym_len) * CW
    y0 = (src_row + 0.5) * RH
    corridor_x = (colB_x + 0.5) * CW
    x1 = (colB_x + 0.95) * CW
    y1 = 1.5 * RH
    g.braille_bezier((x0, y0), (x0 + 130, y0 - 6), (corridor_x - 16, y0 - 24), (corridor_x, 7.5 * RH), "#E87B56")
    g.braille_bezier((corridor_x, 7.5 * RH), (corridor_x, 6.0 * RH), (corridor_x, 2.6 * RH), (x1, y1), "#FF6B45")

    ribbon(
        g,
        ["session.blood", " › open"],
        [
            ("esc / alt+q", UI["fg"], True, None), (" fold column    ", UI["fg_dim"], False, None),
            ("alt+enter", UI["fg"], True, None), (" full width    ", UI["fg_dim"], False, None),
            ("alt+shift+enter", UI["fg"], True, None), (" promote", UI["fg_dim"], False, None),
        ],
        [("● lsp", "#9AD089"), ("   15:16   ", UI["fg_dim"]), ("editable peek", "#E8B44F")],
    )
    render("03-columns", g, "gruv — Peek Columns · caller stays put, callee opens beside it")


def mockup_lens():
    g = Grid(164, 44)
    start_row = 24 - 14  # SESS_FULL[14] lands at row 24
    base_ln = 1
    for i, line in enumerate(SESS_FULL):
        r = start_row + i
        if r >= 44:
            break
        ln = base_ln + i
        rail = "│" if 14 <= i <= 22 else None
        draw_spine_line(g, r, ln, is_cur=False, rail=rail, origin_c=0)
        paint_code(g, r, 10, line)

    g.blend(0, 0, 164, 43, 0.50)

    # Bright live-preview band below the Lens: rows 23..33
    match_row = 24
    band_top, band_bot = 23, 33
    g.clear_rect(band_top, 0, 164, band_bot - band_top + 1, UI["bg_base"])
    g.rect(match_row, 0, 164, 1, UI["bg_cursor_line"])
    for r in range(band_top, band_bot + 1):
        i = r - start_row
        ln = base_ln + i
        is_m = (r == match_row)
        bg = UI["bg_cursor_line"] if is_m else UI["bg_base"]
        rail = "│" if 14 <= i <= 22 else None
        pip = ("▎", UI["accent"]) if is_m else None
        draw_spine_line(g, r, ln, is_cur=is_m, rail=rail, rail_fg=UI["accent"] if (14 <= i <= 22 and (i == 14 or r == match_row)) else UI["border_scope"], pip=pip, bg=bg)
        paint_code(g, r, 10, SESS_FULL[i])
    # left ember preview indicator bar on preview label row
    g.put(band_top - 1, 2, "▎", fg=UI["accent"])
    g.put(band_top - 1, 4, "live preview of Session.open  ·  Esc restores app.blood", fg="#C49A6C", italic=True)

    trail_bar(g, "app.blood", ["session.blood"], dirty=False, right_note="")
    g.put(0, 124, "live preview · session.blood", fg="#D8A36A", italic=True)

    lx, ly, lw, lh = 37, 2, 90, 17
    g.rounded_box(ly, lx, lw, lh, fg_border=UI["border_bright"], bg=UI["bg_lens"], shadow=True)
    lbg = UI["bg_lens"]

    iy = ly + 1
    c = g.put(iy, lx + 2, "›", fg=UI["accent"], bg=lbg, bold=True)
    c = g.put(iy, c + 2, "ses", fg=UI["fg"], bg=lbg)
    g.put(iy, c, " ", fg=UI["fg"], bg=UI["accent"])

    scopes = [("all", True), ("files", False), ("symbols", False), ("actions", False)]
    widths = [(len(name) + 2, act) for name, act in scopes]
    gap = 2
    total = sum(w for w, _ in widths) + gap * (len(widths) - 1)
    px = lx + lw - 3 - total
    for (w, act), (name, _) in zip(widths, scopes):
        if act:
            g.rect(iy, px, w, 1, "#33281E")
            g.put(iy, px + 1, name, fg=UI["accent"], bg="#33281E", bold=True)
        else:
            g.put(iy, px + 1, name, fg=UI["fg_dim"], bg=lbg)
        px += w + gap

    dy = ly + 2
    g.put(dy, lx, "├", fg="#4A3F35", bg=lbg)
    g.hline(dy, lx + 1, lw - 2, "─", fg="#4A3F35", bg=lbg)
    g.put(dy, lx + lw - 1, "┤", fg="#4A3F35", bg=lbg)

    def result_row(r, tag, tag_fg, title, hi_chars, right, selected=False):
        row_bg = "#33281E" if selected else lbg
        g.clear_rect(r, lx + 1, lw - 2, 1, row_bg)
        if selected:
            g.put(r, lx + 1, "▌", fg=UI["accent"], bg=row_bg)
        tcol = lx + 4
        g.put(r, tcol, tag, fg=tag_fg, bg=row_bg, bold=True)
        x = tcol + 5
        for idx, ch in enumerate(title):
            is_hi = idx in hi_chars
            g.put(r, x + idx, ch, fg=UI["accent"] if is_hi else UI["fg"], bg=row_bg, bold=is_hi)
        if right:
            g.put(r, lx + lw - 3 - len(right), right, fg=UI["fg_muted"] if selected else UI["fg_dim"], bg=row_bg)

    g.put(ly + 3, lx + 4, "symbols", fg=UI["fg_muted"], bg=lbg)
    result_row(ly + 4, "fn", SY["function"], "Session.open", {0, 1, 2}, "src/session.blood:15", selected=True)
    result_row(ly + 5, "fn", SY["function"], "open_session", {5, 6, 7}, "src/worker.blood:48")
    result_row(ly + 6, "ty", SY["type"], "Session", {0, 1, 2}, "src/session.blood:3")

    g.put(ly + 8, lx + 4, "actions & files", fg=UI["fg_muted"], bg=lbg)
    result_row(ly + 9, "cmd", UI["accent_soft"], "session: reopen last closed", {0, 1, 2}, "ctrl+shift+t")
    result_row(ly + 10, "cmd", UI["accent_soft"], "session: save all buffers", {0, 1, 2}, "")
    result_row(ly + 11, "file", SY["string"], "session.blood", {0, 1, 2}, "src/session.blood")

    fy = ly + lh - 3
    g.put(fy, lx, "├", fg="#4A3F35", bg=lbg)
    g.hline(fy, lx + 1, lw - 2, "─", fg="#4A3F35", bg=lbg)
    g.put(fy, lx + lw - 1, "┤", fg="#4A3F35", bg=lbg)

    foot = ly + lh - 2
    items = [
        ("up/down", " select    "), ("enter", " open in place    "), ("alt+enter", " open column    "), ("esc", " back")
    ]
    fx = lx + 4
    for k, label in items:
        fx = g.put(foot, fx, k, fg=UI["fg"], bg=lbg, bold=True)
        fx = g.put(foot, fx, label, fg=UI["fg_dim"], bg=lbg)

    ribbon(
        g,
        ["app.blood", " › start"],
        [("esc", UI["fg"], True, None), (" restore original view", UI["fg_dim"], False, None)],
        [("18 matches", "#A89988")],
    )
    render("04-lens", g, "gruv — Command Lens (Ctrl+Space) · live background preview")


if __name__ == "__main__":
    mockup_calm()
    mockup_widen()
    mockup_columns()
    mockup_lens()
