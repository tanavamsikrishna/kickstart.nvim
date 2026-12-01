--- On-demand Treesitter parser install, highlighting, and indent for each buffer.
---
--- Goose is registered on `User TSUpdate` (not in the nvim-treesitter registry).
---
--- On FileType, maps the filetype to parser(s) (special cases for svelte and
--- markdown), installs missing parsers, then starts highlighting. Skips empty
--- buftype, git/meta filetypes, files over 1 MB, and buffers with a line longer
--- than 1000 characters. Indentexpr is set when the parser has an indent query.

---@return string[] list of all needed parsers. The first one is the "main" parser
local function get_parsers(filetype)
  if filetype == 'svelte' then
    return { 'svelte', 'html', 'typescript', 'css', 'javascript', 'html_tags' }
  elseif filetype == 'markdown' then
    return { 'markdown', 'markdown_inline', 'html', 'latex', 'yaml' }
  elseif filetype == 'text' then
    return {}
  else
    local parser = vim.treesitter.language.get_lang(filetype) or filetype
    return { parser }
  end
end

---@param bufnr integer
---@param parser string
local function maybe_enable_indent(bufnr, parser)
  if vim.treesitter.query.get(parser, 'indents') then
    vim.bo[bufnr].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end
end

---@param parsers string[] A list of parsers to be installed if already not
---@param bufnr integer
---@param start boolean Whether to start treesitter syntax highlighting
local function install_load_and_start(parsers, bufnr, start)
  -- Start the Tree-sitter
  local async = require 'nvim-treesitter.async'
  local ts = require 'nvim-treesitter'
  async.arun(function()
    if not vim.api.nvim_buf_is_valid(bufnr) then return end

    local installation_needed = vim.tbl_filter(
      function(parser) return not vim.treesitter.language.add(parser) end,
      parsers
    )
    if #installation_needed > 0 then
      async.await(ts.install(installation_needed))
      vim.tbl_map(vim.treesitter.language.add, installation_needed)
    end
    if not vim.api.nvim_buf_is_valid(bufnr) then return end

    if start then vim.treesitter.start(bufnr) end
    maybe_enable_indent(bufnr, parsers[1])
  end)
end

return {
  'nvim-treesitter/nvim-treesitter',
  lazy = false,
  build = ':TSUpdate',
  branch = 'main',
  config = function()
    -- Goose is not in the nvim-treesitter registry. Parser sources live in
    -- aardappel/goose at tree-sitter/, and parser.c is not checked in, so
    -- TSInstall has to generate it. Queries are vendored: that directory also
    -- holds Helix queries, and nvim-treesitter's copy fails on the subdirectory.
    local goose_revision = 'a4b796d3b284458ce64167df5b876eb619a426cb'
    vim.api.nvim_create_autocmd('User', {
      pattern = 'TSUpdate',
      callback = function()
        require('nvim-treesitter.parsers').goose = {
          install_info = {
            url = 'https://github.com/aardappel/goose',
            location = 'tree-sitter',
            revision = goose_revision,
            generate = true,
            generate_from_json = false,
          },
          tier = 2,
        }
      end,
    })

    -- To install the required Tree-sitter parsers on demand
    local ts_manager_group =
      vim.api.nvim_create_augroup('TreesitterManager', { clear = true })
    vim.api.nvim_create_autocmd('FileType', {
      group = ts_manager_group,
      pattern = '*',
      callback = function(args)
        local bufnr = args.buf
        local ft = vim.bo[bufnr].filetype

        -- Ignore special buffers (Telescope, etc.)
        if ft == '' or vim.bo[bufnr].buftype ~= '' then return end

        -- Translate Filetype to Parser Name (e.g., help -> vimdoc)
        local necessary_parsers = get_parsers(ft)
        if #necessary_parsers == 0 then return end

        -- Skip list for common non-code or meta-filetypes
        local ignored_langs = { 'gitcommit', 'gitrebase', 'checkhealth', 'log' }
        if #necessary_parsers == 1 then
          for _, v in ipairs(ignored_langs) do
            if necessary_parsers[1] == v then return end
          end
        end

        -- Performance Check: Size Limit (1MB)
        local max_filesize = 1024 * 1024
        local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(bufnr))
        if ok and stats and stats.size > max_filesize then return end

        -- Performance Check: Long Line Check (Minified files)
        local lines = vim.api.nvim_buf_get_lines(bufnr, 0, 100, false)
        for _, line in ipairs(lines) do
          if #line > 1000 then return end
        end

        -- Prepare the required parsers
        install_load_and_start(necessary_parsers, bufnr, true)
      end,
    })
  end,
}
