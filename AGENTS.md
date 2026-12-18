# Repository Guidelines

Neovim 0.13 config, no distro. Code style and layout follow the
`nvim-config` skill (NormalNvim-derived); load it before editing any file
here.

## Layout

- `init.lua`: leaders, guarded module loader, load order.
- `lua/config/`: options, lazy (plugin manager), autocmds (fires the
  `User File`, `User GitFile`, `User Deferred` load events), keymaps (one
  central maps table), util (shared helpers), ui (toggles), icons, and
  feature helpers (taskwarrior, mdlinks, todo, marks, ...).
- `lua/plugins/<category>.lua`: one narrow category per file, no
  subdirectories. `.bak` files are disabled specs; leave them alone.
- `.stylua.toml` (79 columns), `selene.toml` + `vim.yml`,
  `lazy-lock.json` (managed by lazy.nvim, never hand-edited).

## Rules

- Native 0.13 features before plugins; specs stay portable to `vim.pack`
  (plain `opts`, no plugin `keys`, no cross-file opts merging, no
  `VeryLazy`).
- `defaults.lazy = true`; eager plugins carry a why-comment.
- All keymaps live in `lua/config/keymaps.lua`; plugin keys are guarded
  with `util.is_available`.

## Checks

- `nvim --headless +qa` prints nothing on stderr.
- `stylua --check <touched files>`; `selene <touched files>` when
  installed.
- `:checkhealth lazy` shows no new errors.
- Plugin installs and updates (`:Lazy sync`, `:Lazy update`, Mason) are
  run by the user.

## Commits

- Conventional Commits scoped to the touched module
  (`plugins/lsp`, `config/keymaps`); only when the user asks.
- Include `lazy-lock.json` when plugin versions change.
