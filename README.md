<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="design/brand/logo.svg">
    <source media="(prefers-color-scheme: light)" srcset="design/brand/logo-light.svg">
    <img src="design/brand/logo.svg" alt="Gruv logo" width="500">
  </picture>
</p>

<h3 align="center">The unmodal, target-first, spatial code editor for the terminal.</h3>

<p align="center">
  <img alt="Milestone 1" src="https://img.shields.io/badge/milestone-M1-FF6B45?style=flat-square&labelColor=191512">
  <img alt="Blood 0.0.25" src="https://img.shields.io/badge/Blood-0.0.25-EDB55E?style=flat-square&labelColor=191512">
  <img alt="84 languages" src="https://img.shields.io/badge/languages-84-7CC5BE?style=flat-square&labelColor=191512">
  <img alt="35 themes" src="https://img.shields.io/badge/themes-35-CEA0E8?style=flat-square&labelColor=191512">
  <img alt="Platforms" src="https://img.shields.io/badge/platforms-macOS%20%7C%20Linux%20%7C%20BSD%20%7C%20Windows-EDE3D2?style=flat-square&labelColor=191512">
</p>

<p align="center">
  <a href="#install"><strong>Install</strong></a> ·
  <a href="#command-line"><strong>CLI</strong></a> ·
  <a href="#what-works-in-m1"><strong>Features</strong></a> ·
  <a href="#themes"><strong>Themes</strong></a> ·
  <a href="#controls-m1"><strong>Controls</strong></a> ·
  <a href="docs/DESIGN.md"><strong>Design</strong></a>
</p>

