# Gruv — Design Document

> A terminal code editor built in Blood on `pkg/tui`.
> **Thesis:** Vim's keyboard economy without modal grammar; GUI editors' live feedback and discoverability without panels, tab soup, or mouse detours.

Status: Design proposal v1 (pre-prototype). Companion artifacts:
- `../design/palette.json` — Ember Darkroom color tokens
- `../design/mockups/01-calm.png` — default writing flow
- `../design/mockups/02-widen.png` — Thumb Layer + structural target preview
- `../design/mockups/03-columns.png` — Peek Columns + braille tether
- `../design/mockups/04-lens.png` — Command Lens + live background preview

## Visual previews (rendered cell-grid mockups)

> Rendered at 164×44 cells from exact cell coordinates with JetBrains Mono. Regenerate from the repository root with `python3 design/tools/render_mockups.py`.

![01 — Calm default writing flow](../design/mockups/01-calm.png)

![02 — Thumb Layer structural target + ghost next target](../design/mockups/02-widen.png)

![03 — Peek Columns with braille tether](../design/mockups/03-columns.png)

![04 — Command Lens with live background preview](../design/mockups/04-lens.png)

---

## 1. Why existing editors fatigue you

| Friction | GUI editors (VS Code, Zed) | Vim / Helix | Gruv's answer |
|---|---|---|---|
| Mode switching | Keyboard vs mouse mode switching; command prompts | Latching Normal/Insert modes; forgetting you're in Insert | **Always insert.** Typing always inserts. Verbs live under a *physically held* key (`Alt`), never a latched state |
| Action grammar | Menu hunting, nested context menus | Predictive grammar (`ci"`, `ci(`, `cit`, `d2w`, Helix `mi(` vs `ma(`) you must simulate in your head | **Target first, verb second.** Grow a visible highlight to what you mean (`Alt+w`), then act (`c`, `d`, `y`). Next expansion is pre-drawn as ghost corners |
| Seeing related code | `F12` yanks viewport; Peek covers lines and is awkward to edit in; 14-tab horizontal amnesia | `gd` yanks viewport; invisible jump list (`Ctrl-o` on faith) | **Peek Columns.** Definitions/references open beside your code as real, editable buffers linked by a curved tether. Caller never moves |
| Chrome & layout jumps | Activity bar, sidebar, tabs, breadcrumbs, panels; cluttered nested buttons | Splits and popups compete for cells; leader-key menus interrupt flow | **A calm file sidebar.** Docked on the left (26 cells by default), styled in the same warm neutrals with zero icons required, toggleable with `Alt+e`. Command palette & code actions stay floating Lenses |
| Rename & multi-edit | Modal prompt box detached from code | LSP prompt on command line; multi-cursor via regex select (`s`) then mode choreography | **Type into the code itself.** Rename lights up all occurrences with live cursors; you just type. Whole rename is one `Ctrl+z` |

---

## 2. The Five Laws

1. **Always writing.**
   Unmodified keys always insert text. `Shift+h` always types `H` — capital letters are never hijacked for commands. There is no Normal mode.
   `Esc` does **not** switch modes. `Esc` unwinds the single topmost transient thing (see deterministic Esc stack below). Pressing `Esc` once when nothing transient is open does nothing at all — and never breaks your typing flow.

