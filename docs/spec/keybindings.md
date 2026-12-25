# Keybinding spec

How this config assigns keys. Lua maps are the runtime source of truth; this
file is the design contract. If they drift, change one of them on purpose.

This is not Neovim's, kickstart's, or a plugin's default layout. Prefixes have
meanings; new maps must fit those meanings.

## Prefixes

| Prefix | Means | Use for |
| --- | --- | --- |
| `g` | go to | Jump to a location or pick a symbol to jump to |
| `m` | modify | Semantic edits: comment, rename, code action, extract, … |
| `[` / `]` | prev / next | Adjacent instance of the same thing (diagnostic, hunk, textobject) |
| `<leader>` (`Space`) | command | Git, debug, toggles, diagnostics, pickers |
| `<localleader>` (`,`) | this buffer | Format, copy path / context |
| `F1`–`F7` | debugger | Session control (continue, step, UI) |

`g` and `m` are parallel single-letter prefixes. Other operator grammar
stays with the plugin or Vim: `sa`/`sd`/`sr` surround (`sf`/`sF` find,
`sh` highlight; mini.surround defaults, replacing builtin `s`), `y`/`p`
yank/put.

Vim `m{letter}` (set mark) is unused here. `M` stays “cursor to middle of
window.” Operator-pending `m` (e.g. `dma` delete-to-mark) is unmapped.
`f`/`F`/`t`/`T` stay builtin find/till-char (Flash char mode is
disabled). `S` is Flash jump (`n`/`x`/`o`). `j` is not a prefix; `jj` is the count-aware display-line
motion. `J` stays join. `/` and `?` stay Vim search. `d/foo`, `dj`, and `dma`
stay Vim motions.

## Rules

1. **`g` is go-to only.** If it does not land the cursor on a target (or open a
   picker whose job is to jump), it does not belong on `g`.
2. **`m` is modify only.** Semantic edits, including comments. Not navigation.
3. **A key is either a leaf or a prefix, never both.** Mapping `gr` as
   references forbids `gra`/`grr`/…. Mapping `ma` as code action forbids
   `ma*` maps. `mc`/`mb` *are* prefixes (comment operators + `mcc`/`mbc`).
   `S` is a leaf (Flash jump): do not add `S*` maps.
   `/` is a leaf (Vim search).
   `<leader>v` is a leaf: do not add `<leader>v*` maps later.
4. **Prefer an existing group.** `<leader>` pickers, `<leader>h` git hunk,
   `<leader>t` toggle. Semantic edits go under `m`, not a new `<leader>`
   cluster. A new `<leader>` letter is a prefix only if it will have more
   than one map.
5. **Always set `desc`.** Buffer-local for LSP and git-hunk maps.
6. **`nowait` on a leaf that used to be a prefix** (or might become one).
7. **Before adding a map:** `:verbose nmap <keys>`, `<leader>k` (keymap picker),
   and the tables below. Do not override a builtin unless the spec already
   accepts that trade.

## Go-to (`g`)

LSP maps are buffer-local on `LspAttach`. Flash jump is `S` (`n`, `x`, `o`),
not under `g`.

| Keys | Action |
| --- | --- |
| `gd` | Definition |
| `gD` | Declaration |
| `gr` | References |
| `gi` | Implementation |
| `gt` | Type definition |
| `go` | Document symbols |
| `gw` | Workspace symbols (live query) |

`gw` sends the picker prompt as the `workspace/symbol` query. An empty query
is not used: ty returns nothing for it, so a dump-all picker never opens on
Python.

Neovim's global `gra`/`gri`/`grn`/`grr`/`grt`/`grx` are deleted so `gr` is a
leaf. Builtin `gc`/`gcc` are deleted so `g` is not a comment prefix. `K`
stays hover (Neovim LSP default).

Accepted builtin overrides on LSP buffers: `gd`/`gD` (declaration), `gr`
(virtual replace), `gi` (last insert), `gt` (next tab), `go` (byte offset),
`gw` (format). Tabs are not a navigation model here.
`gj`/`gk` stay display-line motions; arrows still use them when wrap
is on. Flash char-mode is disabled; `f`/`F`/`t`/`T`/`;`/`,` stay builtin.