An unmodal, target-first, spatial code editor written in [Blood](https://github.com/anomalyco/blood) on `pkg/tui`.

There is no Normal/Insert mode to remember: unmodified keys always write, `Esc` unwinds transient UI state, and a thumb layer on `Alt` hosts editing verbs and workspace navigation. The full interaction spec and roadmap live in [`docs/DESIGN.md`](docs/DESIGN.md); high-fidelity layout mockups are in [`design/mockups/`](design/mockups/).

## Design principles

- **Always insert.** Typing writes immediately; there is no Normal/Insert latch to track.
- **Target first, verb second.** Grow a visible selection with `Alt` verbs, then act on exactly what you mean.
- **Calm by default.** Warm Ember Darkroom neutrals keep chrome quiet so the coral accent only marks brand, caret, and selection.
- **Terminal-native.** Whole-cell painting, Nerd Font icons where wanted, bracketed paste, and robust handling of legacy and Kitty keyboard protocols.

## Install

Prebuilt release binaries are downloaded when available for your platform. If no release asset exists yet (or you pass `--from-source` / `-FromSource`), the installer downloads a source archive and builds Gruv with Blood (see [Prerequisites & package resolution](#prerequisites--package-resolution)).

Release assets are named `gruv-<os>-<arch>` for Unix (`gruv-linux-x86_64`, `gruv-linux-aarch64`, `gruv-macos-x86_64`, `gruv-macos-aarch64`) and `gruv-windows-<arch>.exe` on Windows (`gruv-windows-x86_64.exe`). Every push to `master` verifies the code and publishes freshly built assets plus matching `<asset>.sha256` files to the release matching `package.blood`'s version (currently `v0.1.0`) through `.github/workflows/release.yml`. Platforms without a prebuilt asset (such as the BSDs) fall back to a source build. If a matching `<asset>.sha256` file is published, the installer verifies it before installing. The default repository is `smegasberla/gruv`; override with `--repo OWNER/REPO` (`-Repo` on Windows) or `GRUV_REPO` if you host a fork elsewhere.

### macOS, Linux, and BSD

```sh
# Download and run the installer (latest release or source fallback)
curl -fsSL https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/install.sh | sh

# Or inspect first, then run
curl -fsSLO https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/install.sh
sh install.sh

# Pin a release tag, choose a prefix, or force a local source build
curl -fsSL https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/install.sh | sh -s -- --version v0.1.0
curl -fsSL https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/install.sh | sh -s -- --prefix "$HOME/.local"
curl -fsSL https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/install.sh | sh -s -- --from-source --verify

# Uninstall
curl -fsSL https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/uninstall.sh | sh
```

The installers live in `scripts/` in this repository. The binary is installed to `$HOME/.local/bin/gruv` by default (`--system` uses `/usr/local/bin`; `--bin-dir DIR` overrides the directory directly). `scripts/install.sh` prints a `PATH` hint if the target directory is not on `PATH`; it does not edit shell startup files. `scripts/install.sh --help` and `scripts/uninstall.sh --help` list all options and environment variables (`GRUV_REPO`, `GRUV_VERSION`, `GRUV_PREFIX`, `GRUV_BIN_DIR`, `GRUV_BASE_URL`, `GRUV_FROM_SOURCE`, `GRUV_VERIFY`, `DESTDIR`).

### Windows (PowerShell)

Run in a normal PowerShell window (no admin needed for the default per-user install):

```powershell
# Install (latest release or source fallback)
irm https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/install.ps1 | iex

# Or download and run with options from the repository root
.\scripts\install.ps1 -Version v0.1.0 -Prefix "$env:LOCALAPPDATA\Programs\gruv"
.\scripts\install.ps1 -FromSource -Verify
.\scripts\install.ps1 -System   # installs to %ProgramFiles%\Gruv\bin; requires Administrator

# Uninstall
irm https://raw.githubusercontent.com/smegasberla/gruv/master/scripts/uninstall.ps1 | iex
```

The default install directory is `%LOCALAPPDATA%\Programs\gruv\bin\gruv.exe` and the installer adds it to your user `PATH` (use `-NoPathUpdate` to skip that; restart your terminal afterwards). `-Version`, `-Repo`, `-Prefix`, `-BinDir`, `-BaseUrl`, `-System`, `-FromSource`, `-Verify`, `-NoPathUpdate`, and `-Help` are supported.

## Command line

`gruv` is also a small self-contained CLI. Commands such as `help`, `version`, `info`, `themes`, `discord`, and `update` run without a terminal or opening the editor:

```sh
# Update the installed binary in place from GitHub Releases
gruv update

# Only check whether a newer release asset is available
gruv update --check

# Pin a release tag or a fork's repository
gruv update --version v0.1.0 --repo OWNER/REPO

# Print the full Discord Rich Presence onboarding guide and install the upload-ready logo
gruv discord

# Inspect the version, platform, matching release asset, executable, session path, and repository
gruv version          # aliases: --version, -V
gruv info
gruv themes
gruv help update
```

| Command | Purpose |
|---|---|
| `gruv [PATH]` | Launch the editor on `PATH` (a directory becomes the workspace root in the sidebar; a file opens in the current directory's workspace), or restore the saved session / fallback docs when omitted |
| `gruv open [--] [PATH]` | Explicitly open a file or workspace folder as `PATH` (use `--` for file names starting with `-`, such as `gruv open -- -notes.blood`) |
| `gruv discord` | Print the complete Discord Rich Presence onboarding guide with live setup status, install the embedded 512px `gruv-discord-logo.png` beside `settings.json`, and show its exact path and asset key. Supports `--help`; also see `gruv help discord` |
| `gruv update [OPTIONS]` | Download the matching platform asset from the latest release or `--version TAG`, verify its `<asset>.sha256` sidecar when published, and atomically replace the running binary. The installed binary is left untouched on download or checksum failure. `--check` reports availability without installing. Options also accept `--version=TAG` and `--repo=OWNER/REPO`; environment overrides are `GRUV_VERSION`, `GRUV_REPO`, and `GRUV_BASE_URL` (default `https://github.com`). Downloads use `curl`, `wget`, or `fetch` on Unix and `curl.exe` or PowerShell on Windows. |
| `gruv themes` | List all built-in themes plus custom themes discovered in the standard directories (or `GRUV_THEMES_DIR`) |
| `gruv info` | Show version, platform, matching release asset, executable path, session file, Discord logo path, repository, and release base URL |
| `gruv version` | Print the installed version (`--version`, `-V`) |
| `gruv help [COMMAND]` | Show general help or command-specific help (`--help`, `-h`) |

Command names take precedence over bare paths; open a file literally named `update` with `gruv open update` or `gruv -- update`. Usage errors exit with code `2`, update failures with code `1`, and commands work without a TTY (launching the editor without one still exits with code `2`).

## What works in M1

### Writing & editing

- **Always-writing editor core** on `ui.doc.Document`: bounded undo/redo history that groups consecutive typing and single-character deletions so one undo removes a whole typed or backspaced run (saving closes the active group; selection replacements and structural edits stay atomic), CRLF normalization, auto-indent on `Enter` (2 spaces for `.blood`, 4 otherwise), tab-to-space insertion, grapheme-safe caret movement, Shift selection, word motion, and scroll-to-caret.
- **Auto-closing brackets, quotes & HTML tags** (`src/autoclose.blood`): pairs `()`, `[]`, `{}`, `""`, `''`, and backticks; type-over closing pairs; wrap selection; smart pair Backspace; `Enter` between a pair or `<tag></tag>` expands onto indented lines; typing `>` in markup files (HTML, XML, Vue, Svelte, Astro, JSX/TSX) inserts `</tag>` and places the caret between tags (void elements such as `<br>` and `<img>` stay unclosed). Pairing is skipped inside each language's line comments (`//`, `#`, `--`, `;`, `%`, `!`, `<!--`) and strings; `'` is left plain in Markdown, `.txt`, Lisp, Scheme, and Clojure.
- **C/C++ macro editing** (`src/cmacro.blood`): in C, C++, and Objective-C files, pressing `Enter` inside a `#define` block inserts the trailing continuation `\`, splits at the caret, and indents the next line with brace-aware nesting. Pressing `Enter` on a truly empty or auto-indented continuation line finishes the macro, removes the previous line's `\`, and collapses any trailing blank continuation lines; typing whitespace that is not the generated indent continues the macro instead of ending it. Pressing `Enter` on an already-continued line does not duplicate the backslash, keeps links to following continuation lines, preserves CRLF endings, leaves literal/raw-string whitespace alone, and converts or safely splits a trailing `//` comment into closed `/* ... */` blocks before adding `\`. Saving any C-family file automatically formats every `#define` block with canonical ` \` continuations, brace-aware base indentation plus preserved relative nesting, and trimmed trailing whitespace. Formatting leaves non-macro code untouched, skips `#define`-like lines inside block comments, line comments, continued strings, and C++ raw strings, handles CRLF/mixed endings and digit separators, keeps the caret/selection in place, is a single undo step, and shows `macros formatted` in the status bar when it changes the document.
- **Safety guards:** `Ctrl+N` prompts for a real project file name (never an auto-named `untitled-*.blood` scratch buffer) and refuses to overwrite an existing file. Launching Gruv or closing the last open buffer leaves the workspace empty instead of synthesizing an `untitled-<n>.blood` buffer. First `Ctrl+Q` or `Ctrl+W` on unsaved work only arms a confirmation and explains it on the Ribbon; pressing it a second time discards. Any other key disarms the `Ctrl+Q` guard.
- **Input robustness:** bracketed paste (`CSI 200~ … CSI 201~`) is intercepted before key decoding and inserted as one sanitized edit; control characters, C0/C1 controls, noncharacters, and Kitty private-use keycodes (`0xE000..0xF8FF`) are never inserted as stray glyphs. Symbols such as `#` and `<` work in both legacy and Kitty CSI `u` terminals (including sequences without associated text via a US Shift-symbol map), keypad digits/operators map cleanly (`57399..57416`), and AltGr (`Ctrl+Alt`) symbols insert without triggering Ctrl shortcuts. Under the Kitty keyboard protocol, characters are taken from the terminal's reported text as-is (without re-applying a US Shift map), so non-US layouts where `;` or `:` require `Shift` (such as Italian `Shift+,` for `;`) insert the right symbol.

### Workspace & interface

- **Persistent file sidebar** (`26` columns, auto-hidden when the terminal is narrower than `100` columns) with directory expansion/collapse, Nerd Font folder and language icons, fuzzy filter-as-you-type (`subseq_score` top-300), dirty-buffer markers, active-file highlight, file create/rename/refresh, and double-press guarded file/empty-folder deletion. Dot-directories such as `.github` and `.vscode` are shown (`.git`, `.blood`, `node_modules`, `target`, `__pycache__`, `.cache`, `.DS_Store` are skipped), and symlinked directories are recognized and expandable.
- **10-cell Spine** on every code line: caret pip, right-aligned line numbers, and an indentation-aware scope rail (`│` / `├`) for the innermost block around the caret.
- **Trail Bar** (row 0) showing open buffers with per-language Nerd Font icons, dirty `●` indicators, a per-file `×` close control on the right side of every pill, and active pill highlight (`Alt+Tab` cycles them, left-click a pill to switch, left-click `×` to close), replacing tab bars and jump lists. Hovering, dragging, releasing, or right-clicking the Trail Bar never switches or closes buffers.
- **Session persistence** (`src/session.blood`): the selected theme, open files, active buffer, per-buffer caret/scroll positions, sidebar visibility, expanded folders, and sidebar selection are saved as JSON and restored on the next launch. Missing files are skipped, malformed session files are ignored, and no untitled buffer is created. The default session path is `$XDG_CONFIG_HOME/gruv/session.json` (or `~/.config/gruv/session.json`), `%APPDATA%\gruv\session.json` on Windows, or `.gruv/session.json` as a fallback; override it with `GRUV_SESSION_FILE`.
- **Ribbon** (bottom row) with live context (`file line:col` or sidebar help), context key hints, LSP server status (`lsp: clangd ready`, etc.), and transient status messages.
- **Language & folder icons:** colored single-cell Nerd Font icons for folders (open/closed), special filenames (`.gitignore`, `README.md`, `Dockerfile`, `package.json`, `CMakeLists.txt`, `prism.json`, `prism-package.json`, `Facet`, etc.), and all 84 built-in languages (with the language registry as the fallback for every recognized extension and filename) in the sidebar, Trail Bar, and Quick Open lens. Requires a Nerd Font (verified with JetBrainsMono Nerd Font Mono).
- **Command Palette** (`src/commands.blood`): open with `F1`, `Ctrl+Shift+P`, or `Alt+X` to search and run editor, file, view, HTML, settings, LSP, terminal, and keybind commands by keyboard or mouse, with subsequence fuzzy ranking, live shortcut hints, and a compact floating box. It includes `App: Settings`, `App: Reload Settings from Disk`, `View: Show All Keybindings`, `App: Edit Keybindings`, and the full capability-driven LSP command set.
- **Discord Rich Presence** (`src/discord.blood`, `src/discord_logo.blood`): optional activity card over local Discord IPC showing the active workspace and coding language (`<project> · <language>`), the required `Coding by hand` state line, and the Gruv logo with `Gruv` as editor/image label (also the Discord application title). Run `gruv discord` for the full onboarding guide and status; it installs the embedded 512px `gruv-discord-logo.png` beside `settings.json` so the exact upload-ready PNG and asset key are always available. The editor also refreshes that installed logo automatically on startup. Configure activity from the Settings overlay (`Discord activity`, `Discord client ID`, `Discord logo asset`) or with `discord_enabled`, `discord_client_id`, and `discord_logo_asset` in `settings.json`; `GRUV_DISCORD_CLIENT_ID` supplies the application ID when the setting is empty. Without an application ID the client is a quiet no-op. On Linux/macOS it connects non-blocking to `discord-ipc-{0..9}` under the XDG runtime directory, Flatpak/Snap paths, or the temp directory; on Windows it connects non-blocking over overlapped `\\.\pipe\discord-ipc-{0..9}` named pipes. Both transports retry with backoff while Discord is closed, answer pings, update when the language/project changes with a fixed session start timestamp so Discord's elapsed timer does not reset on file, language, logo, or connection updates, and clear the activity on exit; `GRUV_DISCORD_IPC_PATH` overrides the socket or pipe path.
- **Central settings** (`src/settings.blood`): one `settings.json` controls theme, app/editor/terminal font families, custom theme directories, sidebar visibility/width, terminal height/shell, editor indentation, auto-close, auto-complete, LSP enablement, Nerd Font icons, keymap mode, Discord activity settings, and keybind overrides. Press `F7` (or run `App: Settings`) to edit every value live in a scrollable overlay, press `d` or `Delete` on a row to reset just that option to its default, or choose `Reset defaults` to restore everything; alternatively edit the JSON file directly: external changes are polled every 200 ms and reloaded automatically. Invalid JSON keeps the running configuration intact. The canonical path is `$XDG_CONFIG_HOME/gruv/settings.json`, `%APPDATA%\gruv\settings.json` on Windows, or `~/.config/gruv/settings.json`; override it with `GRUV_SETTINGS_FILE`. Partial files inherit defaults for omitted fields, and standard custom-theme directories stay loaded across settings reloads and resets.
- **Remappable keybindings** (`src/keybinds.blood`): every command and terminal shortcut participates in one keybind registry. Press `F8` or run `View: Show All Keybindings` from the Command Palette to browse every shortcut in a scrollable overlay, and `F9` or `App: Edit Keybindings` (also reachable from the Settings overlay) to rebind: `Enter` captures a new chord, `Delete`/`Backspace` unbinds, `r` restores the default, and `Esc` cancels or closes. Overrides persist in central `settings.json` and remain compatible with `$XDG_CONFIG_HOME/gruv/keybindings.json` (or `~/.config/gruv/keybindings.json`), `%APPDATA%\gruv\keybindings.json` on Windows, or `.gruv/keybindings.json` as a fallback; override the legacy path with `GRUV_KEYBINDINGS_FILE`. Ctrl/Alt/Super (or a function key) is required for a binding so plain typing is never stolen.
- **Themes:** Ember Darkroom remains the default (`src/palette.blood`, `design/palette.json`), with 35 built-in light and dark themes plus custom JSON themes selectable from the Command Palette (`src/themes.blood`). See [Themes](#themes).

### Language intelligence

- **Built-in syntax highlighting for 84 languages** (`src/langs.blood`, `src/lex_custom.blood`, `pkg/syntax`): native `pkg/syntax` grammars for Blood, Rust, Python, JS/TS/JSX/TSX, C/C++/Objective-C, Swift, Kotlin, Shell, JSON, SQL, YAML, TOML, and Diff; plus Gruv's own line lexer for markup (HTML/XML/Vue/Svelte/Astro), CSS/SCSS/Less, Markdown, and 50+ code languages (Go, Zig, Java, C#, F#, Scala, Dart, D, Nim, Odin, Crystal, V, Pascal, Fortran, Ada, Assembly, Verilog, Solidity, Haskell, Elm, OCaml, ReasonML, ReScript, Elixir, Erlang, Clojure, Lisp, Scheme, Racket, PureScript, Ruby, PHP, Perl, Lua, R, Julia, Tcl, GDScript, Raku, VHDL, Nix, Terraform/HCL, Dockerfile, Make, CMake, INI, dotenv, gitignore, Protobuf, GraphQL, Prisma, LaTeX, Typst, Bazel, Prism, PrismX, Facet, and Prism manifests). Per-line lexer checkpoints/state are cached on the `Buffer`, so painting only lexes visible lines. Comment toggling uses each language's real line marker or block-comment delimiters, and IntelliSense keywords come from the same registry.
- **Data-driven Prism support** (`src/semantic.blood`, `src/prism_lang.blood`, `src/lsp_client.blood`): `.prism`/`.pri`, `.prismx`, `.facet`/`Facet`, and `prism.json`/`prism-package.json` start Prism's own `prism lsp --quiet` server with the correct per-document language id. Gruv also reads Prism language manifests (`languages.json` from `GRUV_PRISM_LANGUAGES_FILE`, `PRISM_LANGUAGES_FILE`, `PRISM_LANGUAGES_CONFIG`, `~/.prism/languages.json`, or `<workspace>/.prism/languages.json`): every declared language gets dynamic syntax keywords/types/comments/indentation, filename/extension routing, and `prism lsp --languages <manifest>` selection without updating Gruv, and manifest edits reload automatically and restart the server. Prism's live LSP semantic-token legend is decoded and overlaid on Gruv's vocabulary-free fallback lexer, so new Prism keywords and token kinds highlight without updating Gruv; completion, hover, diagnostics, navigation, and all other capabilities flow through the same capability-driven LSP client. The semantic overlay stays active across edits and remaps token spans locally while Prism computes its next semantic-token delta, so highlighting no longer flashes back to the vocabulary-free fallback after typing.
- **Automatic external file reload:** open buffers are checked against their on-disk stamp every 200 ms. Clean buffers reload immediately while preserving caret line/column and show a status notice; dirty buffers keep unsaved edits and show an external-change warning instead of overwriting them. Saving or undoing back to the external content syncs the stamp and clears the conflict.
- **Integrated terminal** (`src/term_panel.blood`): a bottom terminal panel inside the editor with a real cross-platform PTY (`pkg/pty`, POSIX and Windows ConPTY) and a full VT500/xterm emulator (`pkg/vt`). Toggle it with `Ctrl+T` or `Ctrl+Backtick` (works both to open/focus it and to hide it while the terminal is focused), restart the shell with `Ctrl+Shift+Backtick` or `Terminal: Restart Shell` from the Command Palette, and leave with `Alt+E`. Drag the `↕` top border to resize the panel with the mouse, or use `Ctrl+Alt+Down` / `Ctrl+Alt+Up` (and the `Terminal: Grow Panel` / `Terminal: Shrink Panel` commands) to resize in steps; the chosen height survives hide/show, window resizes, and session reloads, and the PTY grid is resized to match. Terminal shortcuts are part of the remappable keybind registry. It resolves the default shell from `GRUV_SHELL`, then `SHELL` (fully-qualified on Windows), then the platform default (`/bin/sh` on POSIX and `%ComSpec%`/`System32\cmd.exe` on Windows), starts PowerShell/pwsh with `-NoLogo`, and forwards resized window dimensions, colors, keyboard input (including Ctrl sequences and Kitty protocol), mouse reporting when the shell requests it, bracketed paste, and wheel scrollback. Spawning or exiting the shell never crashes Gruv; the panel shows the exit status and can be restarted in place. Key press/release events are encoded distinctly so Kitty-protocol releases never duplicate typed letters in the shell.
- **Multi-language LSP & IntelliSense** (`src/lsp_client.blood`, `src/lsp.blood`): non-blocking JSON-RPC client that starts the language server for the active file on demand, syncs open buffers (`didOpen`/`didChange`/`didSave`), shows completion popups (manual `Ctrl+Space` or auto using the server's dynamic trigger characters), pointer-hover documentation in a large scrollable docs panel, go-to-definition (`F12`), and inline + gutter diagnostics. Every advertised capability is driven by the server's initialize result and negotiated position encoding (`utf-8`, `utf-16`, or `utf-32`): formatting/range/on-type edits, references, document/workspace symbols, code actions and their resolves, signature help, selection ranges, type definition/implementation, highlights, rename with `prepareRename`, folding ranges, links, code lenses, inlay hints, pull/workspace diagnostics, resolve flows, server commands, semantic tokens, completion resolve with additional edits, inline values, and server requests such as `workspace/applyEdit`. Includes instant local keyword/buffer-identifier IntelliSense for every language and as a fallback while a server starts or when one is not installed.
- **System clipboard** (`src/clipboard.blood`): `Ctrl+C`/`Ctrl+X`/`Ctrl+V` and Thumb Layer copies read and write the real OS clipboard when a platform tool is available — `wl-copy`/`wl-paste`, `xclip`, or `xsel` on Linux/BSD, `pbcopy`/`pbpaste` on macOS, and PowerShell `Get-Clipboard`/`Set-Clipboard` on Windows. Pasted clipboard text is sanitized (CRLF normalized, control bytes stripped); Gruv still keeps its internal clipboard and OSC 52 fallback, and terminal bracketed paste continues to work when no native tool is installed.

## Built-in languages

`src/langs.blood` registers 84 canonical languages (195 extensions plus special filenames such as `Dockerfile`, `Makefile`, `CMakeLists.txt`, `.gitignore`, `.env`, `Facet`, `prism.json`, `prism-package.json`, and `README`). Highlighting comes from `pkg/syntax` where a native grammar exists, otherwise from Gruv's own lexer in `src/lex_custom.blood` (nested block comments, multiline strings, Markdown fences, CSS selectors/properties, and markup tags/attributes). Every registered language also provides a comment marker or block delimiters, keywords/types/constants for IntelliSense, an indent width, a Nerd Font icon, and (where a standard server exists) an LSP mapping.

| Group | Languages and extensions |
|---|---|
| Native `pkg/syntax` grammars (18) | Blood (`.blood`) · Rust (`.rs`) · Python (`.py`, `.pyi`, `.pyw`, `.py3`, `SConstruct`) · TypeScript (`.ts`, `.mts`, `.cts`) · TSX (`.tsx`) · JavaScript (`.js`, `.mjs`, `.cjs`) · JSX (`.jsx`) · C (`.c`, `.h`) · C++ (`.cpp`, `.cc`, `.cxx`, `.c++`, `.hpp`, `.hh`, `.hxx`, `.h++`, `.ipp`) · Objective-C (`.m`, `.mm`, `.objc`, `.obj-c`, `.objective-c`) · Swift (`.swift`) · Kotlin (`.kt`, `.kts`) · Shell (`.sh`, `.bash`, `.zsh`, `.ksh`, `.fish`, `.console`, `.shell`) · JSON (`.json`, `.jsonc`, `.json5`) · SQL (`.sql`, `.mysql`, `.pgsql`, `.sqlite`, `.sqlite3`, `.plsql`, `.tsql`, `.postgres`, `.postgresql`) · YAML (`.yaml`, `.yml`) · TOML (`.toml`) · Diff (`.diff`, `.patch`, `.udiff`) |
| Markup, stylesheets & docs (8) | HTML (`.html`, `.htm`, `.xhtml`) · XML (`.xml`, `.xsd`, `.xsl`, `.xslt`, `.svg`, `.plist`, `.rss`, `.atom`) · Vue (`.vue`) · Svelte (`.svelte`) · Astro (`.astro`) · Markdown (`.md`, `.markdown`, `README`) · CSS (`.css`) · SCSS/Sass/Less/Stylus (`.scss`, `.sass`, `.less`, `.styl`) |
| Systems & compiled (18) | Go (`.go`, `go.mod`, `go.sum`) · Zig (`.zig`, `.zon`) · Java (`.java`) · C# (`.cs`, `.csx`) · F# (`.fs`, `.fsx`, `.fsi`) · Scala (`.scala`, `.sc`) · Dart (`.dart`) · D (`.d`) · Nim (`.nim`, `.nims`) · Odin (`.odin`) · Crystal (`.cr`) · V (`.vsh`) · Pascal/Delphi (`.pas`, `.pp`, `.dpr`, `.dpk`, `.lpr`) · Fortran (`.f90`, `.f95`, `.f03`, `.f08`, `.f`, `.for`, `.ftn`) · Ada (`.adb`, `.ads`) · Assembly (`.asm`, `.s`) · Verilog/SystemVerilog (`.sv`, `.svh`, `.v`) · Solidity (`.sol`) |
| Functional (12) | Haskell (`.hs`, `.lhs`, `stack.yaml`) · Elm (`.elm`, `elm.json`) · OCaml (`.ml`, `.mli`) · ReasonML (`.re`, `.rei`) · ReScript (`.res`, `.resi`) · Elixir (`.ex`, `.exs`, `mix.exs`) · Erlang (`.erl`, `.hrl`, `rebar.config`) · Clojure (`.clj`, `.cljs`, `.cljc`, `.edn`) · Common Lisp (`.lisp`, `.lsp`, `.cl`, `.asd`) · Scheme (`.scm`, `.ss`, `.sld`) · Racket (`.rkt`, `.rktl`) · PureScript (`.purs`) |
| Scripting & dynamic (10) | Ruby (`.rb`, `.rake`, `.ru`, `.gemspec`, `Gemfile`, `Rakefile`) · PHP (`.php`, `.php3`, `.php4`, `.php5`, `.phtml`) · Perl (`.pl`, `.pm`, `.t`, `.ps1m`) · Lua (`.lua`, `.luau`) · R (`.r`, `.Rprofile`, `.Renviron`) · Julia (`.jl`) · Tcl (`.tcl`, `.tk`, `.itcl`) · GDScript (`.gd`, `.tscn`, `.tres`, `project.godot`) · Raku (`.raku`, `.rakumod`, `.pm6`, `.pl6`) · VHDL (`.vhd`, `.vhdl`) |
| Config, infra & typesetting (14) | Nix (`.nix`, `flake.lock`) · Terraform/HCL (`.tf`, `.tfvars`, `.hcl`) · Dockerfile (`Dockerfile`) · Make (`.mk`, `.makefile`, `.mak`, `Makefile`, `GNUmakefile`) · CMake (`.cmake`, `CMakeLists.txt`) · INI/Properties (`.ini`, `.cfg`, `.properties`, `.conf`, `.editorconfig`, `.gitconfig`, `.npmrc`) · dotenv (`.env`, `env`, `.env.example`, `.env.local`) · gitignore (`.gitignore`, `.gitattributes`, `.gitmodules`) · Protobuf (`.proto`) · GraphQL (`.graphql`, `.gql`) · Prisma (`.prisma`) · LaTeX (`.tex`, `.ltx`, `.sty`, `.cls`, `.bib`) · Typst (`.typ`) · Bazel/Starlark (`.bzl`, `.star`, `.bazel`, `BUILD`, `WORKSPACE`) |
| Prism family (4) | Prism (`.prism`, `.pri`) · PrismX (`.prismx`) · Facet (`.facet`, `Facet`) · Prism manifests (`prism.json`, `prism-package.json`) |

Files whose extension is not recognized fall back to a plain/generic lexer.

## Themes

Ember Darkroom is still the default theme. Gruv ships 35 built-in themes in `src/themes.blood`:

- **Dark:** Ember Darkroom, Tokyo Night, Catppuccin Mocha, Gruvbox Dark, Nord, Dracula, One Dark, Solarized Dark, Monokai Pro, Kanagawa, Everforest Dark, Rosé Pine, Night Owl, Ayu Mirage, GitHub Dark, Material Ocean, Synthwave '84, Vesper, Zenburn, Cobalt2, Poimandres, Flexoki Dark, Modus Vivendi, Cinder, Tidewater, Orchid Haze.
- **Light:** Catppuccin Latte, Gruvbox Light, One Light, Solarized Light, Rosé Pine Dawn, GitHub Light, Flexoki Light, Modus Operandi, Paper Lantern.

Switch themes from the Command Palette (`F1`, `Ctrl+Shift+P`, or `Alt+X`):

- Type `theme` to filter every `Theme: <name>` command. Highlighting or moving onto a theme command previews it live across the whole editor canvas, sidebar, popups, selection, syntax colors, and ribbon without saving it.
- Press `Enter` (or click the row) on a `Theme: <name>` command to commit and persist that theme. Move to a non-theme command, press `Esc`, or click outside the palette to cancel the preview and restore the previously committed theme. Saving the session while a preview is active keeps the committed theme, not the preview.
- `Theme: Next Theme` cycles through built-in and loaded custom themes.
- `Theme: Reload Custom Themes` rescans the custom theme directories without restarting Gruv.

The selected committed theme is persisted in the session file (`$XDG_CONFIG_HOME/gruv/session.json`, `~/.config/gruv/session.json`, or `GRUV_SESSION_FILE`) and restored on the next launch, including loaded custom themes.

### Custom themes

Drop `.json` files into any of these directories (all are scanned):

- `$XDG_CONFIG_HOME/gruv/themes` or `~/.config/gruv/themes` on Linux/BSD
- `~/Library/Application Support/gruv/themes` on macOS (and the config path above)
- `%APPDATA%\gruv\themes` on Windows
- `.gruv/themes` inside the current project root

Set `GRUV_THEMES_DIR=/path/to/dir` to scan a single directory instead. Each file is optional and invalid files are skipped; reload with `Theme: Reload Custom Themes` after editing. The file name becomes the theme id (`my-theme.json` → `custom-my-theme`). Directories listed in `custom_theme_dirs` in `settings.json` are scanned in addition to the standard search paths, and editing or resetting other settings never removes themes discovered from those standard paths.

Custom themes are completely self-contained by default, and can optionally inherit a built-in base:

```json
{
  "name": "My Custom Theme",
  "base": "ember-darkroom",
  "colors": {
    "bg": "#141821",
    "fg": "#E6EDF3",
    "accent": "#7AA2F7",
    "keyword": "#FF7B72",
    "string": "#A5D6FF",
    "comment": "#8B949E"
  }
}
```

```json
{
  "name": "My Scratch Theme",
  "type": "dark",
  "colors": {
    "bg": "#101014",
    "sidebar_bg": "#0C0C10",
    "fg": "#E8E8F0",
    "accent": "#8AB4F8",
    "keyword": "#C792EA",
    "string": "#A5D6A7",
    "number": "#F78C6C",
    "comment": "#6C7086"
  }
}
```

- `name` is shown in the palette command (`Theme: My Custom Theme`); it defaults to the file name.
- `base` is optional. When provided it accepts any built-in theme id or name (case-insensitive), and omitted colors inherit from that base palette. When omitted (or set to an unknown value), the theme starts from the neutral `blank_palette()` grayscale defaults instead of inheriting Ember Darkroom, so every color you omit stays neutral and every color you provide is applied directly.
- The explicit scratch markers `"base": "none"` (aliases: `"blank"`, `"raw"`, `"scratch"`) and `"from_scratch": true` remain supported and select the same neutral starting point.
- `colors` accepts every Palette field name: `bg`, `sidebar_bg`, `trail_bg`, `ribbon_bg`, `header_bg`, `cursor_line_bg`, `selection_bg`, `find_match_bg`, `lens_bg`, `hover_bg`, `active_pill_bg`, `sidebar_active_bg`, `sidebar_sel_bg`, `border`, `border_bright`, `scope_rail`, `scope_rail_hot`, `fg`, `fg_muted`, `fg_dim`, `fg_faint`, `line_no`, `line_no_active`, `accent`, `accent_soft`, `accent_fg`, `brass`, `sage`, `warning`, `danger`, `syn_keyword`, `syn_control`, `syn_function`, `syn_type`, `syn_string`, `syn_number`, `syn_const`, `syn_prop`, `syn_comment`, `syn_op`, `syn_punct`, and `syn_plain`. You can also place the same keys at the top level or group them under `ui` and `syntax`. Short aliases such as `keyword`, `function`, `type`, `string`, `number`, `constant`, `field`, `comment`, `operator`, `punctuation`, and `variable` are accepted too.
- Colors accept `#rgb`, `#rrggbb`, or `#rrggbbaa` (alpha is ignored).
- Setting `accent` also updates `syn_control` unless `control` is overridden separately. Unknown keys are ignored, so extra metadata is safe.

Copyable starting points live at `design/custom-theme.example.json` (optional built-in base inheritance) and `design/scratch-theme.example.json` (a complete base-free palette).

## Prerequisites & package resolution

These requirements apply when building from source (prebuilt release binaries have no runtime dependencies beyond a terminal and a Nerd Font for icons).

- Blood `0.0.25` installed at `~/.blood/bin/blood`.
- A C compiler (`clang` or `BLOOD_CC`).
- Local clone of the Blood repository at `~/blood` containing the `v0.0.25` git tag.

Because the installed compiler `0.0.25` checks against its own store vintage (which can differ from `~/blood` HEAD), Gruv pins `source: .Blood` dependencies and resolves them from the `v0.0.25` tags in your local `~/blood` git repository. Set these environment variables for every `blood` command:

```sh
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_PKG_ALLOW_LOCAL=1
export BLOOD_PKG_OFFICIAL_REPO="$HOME/blood"
```

## Build, run, and verify

```sh
blood check
blood test
blood lint
blood build -o ./gruv

# Run: opens a file in the current directory's workspace, or a directory as the workspace root.
./gruv path/to/file.blood
./gruv open path/to/folder

# Or run with no argument: restores the saved session (theme, open files, active tab, sidebar state).
# With no saved session yet, opens DESIGN.md (or docs/DESIGN.md) if present, else README.md.
./gruv

# CLI commands work without opening the editor (see Command line above).
./gruv --version
./gruv update --check
```

Blood discovers `src/` modules and `tests/` suites from the repository root. `blood test` includes real LSP roundtrip tests for `clangd` and Prism (handshake, diagnostics, completion, hover, go-to-definition, clean shutdown) that automatically skip when the corresponding server is not installed.

Gruv requires an interactive terminal (TTY) when launching the editor. Running the editor with stdin or stdout detached from a TTY prints a message to stderr and exits with code `2`; the non-editor CLI commands above do not require a TTY.

## Controls (M1)

### Unmodal editing (editor focus)

| Key | Action |
|---|---|
| Printable characters | Insert immediately (no mode switch) |
| `Enter` | Insert newline with auto-indent, or expand `{|}`, `(|)`, `[|]`, and `<tag>|</tag>` pairs onto indented lines (accepts completion while popup is open); inside a C/C++ `#define`, continues the macro with `\` and nested indentation, or ends it on a truly empty or auto-indented continuation line (extra whitespace keeps the macro active) |
| `Tab` | Insert indentation spaces (accepts highlighted completion while popup is open) |
| `Backspace` / `Delete` | Delete previous / next grapheme cluster, selection, or an empty pair `(|)` as one step |
| `Ctrl+Backspace` / `Ctrl+Delete` | Delete previous / next word |
| `←` `→` `↑` `↓` | Move caret (`Shift` extends selection, `Ctrl+←/→` word motion) |
| `Home` / `End` (`Ctrl+` for doc start/end) | First non-whitespace / line end (`Ctrl` toggles full document) |
| `PageUp` / `PageDown` | Move one page |
| `Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y` | Undo / redo / redo |
| `Ctrl+A` | Select all |
| `Ctrl+C` / `Ctrl+X` / `Ctrl+V` | Copy / cut / paste through the real OS clipboard when available (with internal clipboard and OSC 52 fallback); pasted text is sanitized |
| `Esc` | Close completion / hover / palette first, then collapse selection or clear status message |
| `Ctrl+S` | Save active buffer (C/C++ macro blocks are formatted automatically) |
| `Ctrl+W` | Close active buffer (press twice to discard unsaved changes; each Trail pill also has a clickable `×`) |
| `Ctrl+N` | Prompt for a new file name (on the Ribbon/sidebar) and create it on disk, then open it — works from code or sidebar focus, refuses to overwrite existing files, `Esc` cancels |
| `Alt+Tab` / `Alt+Shift+Tab` | Next / previous open buffer (`Ctrl+Tab` / `Ctrl+PageDown` / `Ctrl+PageUp` also switch) |
| `Ctrl+Q` | Quit (press twice when buffers have unsaved changes) |

### Switching between sidebar and editor

Switching focus never hides the sidebar; an accent `● focus` badge marks sidebar focus.

| Key | Action |
|---|---|
| `Ctrl+O` / `Alt+e` / `F6` | Toggle keyboard focus between sidebar and code (shows sidebar if hidden) |
| `Ctrl+T` / `Ctrl+Backtick` | Toggle the integrated terminal panel (works both to open/focus it and to hide it while the terminal is focused, starting a shell if needed) |
| `Ctrl+Shift+Backtick` | Restart the integrated terminal shell in place |
| `Ctrl+Alt+Down` / `Ctrl+Alt+Up` | Grow / shrink the terminal panel (also available from the Command Palette); drag the `↕` panel top border with the mouse to resize freely |
| `Alt+E` | Leave terminal focus and return to the editor (also toggles sidebar/code focus elsewhere) |
| `Alt+Left` / `Alt+Right` | Focus sidebar / focus code directionally |
| `F2` | Show / hide the sidebar panel |
| `Esc` (sidebar focused) | Clear filter first, then return focus to code |

### File sidebar (when focused)

| Key | Action |
|---|---|
| Type printable characters / `Backspace` | Fuzzy-filter the tree (`Backspace` on an empty filter deletes, see below) |
| `↑` `↓` `Home` `End` `PageUp` `PageDown` | Move selection |
| `←` / `→` | Collapse to parent / expand directory |
| `Enter` | Open file (clears filter, returns focus to code) or toggle directory |
| `Insert` or `Ctrl+N` | Create a new file in the selected folder (or parent folder of selected file) |
| `F4` | Rename the selected file |
| `F5` | Refresh the sidebar tree |
| `Delete` twice (or `Backspace` twice on empty filter) | Delete selected file, or an **empty** folder. First press arms a `del again?` badge; non-empty folders are never recursively deleted and the root is protected |
| `Esc` | Clear filter, then return focus to code |

### Auto-closing brackets, quotes & HTML tags

- Opening `(`, `[`, `{`, `"`, `'`, or `` ` `` inserts its closing partner and puts the caret inside (in code files; `'` is left plain in `.md`/`.txt`, and pairs are skipped inside `//` or `#` line comments).
- Typing a closing `)` `]` `}` or quote right before the matching auto-inserted character steps over it instead of duplicating it.
- Selecting text and pressing an opening character wraps the selection in a pair and keeps the wrapped text selected.
- `Backspace` between an empty pair removes both characters at once.
- `Enter` with the caret directly inside `()`, `[]`, `{}`, or `<tag></tag>` creates an indented body line and places the closing delimiter on its own line at the opening line's indent.
- In HTML-like files (`.html`, `.htm`, `.xhtml`, `.xml`, `.svg`, `.vue`, `.svelte`, `.jsx`, `.tsx`), typing `>` after a non-void opening tag inserts its `</tag>` and places the caret inside. Void elements (`area`, `base`, `br`, `col`, `embed`, `hr`, `img`, `input`, `link`, `meta`, `param`, `source`, `track`, `wbr`), self-closing `/>`, closing `</…>`, and comparisons like `a < b` are never closed. Use `HTML: Close Tag at Cursor` in the palette for an explicit close.
- In C, C++, and Objective-C files, `Enter` inside a `#define` macro adds the trailing continuation `\`, splits at the caret, and indents the next continuation line with brace-aware nesting. Pressing `Enter` on a truly empty or auto-generated indentation line ends the macro, removes the previous line's trailing `\`, and collapses trailing blank continuation lines; extra or tab-only whitespace keeps the macro active. Splitting an already-continued line keeps the following continuation chain intact, CRLF files stay CRLF, and literal or raw-string whitespace is preserved. A trailing `//` comment on a macro line is converted or split into closed `/* ... */` blocks before continuing so the next line stays active. Saving formats every `#define` block automatically: continuations get a canonical ` \`, lines align to the directive indent with brace-aware nesting and preserved relative indentation, and trailing spaces are removed. String-literal whitespace and comment alignment are preserved, while non-macro lines and `#define` text inside block comments, line comments, continued strings, and raw strings are not touched.

### Command Palette

Open with **`F1`**, **`Ctrl+Shift+P`**, or **`Alt+X`** (or any time via `App` commands).

| Key / Mouse | Action |
|---|---|
| Type characters / `Backspace` | Fuzzy-filter commands by title, group, or shortcut hint (selecting a `Theme: <name>` row previews it live) |
| `↑` `↓` / `Ctrl+P` / `Ctrl+N` / mouse wheel | Move selection (list scrolls to keep it visible; theme rows preview as selection moves) |
| `Enter` | Run highlighted command and close palette (commits and saves a previewed theme) |
| Click a row / click outside | Run clicked command / dismiss palette without running (cancels theme preview and restores the committed theme) |
| `Esc` | Dismiss palette (cancels theme preview and restores the committed theme) |

Included commands cover IntelliSense completion, hover docs, go to definition, next diagnostic, and LSP restart; sidebar focus/visibility/refresh; Quick Open; Find and Replace; HTML Close Tag; new/save/close file; toggle line comment; duplicate line/selection; undo/redo; select all; indent/outdent; next/previous buffer; terminal toggle/restart/grow/shrink; Show All Keybindings; Edit Keybindings; and Quit Gruv.

### Keybindings

| Key / Mouse | Action |
|---|---|
| `F8` or `View: Show All Keybindings` | Open the scrollable keybindings viewer (the same command palette entry works by keyboard or click) |
| `F9` or `App: Edit Keybindings` | Open the keybindings editor for the same registry, including terminal commands |
| `↑` `↓` / `Ctrl+P` / `Ctrl+N` / `PgUp` `PgDn` / mouse wheel | Move through the shortcut list, scrolling it into view; click a row to select |
| `Enter` (edit mode) | Capture the next chord sent to the selected entry (`Ctrl`/`Alt`/`Super` or a function key is required; `Esc` cancels capture) |
| `Delete` / `Backspace` (edit mode) | Unbind the selected entry |
| `r` (edit mode) | Restore the selected entry's default shortcut |
| `Esc` | Close capture first, then the overlay; clicking outside the box closes it |

Remapping a shortcut updates dispatch immediately, refreshes Command Palette hints, and clears conflicting bindings. Overrides persist in central settings and remain compatible with `$XDG_CONFIG_HOME/gruv/keybindings.json` (or `~/.config/gruv/keybindings.json` / `%APPDATA%\gruv\keybindings.json` / `.gruv/keybindings.json`; override with `GRUV_KEYBINDINGS_FILE`) and load on the next launch.

### Central settings

`F7` opens the Settings overlay. Every row edits the same live configuration stored in `settings.json`; changes apply immediately and save immediately, while `s` saves the current values and `r` re-reads the file from disk. Press `d` or `Delete` on any option row to reset only that option to its default. The overlay also includes `Keybindings` (opens the keybind editor), `Reload from disk`, and `Reset defaults` (restores every option and keybinding to default).

| Key / Mouse | Action |
|---|---|
| `↑` `↓` / `Ctrl+P` / `Ctrl+N` / wheel | Select a setting row (the box scrolls when needed) |
| `Enter` | Toggle a boolean, step a numeric setting, open a text prompt for theme/fonts/shell/theme dirs, or open Keybindings/Reload/Reset |
| `←` `→` | Adjust the selected theme, sidebar width, terminal height, editor indent, or toggle/cycle the current row |
| `d` / `Delete` | Reset the selected setting row to its default without touching other options |
| `r` / `s` | Reload `settings.json` from disk / save current values |
| `Esc` | Close the overlay (clicking outside also closes) |

The file supports `version`, `theme`, `app_font`, `editor_font`, `terminal_font`, `custom_theme_dirs`, `sidebar_visible`, `sidebar_width`, `terminal_height`, `terminal_shell`, `editor_indent`, `auto_close`, `auto_complete`, `lsp_enabled`, `nerd_fonts`, `keymap_mode` (`character` or `physical`), `discord_enabled`, `discord_client_id`, `discord_logo_asset`, and `keybinds` entries (`{ "id": "...", "chord": "..." }`). Omitted fields use defaults, `editor_indent: 0` means per-language indent, `terminal_height: 0` means automatic sizing, and an empty `theme` keeps the active default. `app_font` sets the base font family, `editor_font` overrides it while the code editor is focused, and `terminal_font` overrides it while the integrated terminal is focused; empty font fields fall back to the app font and then the terminal's configured default. On startup and focus changes Gruv emits OSC 50 (`ESC ] 50 ; family ST`) for the active region and restores the terminal font on exit when supported; terminals that do not implement OSC 50 ignore these sequences and keep their configured font. `custom_theme_dirs` adds extra theme directories on top of the standard search paths rather than replacing them. External changes are detected within 200 ms; malformed edits are reported without discarding the running configuration. `GRUV_SETTINGS_FILE` overrides the path for tests or portable setups.

#### Discord Rich Presence setup

Run `gruv discord` in a terminal for a guided, live-status walkthrough. It automatically installs `gruv-discord-logo.png` beside `settings.json` (normally `~/.config/gruv/gruv-discord-logo.png`) from the PNG embedded in the Gruv binary and prints the exact path and asset key to use. Starting the editor also refreshes that installed logo file.

1. Create an application named `Gruv` in the [Discord Developer Portal](https://discord.com/developers/applications) and copy its Application ID.
2. Under **Rich Presence → Art Assets**, upload the installed `gruv-discord-logo.png` shown by `gruv discord` (or `design/brand/gruv-discord-logo.png` from a source checkout) with the asset key `gruv_logo`.
3. In Gruv, press `F7` and set `Discord client ID` to that Application ID (leave `Discord activity` on). Alternatively set `discord_client_id` in `settings.json` or export `GRUV_DISCORD_CLIENT_ID`. The `Discord logo asset` row can point at a different uploaded key if needed.
4. Keep the Discord desktop app running locally. The activity shows `<workspace> · <language>`, `Coding by hand`, the `Gruv` logo image with `Gruv` as the editor/image label (and Discord application title), then clears when Gruv exits.

### LSP IntelliSense, diagnostics & docs

Gruv starts a language server automatically when you open a file whose extension has a mapping. Binaries are searched on `PATH` plus `~/.blood/bin`, `~/.cargo/bin`, `~/.npm-global/bin`, `~/.local/bin`, `/usr/local/bin`, and `/usr/bin`, so standard user installs are found without extra shell setup.

| Language(s) | Extensions | Server command Gruv runs |
|---|---|---|
| Blood | `.blood` | `blood lsp` |
| Python | `.py`, `.pyi` | `pyright-langserver --stdio` (fallback: `pylsp`, `basedpyright-langserver`) |
| Rust | `.rs` | `rust-analyzer` |
| C / C++ / Objective-C | `.c`, `.h`, `.cpp`, `.cc`, `.cxx`, `.hpp`, `.m`, `.mm` | `clangd --background-index --header-insertion=never` |
| HTML | `.html`, `.htm`, `.xhtml` | `vscode-html-language-server --stdio` |
| CSS / SCSS | `.css`, `.scss`, `.sass`, `.less`, `.styl` | `vscode-css-language-server --stdio` |
| JSON | `.json`, `.jsonc`, `.json5` | `vscode-json-language-server --stdio` |
| TypeScript / TSX / JavaScript / JSX | `.ts`, `.tsx`, `.js`, `.jsx`, `.mjs`, `.cjs` | `typescript-language-server --stdio` (install with `npm i -g typescript-language-server typescript`) |
| Markdown | `.md`, `.markdown` | `vscode-markdown-language-server --stdio` |
| Go | `.go` | `gopls` |
| Zig | `.zig`, `.zon` | `zls` |
| Lua | `.lua`, `.luau` | `lua-language-server` (fallback: `lua-lsp --stdio`) |
| Nix | `.nix` | `nil` (fallback: `nixd`) |
| Ruby | `.rb`, `.rake`, `.ru`, `.gemspec` | `ruby-lsp stdio` |
| Kotlin | `.kt`, `.kts` | `kotlin-language-server --stdio` |
| Swift | `.swift` | `sourcekit-lsp` |
| C# | `.cs`, `.csx` | `csharp-ls` |
| Haskell | `.hs`, `.lhs` | `haskell-language-server-wrapper --stdio` |
| OCaml | `.ml`, `.mli` | `ocamllsp` |
| Clojure | `.clj`, `.cljs`, `.cljc`, `.edn` | `clojure-lsp` |
| Elixir | `.ex`, `.exs` | `elixir-ls` |
| Erlang | `.erl`, `.hrl` | `erlang_ls` |
| Dart | `.dart` | `dart language-server` |
| PHP | `.php`, `.phtml` | `intelephense --stdio` |
| Vue | `.vue` | `vue-language-server --stdio` |
| Svelte | `.svelte` | `svelteserver --stdio` |
| Astro | `.astro` | `astro-ls --stdio` |
| TOML | `.toml` | `taplo lsp stdio` |
| Dockerfile | `Dockerfile` | `docker-langserver --stdio` |
| Terraform / HCL | `.tf`, `.tfvars`, `.hcl` | `terraform-ls serve` |
| LaTeX | `.tex`, `.ltx`, `.sty`, `.cls`, `.bib` | `texlab` |
| Typst | `.typ` | `tinymist` |
| SQL | `.sql`, `.mysql`, `.pgsql`, `.sqlite` | `sqls` |
| Scala | `.scala`, `.sc` | `metals` |
| GraphQL | `.graphql`, `.gql` | `graphql-lsp server -m stream` |
| Prism / PrismX / Facet / Prism manifests | `.prism`, `.pri`, `.prismx`, `.facet`, `Facet`, `prism.json`, `prism-package.json` | `prism lsp --quiet` (one shared server, per-document language ids `prism`, `prismx`, `facet`, `prism-manifest`) |

Servers run headlessly over stdio JSON-RPC with the workspace root set to the sidebar root; Gruv tracks dirty buffers with full-text `didChange` notifications, sends `didSave` when advertised, replies to `workspace/configuration` and `workspace/applyEdit` requests, and shuts children down cleanly on exit. If a server is not installed or exits unexpectedly, editing continues uninterrupted with local IntelliSense (and `LSP: Restart Language Server` retries after installing one).

Gruv does not gate features on the server name. It reads each server's initialize capabilities, saves `didSave` support, completion trigger characters and resolve properties, semantic-token legend, formatting/range/on-type support, rename prepare support, code-action/code-lens/document-link/inlay-hint resolve flags, diagnostic pull/workspace support, execute-command list, and every provider flag. Requests and response parsers are wired for the full capability set and work with any compliant server or future Prism/LSP release without code changes. For Prism family files, semantic tokens use the server's negotiated legend and position encoding (`utf-8`, `utf-16`, or `utf-32`); the manifest-driven language registry also supplies the `--languages` argument and per-document `languageId` when a workspace language manifest is present.

LSP commands in the Command Palette cover `Format Document`, `Find References`, `Document Symbols`, `Workspace Symbols`, `Code Actions`, `Signature Help`, `Expand Selection Range`, `Go to Type Definition`, `Go to Implementation`, `Highlight Occurrences`, `Rename Symbol`, `Folding Ranges`, `Document Links`, `Code Lenses`, `Inlay Hints`, `Workspace Diagnostics`, `Execute Server Command`, and `Inline Values`; results open in a keyboard/mouse-selectable popup where edits, commands, locations, and resolve actions apply in place. Rename sends `prepareRename` when advertised, and completion acceptance applies resolve-provided additional text edits.

| Key | Action |
|---|---|
| `Ctrl+Space` | Trigger IntelliSense completion manually (shows local keywords/buffer words immediately, refined by server results) |
| Typing identifier characters (2+ prefix) or `.` | Opens completion automatically (dismissed automatically on punctuation such as space, `>`, or `"`) |
| `↑` `↓` / `Ctrl+P` / `Ctrl+N` | Move completion selection |
| `Tab` / `Enter` or click row | Insert the selected completion, replacing the current word prefix (snippets stripped to plain text) |
| `Esc` | Dismiss completion popup, or the docs panel when it is open |
| Hover a symbol with the pointer | Show LSP documentation in a floating docs panel after a short dwell; scroll with `↑`/`↓`, `PageUp`/`PageDown`, `Home`/`End`, or the mouse wheel (`Esc` dismisses) |
| `F12` | Go to definition (opens target file if needed and places caret on the symbol) |

**Diagnostics:** servers' `publishDiagnostics` render as a red/accent `●` in the Spine gutter and an italic `▸ message` inline after the offending line. Run `Code: Jump to Next Diagnostic` from the Command Palette to move through them. The Ribbon shows `lsp: starting …` and `lsp: … ready` while servers come up.

### Quick Open, Find & Replace, Thumb Layer

- `Ctrl+P`: Quick Open file lens with fuzzy filtering, language icons, and `Enter` to open. (`Ctrl+Space` is now IntelliSense completion.)
- `Ctrl+F`: incremental find bar; `F3` next match; replace field in the bar; `Ctrl+R` (or `Alt+Enter` / `Ctrl+Enter` on replace field) replaces all matches in one undo step.
- Thumb layer (editor focus, `Alt` verbs): `Alt+W` grow selection / `Alt+Shift+W` or `Alt+S` shrink selection, `Alt+Y` yank (also writes OS clipboard), `Alt+D` cut, `Alt+C` change word/selection, `Alt+P` paste (prefers OS clipboard, sanitized), `Alt+R` rename identifier in buffer, `Alt+Up/Down` move lines up/down.

### Mouse & paste

- **Click Trail pill / `×`:** left-click switches to that buffer or closes it; hovering over the Trail Bar, dragging, releasing, and non-left buttons do nothing.
- **Click file in sidebar:** opens file and moves focus straight into the editor.
- **Click directory in sidebar:** expands/collapses it.
- **Click code:** places caret there (`Shift+click` extends selection).
- **Hover docs:** resting the pointer over a symbol asks the active language server for documentation and opens a scrollable floating docs panel nearby; keep the pointer inside the panel and use the mouse wheel, or scroll with `↑`/`↓`/`PageUp`/`PageDown`/`Home`/`End`. Clicking or typing outside dismisses it, as does `Esc`.
- **Mouse wheel:** scrolls the sidebar by 3 rows, the code viewport by 3 rows independently of the caret all the way to the document bounds, or the hover docs panel while the pointer is inside it.
- **Terminal paste (bracketed paste):** inserts as a single multi-line edit in code focus (ignored while the sidebar filter is focused). `Ctrl+V`/`Alt+P` additionally read the OS clipboard, with bracketed paste and Gruv's internal clipboard + OSC 52 as fallbacks when no native clipboard tool is available.

## Repository layout

```text
gruv/
├── .github/
│   └── workflows/
│       └── release.yml            build matrix, smoke tests, and release publish
├── docs/
│   └── DESIGN.md                  interaction spec, visual identity, roadmap
├── design/
│   ├── brand/                     logo lockups and app mark
│   │   ├── gruv-discord-logo.png
│   │   ├── logo.svg
│   │   ├── logo-light.svg
│   │   └── logo-mark.svg
│   ├── mockups/                   rendered cell-grid layout previews
│   │   ├── 01-calm.png
│   │   ├── 02-widen.png
│   │   ├── 03-columns.png
│   │   └── 04-lens.png
│   ├── tools/
│   │   └── render_mockups.py      regenerates design/mockups/*.png
│   ├── custom-theme.example.json
│   ├── scratch-theme.example.json
│   └── palette.json               Ember Darkroom color tokens
├── scripts/
│   ├── install.sh
│   ├── uninstall.sh
│   ├── install.ps1
│   └── uninstall.ps1
├── src/
│   ├── app.blood                  App state and input dispatch
│   ├── autoclose.blood            auto-closing pairs and tags
│   ├── buffer.blood               Buffer over ui.doc.Document
│   ├── clipboard.blood            cross-OS clipboard read/write with fallback
│   ├── cli.blood                  CLI parsing, help/info/themes output, and release updater
│   ├── cmacro.blood               C/C++ macro Enter continuation and save formatting
│   ├── commands.blood             Command Palette
│   ├── icons.blood                Nerd Font icon mapping
│   ├── keybinds.blood             Remappable shortcut registry, viewer/editor, persistence
│   ├── langs.blood                language registry
│   ├── lex_custom.blood           custom per-line lexer
│   ├── lsp.blood                  LSP specs and local IntelliSense
│   ├── lsp_client.blood           non-blocking capability-driven stdio LSP client
│   ├── main.blood                 entry point
│   ├── prism_lang.blood           dynamic Prism language manifest registry
│   ├── paint.blood                terminal.Grid painting
│   ├── palette.blood              Ember Darkroom token mapping
│   ├── semantic.blood             LSP semantic-token decoding and syntax overlay
│   ├── selection.blood            selection and comment toggling
│   ├── settings.blood             centralized settings JSON, reload, and overlay
│   ├── session.blood              JSON session persistence for theme/workspace
│   ├── sidebar.blood              file tree sidebar
│   ├── term_panel.blood           integrated terminal panel
│   └── themes.blood               built-in and custom themes
├── tests/
│   ├── app_tests.blood
│   ├── autoclose_tests.blood
│   ├── buffer_tests.blood
│   ├── clipboard_tests.blood
│   ├── cli_tests.blood
│   ├── cmacro_tests.blood
│   ├── features_tests.blood
│   ├── icons_tests.blood
│   ├── keybind_tests.blood
│   ├── langs_tests.blood
│   ├── paint_tests.blood
│   ├── prism_tests.blood
│   ├── reload_tests.blood
│   ├── semantic_tests.blood
│   ├── session_tests.blood
│   ├── settings_tests.blood
│   ├── sidebar_tests.blood
│   ├── term_tests.blood
│   └── themes_tests.blood
├── package.blood                  package manifest and entry declaration
├── package.lock                   pinned Blood package resolution
├── README.md
├── AGENTS.md
├── .gitattributes
└── .gitignore
```

## Source map

| File | Responsibility |
|---|---|
| `src/main.blood` | Entry point, capability `provide` block, CLI dispatch, editor non-TTY guard, `tui.Runtime` host loop, bracketed paste filter |
| `src/cli.blood` | CLI argument parser and dispatch helpers: help/version/info/themes/discord guide, platform asset selection, release URL fallback, SHA-256 sidecar verification, atomic self-update |
| `src/app.blood` | `App` state, layout constants, open/save/close/quit guards, key & mouse dispatch (Trail Bar only acts on left-button press), paste sanitizer |
| `src/clipboard.blood` | Native OS clipboard read/write for Linux/BSD (`wl-clipboard`, `xclip`, `xsel`), macOS (`pbpaste`/`pbcopy`), and Windows (`powershell`/`pwsh`), with internal/OSC 52 fallback |
| `src/buffer.blood` | `Buffer` wrapper over `ui.doc.Document`, selection/caret/grapheme motion, line cache, `syntax` checkpoints, custom lexer states, and semantic-token overlay |
| `src/langs.blood` | Registry of 84 built-in languages: extensions/filenames, lexer config, comment delimiters, indent, icon/color, keywords/types/constants |
| `src/lex_custom.blood` | Gruv's custom per-line lexer for markup, CSS, Markdown, and languages without a `pkg/syntax` grammar (nested block comments, multiline strings, tags/attributes, selectors) |
| `src/sidebar.blood` | `Sidebar` file tree, dot-folder filtering, symlink-dir resolution (`stat_follow_os`), filtering (`subseq_score` + top-k), scroll window |
| `src/icons.blood` | Language/special-file Nerd Font glyph and RGB color mapping, open/closed folder glyphs |
| `src/selection.blood` | Target-selection helpers for Thumb Layer verbs, language-aware line/block comment toggling |
| `src/paint.blood` | Direct `terminal.Grid` painting: sidebar, Trail Bar, context air, Spine + scope rail, code + syntax spans, integrated terminal panel, Ribbon |
| `src/palette.blood` | `Palette` color tokens, default `Palette {}` (Ember Darkroom), and `syntax.Tone` → style mapping |
| `src/themes.blood` | Built-in theme registry, palette construction, custom JSON theme parsing/loading (optional base inheritance and neutral base-free default), live palette preview/commit/cancel helpers |
| `src/session.blood` | Session JSON schema, config path resolution, save/restore of theme, open buffers, active tab, cursor/view and sidebar state (persists committed theme during previews) |
| `src/autoclose.blood` | Pair/quote auto-closing, type-over, selection wrapping, pair Backspace, smart `Enter`, HTML tag closing & void-tag rules |
| `src/cmacro.blood` | C/C++/Objective-C `#define` detection, macro-aware `Enter` continuations and indentation, automatic macro formatting on save, caret-preserving formatted replacement |
| `src/lsp.blood` | Multi-language server mapping & binary lookup (with fallbacks), local IntelliSense candidates from the language registry, completion filtering/acceptance, hover/diagnostic UI state |
| `src/lsp_client.blood` | Capability-driven stdio LSP client: JSON-RPC framing, negotiated UTF-8/16/32 positions & URIs, lifecycle and sync, semantic tokens, formatting/refactoring/rename/navigation/diagnostics/resolve requests, WorkspaceEdit apply, server requests and commands |
| `src/prism_lang.blood` | Prism language-manifest parsing, discovery/polling, dynamic `LangDef`/`LexCfg`/`LspSpec` routing, and `--languages` server arguments |
| `src/settings.blood` | Centralized `Settings` schema, platform/`GRUV_SETTINGS_FILE` path resolution, pretty JSON save, live apply/reload/polling, keybind mirroring, and Settings overlay keyboard/mouse handling |
| `src/discord.blood` | Non-blocking local Discord Rich Presence IPC over Unix sockets and Windows named pipes, activity payload builders, language/project labels, logo installation beside settings, reconnect backoff, ping/pong, clear and shutdown handling |
| `src/discord_logo.blood` | Embedded base64 payload, byte count, and SHA-256 of the 512px Gruv Discord Rich Presence logo |
| `src/semantic.blood` | LSP semantic-token legend mapping (standard, PrismX/Facet, future-name fallbacks), UTF-8/UTF-16/UTF-32 decoding, line lookup, and overlay over fallback syntax spans |
| `src/commands.blood` | Command Palette catalog, subsequence scoring, open/close, live theme preview sync, keyboard & execution dispatch, live keybind hints |
| `src/keybinds.blood` | Remappable keybind registry, chord parsing/formatting, viewer/editor state, mouse/keyboard navigation, rebound dispatch matching, JSON persistence |
| `src/term_panel.blood` | Integrated terminal: `TermHost` PTY lifecycle, shell resolution, VT snapshot painting, terminal key/mouse encoding, panel geometry and `App` terminal state |
| `tests/keybind_tests.blood` | Keybind registry coverage (terminal, resize and keybind commands), palette launch, painted viewer/editor, rebind/unbind/reset persistence, mouse navigation, Ctrl+T terminal hide/open and terminal command dispatch |
| `tests/features_tests.blood` | Feature tests: palette keys/mouse/filtering, LSP helpers & local completion, real `clangd` and Prism handshake/completion/hover/definition/diagnostics roundtrips, HTML burst Enter |
| `tests/cmacro_tests.blood` | C/C++ macro tests: Enter continuation/splitting/termination, whitespace-only and blank-line cleanup, indentation and brace nesting, string/raw-string/comment/digit-separator protection, CRLF/mixed endings, multiple macros and commented fake defines, automatic save formatting, caret/selection preservation, undo/redo, and non-C isolation |
| `tests/prism_tests.blood` | Prism manifest parsing/discovery/routing/polling tests plus real Prism capability roundtrips: formatting, symbols, references, signature, highlights, folding, inlay hints, rename, lenses/links/code actions/resolves, workspace diagnostics, commands, custom manifest language |
| `tests/settings_tests.blood` | Settings path resolution, partial JSON defaults, save/reload/invalid-file preservation, external polling, overlay keyboard/mouse edits, reset, keybind mirroring, startup load |
| `tests/discord_tests.blood` | Discord activity labels/payloads, Windows named-pipe candidates/override, project/language/custom Prism/plain-text resolution, truncation, embedded logo install/refresh, `gruv discord` guide output/status, and real local Unix IPC handshake/update/ping/clear/shutdown roundtrip |
| `tests/langs_tests.blood` | Language registry tests: 84-language uniqueness, path detection, Prism family metadata/icons/LSP specs, custom lexer tones/state, comment markers & block toggling, completion keywords |
| `tests/reload_tests.blood` | External disk-change polling, clean reload with caret preservation, dirty conflict retention, and stamp sync tests |
| `tests/semantic_tests.blood` | Semantic tone mapping, UTF-8/UTF-16/UTF-32 token decoding, and fallback-preserving overlay tests |
| `tests/term_tests.blood` | Terminal shell spec, panel geometry and resizing, key/paste encoding, snapshot rendering, and real PTY spawn/input/output roundtrip tests |
| `tests/clipboard_tests.blood` | OS clipboard preference/sanitization, missing-tool internal fallback, and copy/OSC 52 fallback tests |
| `tests/themes_tests.blood` | Theme registry uniqueness/default checks, live palette preview/cancel/commit and painted palette, custom JSON parsing/aliases/from-scratch mode, custom file loading/reload |
| `tests/session_tests.blood` | Session roundtrip (theme, open files, active tab, cursor/scroll, sidebar state), missing-file skipping, root mismatch theme restore, malformed session handling |
| `tests/cli_tests.blood` | CLI argument parsing/validation, help/metadata text, platform asset and release URL selection, repository/tag/base URL validation, SHA-256 sidecar parsing |
| `tests/*_tests.blood` | Headless unit and grid-rendering tests (`blood test`) |
| `design/brand/logo*.svg`, `design/brand/gruv-discord-logo.png` | Original Gruv logo lockups, app mark, and 512px Discord Rich Presence asset used in this README |
| `design/palette.json`, `design/custom-theme.example.json`, `design/scratch-theme.example.json` | Ember Darkroom tokens plus copyable base-inheriting and from-scratch custom theme starting points |
| `docs/DESIGN.md`, `design/mockups/*.png` | Interaction spec, visual identity, roadmap, and rendered layout previews |
| `scripts/install.*`, `scripts/uninstall.*` | Release download and source-build installers plus uninstallers for Unix and Windows |
| `.github/workflows/release.yml` | Builds, verifies, smoke-tests, and publishes Linux, macOS, and Windows release assets on pushes to `master` |

## Roadmap

- **M2 — Thumb Layer:** `Alt+w` structural widening ladder over a pure-Blood token/bracket/indent tree with ghost next-target corners on the Spine; `Alt+c/d/y/p/o/n/a` verbs; single-splice undo groups.
- **M3 — Peek Columns & Command Lens:** side-by-side live editable columns on shared documents linked by braille tethers; Command Lens with live background preview (chord to be assigned outside `Ctrl+Space`, which is now IntelliSense).
- **M4 — Language Intelligence:** inline LSP rename & code actions, rich snippet placeholders, symbol outline, and Intent Lens (`Alt+.`) on top of the existing LSP client.

---

<p align="center">
  <img src="design/brand/logo-mark.svg" alt="Gruv mark" width="44">
  <br>
  <sub>Built in <a href="https://github.com/anomalyco/blood">Blood</a> on <code>pkg/tui</code> · Default theme: Ember Darkroom</sub>
</p>