2. **Thumb verbs, not mode switches.**
   Your left thumb rests on physical `Alt`. While `Alt` is held down, letter and symbol keys are verbs. Release `Alt`, and the very next key you press is text again — mid-word, mid-thought, zero transition.
   - This needs **no special terminal protocol**: `Alt+w` is a single key event carrying `MOD_ALT` (`tui.chord('w', terminal.MOD_ALT)`). Holding `Alt` across `w w d` produces three ordinary `MOD_ALT` events on *every* terminal emulator.
   - On Kitty-keyboard terminals (Blood's `HostOptions` pushes Kitty flags `31` in full-screen mode by default), Blood also decodes modifier-only press/release events and key release (`KEY_RELEASE`). Gruv uses modifier press/release only as a *cosmetic bonus* (morphing the bottom Ribbon into the verb cheat-sheet the instant your thumb touches `Alt`). Core editing never depends on it.

3. **Target first, preview always.**
   - Every Thumb Layer movement key **leaves its target selected**. You never "move there, then press a key to grab it."
   - Three simultaneous visual cues show what you have and what happens next:
     1. **Current target:** filled warm tint (`#3A2B1F`) + ember edge bars.
     2. **Next target (ghost corners):** the *one-level-wider* span's corners (`╭ ╮` on its first line, `╰ ╯` on its last line) drawn in muted brass (`#C28D55`). Pressing `w` again never surprises you.
     3. **Scope rail on the Spine:** the enclosing syntactic scope draws a vertical bracket `│` with `├` at the cursor line (`╭` / `╰` during structural selection).

4. **Space is a stack, not tabs.**
   - Open tabs are replaced by a single-row **Trail Bar** of named places (file › enclosing function).
   - Jumping to a definition/reference/type opens an **editable Peek Column** to the right, connected to the call site by a **braille tether curve**. You can edit immediately inside a Peek Column — peeking is looking at a live buffer, not a read-only popup.

5. **Lenses, not dialogs or permanent sidebars.**
   - File tree, command palette, symbol search, and code actions are temporary **Lenses** (`v.overlay`) that float over a dimmed background and vanish cleanly.
   - While a Lens is open and you arrow through results, the **background editor live-previews the highlighted result** (scrolling and outlining the match). Pressing `Esc` restores your exact original file, scroll, and caret as if nothing happened; pressing `Enter` commits the jump.

---

## 3. The `Esc` unwinding stack (deterministic, one layer per press)

1. Close topmost open Lens or inline chooser (returns focus + scroll + caret to exact prior state).
2. Collapse multi-cursor to primary caret, or clear linear selection.
3. End an active inline rename session (edits already made stay in the buffer; one `Ctrl+z` still reverts them as a group) or dismiss its preview drawer.
4. Fold the focused Peek Column (or innermost Peek Column if focus is on the root column) back to its parent.
5. Dismiss any pinned inline diagnostic / diff preview.

Sidebar note: focusing the file sidebar is an explicit, labeled focus target (shown in the Trail Bar and Ribbon), not an editing mode. In the sidebar, plain letter keys type into its inline path filter and `Enter` opens a file. `Esc` clears its filter first, then returns focus to code.

There is no sixth level. `Esc` never changes what letter keys do.

---

## 4. Default keymap

### Plain keys (always insert / standard caret motion)
| Keys | Action |
|---|---|
| Any printable key | Insert at all active carets |
| `Arrow` / `Home` / `End` / `PageUp` / `PageDown` | Move primary caret (`Shift` extends a linear selection — expected, non-modal) |
| `Ctrl+Left` / `Ctrl+Right` | Word left / right (`Ctrl+Shift` extends) |
| `Backspace` / `Delete` | Delete backward / forward (when multiple carets exist: at every caret; smart empty-line join) |
| `Ctrl+z` / `Ctrl+Shift+z` (and `Ctrl+y`) | Undo / redo one transaction group |
| `Ctrl+c` / `Ctrl+x` / `Ctrl+v` | System clipboard: native OS clipboard first (Wayland/X11/macOS/Windows tools), with Gruv's internal clipboard + OSC 52 and bracketed paste fallback; selection or current line |
| `Ctrl+s` | Save active file |

### Thumb Layer (`Alt` physically held, tap letter keys in rhythm)
Navigation selects; verbs act on selection (or innermost unit under caret if nothing is selected).

| Chord (`tui.chord` form) | Blood expression | Action |
|---|---|---|
| `Alt+w` | `tui.chord('w', terminal.MOD_ALT)` | **Widen** selection one structural level (tap `w` repeatedly while holding `Alt`: `w w w`) |
| `Alt+Shift+w` | `tui.chord('w', MOD_ALT \| MOD_SHIFT)` | **Narrow** back one structural level (reverses widening, never loses history) |
| `Alt+h` / `Alt+l` | `'h'` / `'l'`, `MOD_ALT` | Move selection to **previous / next sibling node** of the same kind |
| `Alt+j` / `Alt+k` | `'j'` / `'k'`, `MOD_ALT` | Select **next / previous statement** (skips blank lines and lone braces) |
| `Alt+c` | `'c'`, `MOD_ALT` | **Change** target: remove it and leave the caret right where it was. Release `Alt`, type. (Replaces `ciw`, `ci"`, `ci(`, `cit`, `ci{` all at once) |
| `Alt+d` | `'d'`, `MOD_ALT` | **Delete** target (smart whitespace cleanup if whole lines are covered) |
| `Alt+y` / `Alt+p` | `'y'` / `'p'`, `MOD_ALT` | **Yank** / **paste** target; yank copies to the OS clipboard (with internal yank ring + OSC 52 fallback), paste prefers the sanitized OS clipboard and falls back to the internal ring |
| `Alt+o` | `'o'`, `MOD_ALT` | **Wrap** target in a pair: tiny anchored chooser (`(` pre-selected on Enter, `[` `{` `<` `"` `'` `` ` `` one key away) |
| `Alt+n` / `Alt+N` | `'n'`, `MOD_ALT` (+ `MOD_SHIFT`) | **Add next occurrence** of selection/symbol as an extra caret (`Alt+N` skips this match and adds the following one) |
| `Alt+a` | `'a'`, `MOD_ALT` | Add **all occurrences in enclosing scope** as carets |
| `Alt+r` | `'r'`, `MOD_ALT` | **Inline rename**: place synchronized carets at symbol occurrences; just type. Cross-file results preview in bottom strip; `Ctrl+Enter` applies project-wide, `Esc` keeps local |
| `Alt+Enter` | `KEY_ENTER`, `MOD_ALT` | **Open Column**: open definition/reference under caret in a Peek Column to the right |
| `Alt+Shift+Enter` | `KEY_ENTER`, `MOD_ALT \| MOD_SHIFT` | **Promote** focused Peek Column to primary column (old root folds into Trail) |
| `Alt+q` | `'q'`, `MOD_ALT` | **Fold** focused Peek Column and return focus to its parent |

### Lenses & workspace
| Chord | Action |
|---|---|
| `Ctrl+Space` (fallback `Alt+/`) | **Command Lens**: one fuzzy input over Files + Symbols + Commands + in-buffer lines. Live background preview. |
| `Ctrl+p` | Command Lens pre-filtered to **Files** (muscle-memory alias) |
| `Alt+e` | **Toggle File Sidebar** (and focus it when opening). While sidebar is focused: `j`/`k` or arrows move, `Enter` opens the file, `l`/`Right` expands a folder, `h`/`Left` collapses it, typing letters fuzzy-filters paths live (`Esc` returns focus to code). `Alt+e` when already focused toggles the sidebar off. (`Ctrl+b` is avoided so tmux stays untouched.) |
| `Alt+.` | **Intent Lens**: contextual LSP code actions + structural transforms ("extract function", "wrap in if", "add derive") filtered by typing |

### Why these bindings survive real terminals
- **Avoided legacy collisions:** Gruv never relies on `Ctrl+I` (becomes Tab on non-Kitty terminals), `Ctrl+M` (becomes Enter), `Ctrl+[` (becomes Esc), or `Ctrl+B` (tmux prefix). Blood maps NUL (`Ctrl+Space`) to `code=32, MOD_CTRL`, and `tui.matches_chord` normalizes `ev.code`/`ev.key` and ignores CapsLock/NumLock bits.
- **Kitty disambiguation handles the rest:** `Ctrl+Shift+z`, `Alt+Enter`, and `Alt+Shift+Enter` decode cleanly on Kitty-protocol terminals (Ghostty, kitty, WezTerm, foot). On legacy terminals lacking `Ctrl+Shift+Z`, redo also binds to `Ctrl+y`.
- **Physical layout option (`us_key`):** `terminal.Event.Key` exposes `us_key` (physical US key position). Settings can bind Thumb Layer positions by `us_key` so Dvorak/Colemak/Neo users get `Alt`+home-row verbs at the *same finger positions* rather than the same printed letters. Default config is character-based (`q` is `q`), switchable with `"keymap_mode": "physical"`.
- **macOS note:** macOS Terminal.app needs "Use Option as Meta key" enabled; Ghostty/kitty/iTerm2/WezTerm work out of the box. Users whose WM eats `Alt+...` can remap the verb layer to `Super` (`MOD_SUPER`) or `Ctrl` with one config line (`"verb_mod": "alt" | "super" | "ctrl"`). On Linux WMs that grab `Alt+Left/Right` (workspace switch), Gruv's defaults avoid `Alt+Arrow` for core verbs and use `Alt+hjkl` instead.

---

## 5. Structural widening: what `Alt+w` climbs

Ladder (innermost to outermost):
1. **Token** — identifier, string literal (inner content first, quotes on next widen), number, keyword.
2. **Expression** — call expression including argument list, binary expression, field access chain (`a.b.c`), array/tuple literal.
3. **Argument list / delimited pair** — contents inside `(...)` / `[...]` / `{...}` (without delimiters), then including delimiters.
4. **Statement / match arm** — full line(s) of the statement including trailing comma/semicolon.
5. **Block body** — statements inside `{ ... }` (inner body → whole braced block on next tap).
6. **Function / item / impl block** → enclosing module → whole file.

Three-tier engine (fast now, smarter when available, never blocked on LSP):
1. **Local token + bracket + indent tree (instant, synchronous, every file, zero external deps beyond `pkg/syntax`):**
   Lex visible lines with `syntax.Lexer` (`start("blood")`, `start("rust")`, etc.) so delimiters inside strings and comments are never matched as code. Build a lightweight bracket tree (`(`/`)`, `[`/`]`, `{`/`}`), string span list, and indentation blocks. Precompute parent links for tokens in the open window. Widening = `node.parent` hop; sibling motion = `node.next_sibling`. Runs in microseconds, works offline on unknown languages, gives identical behavior on frame 1.
2. **LSP `textDocument/selectionRange` (refines the ladder when a server is attached):**
   This LSP request exists specifically for expand-selection and returns exact nested parent ranges. Results arrive asynchronously via `std.sync.Channel` + `terminal.WakeChannel` (`waker.wake()`) and snap onto the current selection by byte containment; if you already tapped `w` twice, it advances to the corresponding level rather than resetting. Local tree handles everything until the reply lands.
3. **Optional `pkg/tree_sitter` CST climb (later, per-language accelerator):**
   Blood's `pkg/tree_sitter` is an ABI 14/15 GLR runtime that loads external `.bstb` tables — **the repo ships none** (`find ~/blood -name '*.bstb'` is empty). So Tree-sitter is never a hard dependency for basic editing; where a user supplies a `.bstb` table, Gruv swaps the local parent links for exact CST parent links.

---

## 6. Peek Columns: spatial stack instead of jump lists and tab soup

- **Opening:** `Alt+Enter` on a symbol (LSP `definition` / `references` / `typeDefinition`, with local word-search fallback when no LSP) opens a Peek Column to the right of the invoking column.
- **Width & max depth:**
  - Default split when opening the first Peek Column: parent keeps ~52% width, new column takes ~48%.
  - Maximum **3 visible columns** at once (root + 2 nested peeks). Opening a 4th folds the root-most column back and puts its place (`file › symbol`) into the Trail Bar so one keystroke brings it back.
  - Never squish a column below **48 columns** of code. On terminals narrower than **120 columns**, a Peek Column opens as a full-width **Sheet** instead (with Trail breadcrumb showing `caller › callee`), and `Esc` / `Alt+Left` returns you to the caller's untouched viewport.
- **Shared documents, real editing:** A Peek Column is a second view onto the same `ui.doc.Document` (keyed by canonical file path). Editing inside a Peek Column edits the real buffer and marks it dirty (`●` in its header) immediately. Its selection, scroll, and undo stack are its own `EditorSession`-style view state. No "open to edit" extra step.
- **The tether:** While a Peek Column is open and visible on screen, Gruv draws a smooth cubic curve in **braille dots** (`terminal.subcell` octant/braille masks rasterized onto the `terminal.Grid`) from the right edge of the symbol that spawned it to the left edge of the Peek Column's header chip.
  - Drawn in dim ember (`#B85637`, brightening to `#FF6B45` when hovering the Peek Column header) so it reads as a quiet thread, not a wire across text. Clipped to empty gutter/margin space where possible, or drawn in dim stipple (`·`) when crossing blank cells — never overwriting non-blank code characters.
- **Focus & closing:**
  - Opening a Peek Column moves keyboard focus into it (caret lands on the definition name, ready to edit).
  - `Alt+q` folds the focused Peek Column, returning focus, scroll, and selection to the exact symbol in the parent column.
  - `Esc` folds it too when nothing closer to the top of the Esc stack is open.

---

## 7. Screen anatomy

### Chrome budget (default 164x45 terminal)
```
 col: 0        25 26   36  37 38 39 40   41
      |sidebar |     |   |  |  |  |     |
 row 0 [EXPLORER     ] [gruv › selection.blood  span.blood  +2        git: main]
 row 1 [ filter: ... ]
 row 2 [ ▾ src       ]  14   namespace gruv.selection
 row 3 [   · config  ]  15
 row 4 [   · palette ]  16│  pub struct Span {
 row 5 [ ▾ design    ]  17│      pub start: u64 = 0
 row 6 [   · palette ]  18│      pub end: u64 = 0
                     └  ^ ^ ^
                       | | +-- 2-col gap before code
                       | +---- 1-col scope rail (│ ├)
                       +------ 3-col line numbers (preceded by 1-cell pip slot)
...
 row 43 [gruv · 24 files] src/selection.blood › widen    alt+w widen · alt+enter column · alt+e files   ● lsp 34:19
```
- **Sidebar width defaults to 26 cells**, plus a quiet 10-cell Spine inside the code pane. On terminals narrower than 110 columns the sidebar auto-compacts (one `Alt+e` brings it back at that width). Clicking a file opens it and keeps keyboard focus in your code by default so you never lose your typing flow; `Alt+e` focuses the tree when you want to browse with the keyboard, and `Esc` always brings focus straight back to the caret.
- **No outer border around code.** Separators between columns are negative space plus a single hairline `│` (`#2E2720`) — and only when more than one column is visible. A focused column is marked by its **ember focus pip** on the Trail Bar and its scope rail tint, not a loud box outline.
- **Trail Bar (row 0):**
  - Left: `gruv` in ember bold (small brand anchor), ` › `, then place anchors for open columns. Focused anchor sits on `#26201A` with `fg` bold; other anchors in `#8C8073`.
  - Unsaved changes: brass `●` before the filename (never on every tab like browser tab dots; disappears on `Ctrl+s`).
  - Overflow: `+N` on the right. Switch places with `Ctrl+Tab` / `Ctrl+Shift+Tab` (Kitty terminals) or fuzzy via `Ctrl+p`.
- **Ribbon (bottom row, bg `#1B1713`):**
  - Left: **scope breadcrumb** — `src/selection.blood › widen` (file › innermost enclosing function/type, not generic `NORMAL`/`INSERT` text).
  - Center: **context verb strip**:
    - Idle: `alt+w widen   alt+enter open column   ctrl+space lens   alt+e files`
    - Selection active: `4 lines · call expr   alt+w wider   alt+c change   alt+d cut   alt+n next`
    - Thumb Layer active (`Alt` held, kitty release detection or immediately upon first Alt chord): center strip brightens into verb groups — keys in `#EDE3D2` bold, verbs in `#A89988`, inactive verbs dimmed.
  - Right: `● lsp` (sage when attached, `#665B50` `○ lsp` when offline — still fully usable), `line:col`, indent (`2sp`), and `↔` wrap indicator only if soft-wrap is on.
  - Never shown unless non-default or relevant: encoding, line endings (shown only if CRLF), git ahead/behind counts, filetype icon spam.

---

## 8. Visual identity — **Ember Darkroom**

Most modern terminal palettes are cold blue-gray with neon purple/cyan everywhere. Gruv feels like a warm analog instrument (darkroom lamp, brass knobs, warm paper) — calm to stare at for hours, and accent color *means something*.

### Color discipline
- **UI chrome is ~90% warm neutrals** (espresso, taupe, bone). `#FF6B45` ember coral is reserved for three things only: **brand mark, active caret/focus, and current structural target/selection edge**. Your eye goes straight to where action will happen.
- **Syntax palette is warm-led with two cool counterpoints** (sea-glass teal for types, sage for strings) so code is scannable without looking like a rainbow.
- **No full-line red/green backgrounds** for diffs or errors. Added/changed lines get a 1-cell pip `▎` on the Spine; deleted lines (only when inline diff preview is toggled on) render as dim struck-through ghost lines on `#311C19` that never intercept keystrokes.

### Core tokens (see `../design/palette.json` for the complete machine-readable set)
| Role | Hex | Usage |
|---|---|---|
| `bg_base` | `#191512` | Main editor canvas (warm espresso black) |
| `bg_elevated` | `#221D18` | Active Trail anchor, selected Lens row hover, Peek header chip |
| `bg_lens` | `#1E1A16` | Floating Lens fill (paired with `bg_shadow` `#0D0B09` 1-cell hard offset shadow — crisp, not blurry) |
| `bg_cursor_line` | `#1F1A16` | Barely-there lift on the caret's line (subtle enough to never obscure selection) |
| `bg_selection` | `#3A2B1F` | Structural / linear selection fill |
| `fg` | `#EDE3D2` | Primary text (warm bone) — contrast on `bg_base` ~13.9:1 |
| `fg_muted` | `#A89988` | Secondary labels, verb descriptions |
| `fg_dim` | `#8C8073` | Hints and status text — contrast on `bg_base` ~4.8:1 |
| `comment` | `#7E7265` | Comments (rendered italic; distinct hue so dimming never hides them) |
| `accent` | `#FF6B45` | Ember coral: brand, block caret, selection corners, matched fuzzy chars |
| `keyword` / `control` | `#FF7A59` / `#FF6B45` | Keywords, `provide`, `match`, `fail` |
| `function` | `#EDB55E` | Calls, function names (warm brass) |
| `type` | `#7CC5BE` | Structs, types, `Option`, `Vec` (sea-glass teal) |
| `namespace` | `#9BB8D3` | Modules/namespaces (`std`, `tui`, `syntax`) |
| `string` | `#A6C98A` | String literals (sage) |
| `number` / `constant` | `#CEA0E8` | Numbers, bools, `MAX` (muted orchid, used sparingly) |
| `diff.add_fg` / `diff.del_fg` | `#9AD089` / `#EE7A6A` | Git pips and inline diff text |

### Unfocused and preview dimming (no alpha needed in a terminal)
Terminals have no per-cell alpha. To dim an unfocused Peek Column or the background behind a Lens, blend each foreground hex toward `bg_base` in linear RGB (`lerp(fg, bg, t)`):
- Unfocused column: `t = 0.22` (still comfortably readable, clearly secondary).
- Background behind Command Lens live preview: `t = 0.45` everywhere **except** the previewed match and its 2-line neighborhood, which stays at full brightness. Your eye goes straight to the candidate result behind the lens.

### Geometry & glyphs
- **Floating Lenses:** `Border.Rounded` (`╭ ─ ╮ │ ╰ ─ ╯`), 1-cell border in `#4A3D31`, filled `bg_lens`, with a 1-cell hard drop shadow in `#0D0B09` along the right column and bottom row. Rounded corners belong **only** on floating overlays — never around the code pane.
- **Glyph policy (zero Nerd Font requirement):**
  Default UI uses only characters shipped in DejaVu Sans Mono, JetBrains Mono, and Iosevka:
  `─ │ ┃ ╭ ╮ ╰ ╯ ├ ┤ ┄ · ▪ ▎ ▌ █ ● ○ › →` and braille U+2800–U+28FF.
  For sub-cell art (the tether curve and optional indent guides), `terminal.subcell.glyphs_for(...)` already chooses Octant on Ghostty/kitty/WezTerm and Block elsewhere. Nerd Font icons are an opt-in config flag (`"nerd_font": true`), never required for layout or alignment.

---

## 9. Motion & feel (responsiveness is sacred)

- **0 ms** animation on caret position, selection highlight, and character insertion. Ever.
- Column open/fold: animate the column's `Sizing.Fixed(width)` from current to target width over **100 ms** (`ease-out-cubic`, ~6 frames at 60 Hz). Because `tui` redraws from `State`, an animated layout width is just a state field interpolated by frame timestamp (`v.now()`).
- **Animations yield to input:** if any key arrives mid-transition, snap widths to final target before applying the key. You can start typing into a Peek Column the instant `Alt+Enter` is released — it is never "still opening".
- Lens appearance: background behind the lens blends to its preview tint over **80 ms**; text in the lens never slides vertically (text that moves while you read it causes eye fatigue).

---

## 10. Implementation mapping on Blood `pkg/tui` (verified APIs)

### Manifest (`package.blood`)
Per `pkg/tui/README.md`, a TUI binary needs `ffi: Ffi {}` (host terminal uses C calls) and explicit capability/FFI grants:
```blood
Package {
    name: "gruv"
    version: "0.1.0"
    entry: "gruv.main"
    ffi: Ffi {}
    deps: [Dep { name: "tui", source: .Blood, caps: [.Env], allow_ffi: true }]
    grants: [Grant { via: ["tui", "terminal"], caps: [.Env], allow_ffi: true }]
}
```
Run `blood pkg add tui` and `blood pkg lock` when scaffolding (and add `syntax` as a `Dep` if required by the workspace lock).

### App architecture (Elm-style loop from `pkg/tui`)
- `tui.Runtime.new<Msg>(cols, rows, theme, terminal.caps_from_env(), tui.RunConfig { title: "gruv" })` + `tui.run(...)`.
- Custom `Theme` (`ui.tokens.Theme`) derived from `Ember Darkroom` so built-in `tui` widgets (buttons, modals, scrollbars, text input) match Gruv's palette instead of default blue.
- `State`:
  - `docs: Map<str, DocSlot>` — canonical path → `ui.doc.Document` + cached line-start offsets + `syntax.Lexer` state cache + cached highlight runs keyed by `(line_no, doc.rev())`.
  - `columns: Vec<Column>` — visible column stack; each `Column` has `path: str`, `selections: Vec<ui.doc.Selection>` (primary first or sorted with a `primary_ix` — keep a single `primary_ix` so focus/identity is explicit), `seen_rev: u64` (for `ui.doc.reconcile` after external edits), `scroll_y`/`scroll_x`, `target_kind: str` (label for the Ribbon), and `next_wider: Option<ByteSpan>` for ghost corners.
  - `lens: Option<LensState>` — open Lens kind, its `tui.TextInputState.single_line()`, filtered results, and `saved_view` snapshot (file, scroll, selections) for exact `Esc` restore.
  - `yank_ring: Vec<str>` — internal ring for `Alt+y`/`Alt+p`.
- Key routing in `on_key` / custom key handler before focus traversal:
  - Never let Tab/Enter trigger buttons accidentally in the code pane; use `tui.matches_chord` on `on_key` and handle plain text insertion via `ev is .Key` + `kind != terminal.KEY_RELEASE` + text/code scalar when `mods` has neither `MOD_CTRL` nor `MOD_ALT` (`Shift` allowed for capitals/punctuation).

### Code rendering: `v.canvas`, not thousands of `v.text` nodes
Each visible code column emits `v.canvas("code-col-${i}", ...)` and paints in the `after_paint` pass via `tui.paint_each_canvas` into `terminal.Grid`:
- Background fills (`fill_rect`) for cursor line, selection spans (`#3A2B1F`), and inline diff ghost rows; `put_str_range` for syntax-highlighted token runs using cached `syntax.Run` arrays and precomputed `terminal.Style` values (no allocation on warm frames).
- Spine drawing in column margin: line numbers, git pips, scope rail `│`/`├`/`╭`/`╰` — plus `next_target_hint` corners `╭ ╮ ╰ ╯` at the parent span boundaries. Always measure glyph widths with `ui.tokens.str_width` / `str_width_with` to stay safe with wide Unicode.
- Set the real hardware cursor at the primary caret of the focused column with `terminal.set_cursor(mut g, col, row, true)` and choose DECSCUSR steady block shape (`CursorShape` in `pkg/terminal/encode.blood`) — keeps terminal IME position, mouse hit mapping, and accessibility honest while giving a crisp insert bar/block.
- Secondary multi-carets are painted as inverted cells directly on the canvas.
- Tethers and the Lens hard shadow are painted in `after_paint` after canvases (or drawn on overlay canvases) with `push_clip` respected, so shadows only darken and tethers never overwrite non-space code cells.

### Editing & undo (one splice = one `Ctrl+z`)
`ui.doc.Document` stores undo history per committed splice (`Edit.Replace { selection, text }` via `doc.apply(base_rev, edit)`).
For multi-cursor or cross-file rename edits, apply all replacements in one range as **a single splice** covering `min(start)..max(end)` (rebuilding only that substring with each cursor's insertion/removal applied) and call `ui.doc.reconcile` / `remap_selection` on every `EditorSession` / `Selection` with the returned `EditDelta`. Then:
- All cursors stay aligned even when earlier carets grow or shrink text.
- The entire multi-cursor edit (or whole-file rename batch, grouped by file with grouped undo metadata in Gruv's transaction layer) undoes cleanly.

### Widgets for Lenses and small chrome
- Command/Tree/Intent Lenses: `v.overlay` with `tui.Overlay { ... }` + `tui.Box { border: .Rounded, border_color: ..., background: ..., padding: ... }`.
- Lens query field: `tui.text_input` backed by `tui.TextInputState.single_line()` (handles IME-safe paste, history, `InputEdit`).
- Result lists: `tui.VList` (`vlist.blood`, Fenwick virtualized variable-height rows) + `visible_range(viewport_h, overscan)` so a 50,000-file repo opens without lag.
- Fuzzy scoring: `tui.fuzzy_score` / `fuzzy.Matcher` (`pkg/fuzzy`) with per-group weighting (exact filename match > prefix > subsequence; recently opened places get a small recency boost).
- Short confirmations (e.g. "saved", "folded 2 columns", external file changed on disk): `tui.kit.toast` floating above the Ribbon — non-intrusive, auto-dismissing, never steals focus.

### Verification strategy (built into the workflow)
- Pure buffer/selection/widening logic tested headless with `blood test` (`*_tests.blood` files; no terminal needed).
- Layout, Trail Bar, Ribbon morph states, Lens focus trapping, and column fold/open invariants tested with `tui.TestApp` (`app.draw`, `app.press`, `app.contains`, focus audits in `harness.blood`).
- Iteration via `blood test -k <name>`; finish gate `blood check` + `blood lint` (+ `blood build` for the binary).

---

## 11. Prototype milestones (once design direction is approved)

1. **M1 — Calm editor core:** single-file open/edit/save on `ui.doc.Document`, `syntax` highlighting on `v.canvas`, Spine with line numbers + scope rail, Trail Bar + Ribbon, `tui.TestApp` tests. *Already comfortable to type in.*
2. **M2 — Thumb Layer:** `Alt+w`/`W` token-bracket-indent widening, ghost next-target corners, `Alt+c`/`d`/`y`/`p`/`o`/`n`/`a`, context verb Ribbon, single-splice undo groups.
3. **M3 — Columns & Lenses:** Peek Columns on shared `Document`s with braille tethers, Trail place anchors, Command Lens (`Ctrl+Space`) with live background preview, Tree Lens (`Alt+e`).
4. **M4 — Language intelligence:** LSP client wiring (starting with `blood lsp`, graceful degradation offline), inline type-into-code rename (`Alt+r`), Intent Lens (`Alt+.`), inline diagnostics with undercurl.