## Modify (`m`)

| Keys | Action | Modes |
| --- | --- | --- |
| `ma` | Code action | `n`, `x` (`LspAttach`) |
| `mr` | Rename | `n` (`LspAttach`) |
| `mc{motion}` / `mcc` | Linewise comment | also `mco` / `mcO` / `mcA` |
| `mb{motion}` / `mbc` | Blockwise comment | |

Comments stay operators so `mcip` / `mc3j` work. Future extract / inline maps
go here (`me`, …).

## Other commands

| Keys | Action | Modes |
| --- | --- | --- |
| `<leader>d` | Diagnostic float | `n` |
| `<leader>q` | Diagnostic loclist | `n` |
| `S` | Flash jump | `n`, `x`, `o` |
| `<leader>v` | Visual: syntax node (Flash) | `n`, `x` |
| `<localleader>f` | Format buffer | `n` |

Format is style, not a semantic edit, so it stays on `<localleader>`.

## Pickers (direct `<leader>` leaves)

Pickers sit directly on free `<leader>` leaves — no intermediate prefix
letter — so each is two keys. Not every map is a literal jump (keymaps,
commands, resume). Precise go-to (definition) stays on `g`. Flash jump
is `S`. `/` and `?` are Vim search. Operator-pending `j` (`dj`, `mc3j`)
stays a motion. Word search is fff `<leader>w`, not mini.pick.

| Keys | Action |
| --- | --- |
| `<leader>f` | Files |
| `<leader>c` | Git changes |
| `<leader>C` | Commands |
| `<leader>g` | Grep (plain, regex, fuzzy, definition) |
| `<leader>w` | Grep word / selection (fff) |
| `<leader>.` | Recent files |
| `<leader>k` | Keymaps |
| `<leader>D` | Diagnostics (all buffers) |
| `<leader>r` | Resume last picker |
| `<leader><leader>` | Buffers |

## Other `<leader>` groups

| Keys | Group / action |
| --- | --- |
| `<leader>h*` | Git hunk (stage, reset, preview, blame, diff, quickfix) |
| `<leader>t*` | Toggle (`tb` blame, `tw` word diff) |
| `<leader>b` / `<leader>B` | Breakpoint / conditional breakpoint |
| `<leader>u` | Undo tree |
| `<leader>p` | Yank history |
| `<leader>n` | Clear notifications |

## Prev / next

| Keys | Action |
| --- | --- |
| `[d` / `]d` | Diagnostic |
| `[c` / `]c` | Git hunk |
| `[[` / `]]` | Function/class start |
| `[]` / `][` | Function/class end |
| `{` / `}` | Parameter / call / assignment / statement start |
| `[p` / `]p` | Put linewise with indent |

## `<localleader>` and the rest

| Keys | Action |
| --- | --- |
| `<localleader>f` | Format buffer |
| `<localleader>y` | Copy with filepath / filetype context |
| `\` | Explorer toggle |
| `\|` | Explorer reveal current file |
| `<C-h/j/k/l>` | Window focus |
| `<Esc>` | Clear search highlight (`n`); also exits some plugin UIs |
| `F5` / `F1` / `F2` / `F3` / `F7` | Debug continue / step into / over / out / UI |

## Adding a map

1. Classify it: go-to, modify, jump-with-picker, prev/next, command,
   this-buffer, operator, debugger. Semantic edits (including comments): `m`.
   Jumps to a target: `g`. Flash jump is already `S`. Pickers: direct
   `<leader>` leaves (no new prefix letter).
   In-buffer search: `/`/`?`.
   Syntax-node visual: `<leader>v` (not a `v…` chord).
2. Pick the prefix for that class. If none fits, that is a design change — edit
   this file first, then the Lua.
3. Check collisions (`:verbose nmap`, `<leader>k`, this file).
4. Set `desc`. LSP/git: `{ buffer = ... }`. Leaf-vs-prefix: `nowait` if needed.
