# Point ~/.config/nvim at this repo. External tools (LSPs, formatters, linters)
# are installed by machine manifests (Brewfile, mise, etc),
# # not from this config.
# /bin/ln: PATH may be GNU ln, which rejects macOS -h.
/bin/ln -sfh $env.FILE_PWD ~/.config/nvim
print $"(ansi red)Neovim setup also needs a nerd font installed(ansi reset)"

# Vendored Goose highlight query. Upstream keeps Helix queries in the same
# directory, so nvim-treesitter cannot copy that folder.
let goose_highlights = $env.FILE_PWD | path join queries/goose/highlights.scm
gh repo read-file tree-sitter/queries/highlights.scm --repo aardappel/goose --clobber --output $goose_highlights
