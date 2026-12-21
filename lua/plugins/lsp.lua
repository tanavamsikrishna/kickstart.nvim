--- Language Server Protocol client: attach keymaps, capabilities, and server enablement.
---
--- Two specs: optional `lazydev.nvim` for this config's Lua (gated by
--- `vim.g.lazydev_enabled`), and `nvim-lspconfig`. Clears Neovim's global
--- `gr*` LSP defaults so `gr` is a leaf (references), not a prefix.
--- On `LspAttach`, `g*` is go-to only (definition/references/symbols via
--- MiniExtra pickers); rename and code action live on `m*` (modify).
--- Broadcasts blink.cmp capabilities and enables the
--- servers listed here. Python attaches both `ty` and `ruff`; ruff's
--- hover/completion capabilities are cleared so ty owns those. Virtual
--- diagnostic text is off; `<leader>d` opens the float.

return {
  {
    -- `lazydev` configures Lua LSP for your Neovim config, runtime, and plugins
    -- used for completion, annotations, and signatures of Neovim APIs
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        -- Load `luvit` types when the `vim.uv` word is found
        { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
      },
      enabled = function(_) return vim.g.lazydev_enabled == true end,
    },
  },
  {
    -- Main LSP Configuration
    'neovim/nvim-lspconfig',
    dependencies = {

      -- Allows extra capabilities provided by `blink.cmp`
      'saghen/blink.cmp',
    },
    config = function()
      -- Neovim 0.11+ maps gra/gri/grn/grr/grt/grx globally, which makes `gr`
      -- a prefix instead of firing our references map. Go-to lives on g*
      -- below; modify on m*.
      -- See :help lsp-defaults-disable and :help gr-default.
      pcall(vim.keymap.del, { 'n', 'x' }, 'gra')
      for _, lhs in ipairs { 'gri', 'grn', 'grr', 'grt', 'grx' } do
        pcall(vim.keymap.del, 'n', lhs)
      end

      -- Brief aside: **What is LSP?**
      --
      -- LSP is an initialism you've probably heard, but might not understand what it is.
      --
      -- LSP stands for Language Server Protocol. It's a protocol that helps editors
      -- and language tooling communicate in a standardized fashion.
      --
      -- In general, you have a "server" which is some tool built to understand a particular
      -- language (such as `gopls`, `lua_ls`, `rust_analyzer`, etc.). These Language Servers
      -- (sometimes called LSP servers, but that's kind of like ATM machines) are standalone
      -- processes that communicate with some "client" - in this case, Neovim!
      --
      -- LSP provides Neovim with features like:
      --  - Go to definition
      --  - Find references
      --  - Autocompletion
      --  - Symbol Search
      --  - and more!
      --
      -- Thus, Language Servers are external tools that must be installed separately from
      -- Neovim. This is where `mason` and related plugins come into play.
      --
      --  This function gets run when an LSP attaches to a particular buffer.
      --    That is to say, every time a new file is opened that is associated with
      --    an lsp (for example, opening `main.rs` is associated with `rust_analyzer`) this
      --    function will be executed to configure the current buffer

      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          -- NOTE: Remember that Lua is a real programming language, and as such it is possible
          -- to define small helper and utility functions so you don't have to repeat yourself.
          --
          -- In this case, we create a function that lets us more easily define mappings specific
          -- for LSP related items. It sets the mode, buffer and description for us each time.
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(
              mode,
              keys,
              func,
              { buffer = event.buf, desc = 'LSP: ' .. desc }
            )
          end

          -- Rename the variable under your cursor.
          --  Most Language Servers support renaming across files, etc.
          map('mr', vim.lsp.buf.rename, 'Rename')

          -- Execute a code action, usually your cursor needs to be on top of an error
          -- or a suggestion from your LSP for this to activate.
          map('ma', vim.lsp.buf.code_action, 'Code Action', { 'n', 'x' })

          -- WARN: This is not Goto Definition, this is Goto Declaration.
          --  For example, in C this would take you to the header.
          map('gD', vim.lsp.buf.declaration, 'Goto Declaration')

          -- Find references for the word under your cursor.
          -- nowait: if anything later remaps gr*, still fire this immediately.
          vim.keymap.set(
            'n',
            'gr',
            function() require('mini.extra').pickers.lsp { scope = 'references' } end,
            {
              buffer = event.buf,
              desc = 'LSP: Goto References',
              nowait = true,
            }
          )

          -- Jump to the implementation of the word under your cursor.
          -- Useful when your language has ways of declaring types without an actual implementation.
          map(
            'gi',
            function() require('mini.extra').pickers.lsp { scope = 'implementation' } end,
            'Goto Implementation'
          )

          -- Jump to the definition of the word under your cursor.
          -- This is where a variable was first declared, or where a function is defined, etc.
          -- To jump back, press <C-t>.
          map(
            'gd',
            function() require('mini.extra').pickers.lsp { scope = 'definition' } end,
            'Goto Definition'
          )

          -- Fuzzy find all the symbols in your current document.
          --  Symbols are things like variables, functions, types, etc.
          map(
            'go',
            function() require('mini.extra').pickers.lsp { scope = 'document_symbol' } end,
            'Goto Open Document Symbols'
          )

          -- Workspace symbols. Live query, not a dump of every symbol:
          -- ty returns nothing for an empty workspace/symbol query, so the
          -- non-live scope never opens a picker on Python. Lua LS does answer
          -- that query, which is why dump-all only appeared to work there.
          map(
            'gw',
            function()
              require('mini.extra').pickers.lsp { scope = 'workspace_symbol_live' }
            end,
            'Goto Workspace Symbols'
          )

          -- Jump to the type of the word under your cursor.
          --  Useful when you're not sure what type a variable is and you want to see
          --  the definition of its *type*, not where it was *defined*.
          map(
            'gt',
            function() require('mini.extra').pickers.lsp { scope = 'type_definition' } end,
            'Goto Type Definition'
          )

          -- Showing & navigating diagnostics
          vim.diagnostic.config { virtual_text = false }
          map(
            '<leader>d',
            vim.diagnostic.open_float,
            'Show Diagnostic on the current line'
          )
          local function _jump_to_target_diagnostic(target_diagnostic)
            if target_diagnostic then
              vim.diagnostic.jump { diagnostic = target_diagnostic }
            end
          end
          map(
            ']d',
            function() _jump_to_target_diagnostic(vim.diagnostic.get_next()) end,
            'Next Diagnostic'
          )
          map(
            '[d',
            function() _jump_to_target_diagnostic(vim.diagnostic.get_prev()) end,
            'Previous Diagnostic'
          )
        end,
      })

      -- LSP servers and clients are able to communicate to each other what features they support.
      --  By default, Neovim doesn't support everything that is in the LSP specification.
      --  When you add `blink.cmp`, `luasnip`, etc. Neovim now has *more* capabilities.
      --  So, we create new capabilities with `blink.cmp`, and then broadcast that to the servers.
      local capabilities = require('blink.cmp').get_lsp_capabilities(nil, true)
      -- Sets capabilities for EVERY server globally
      vim.lsp.config('*', { capabilities = capabilities })
      -- ty owns Python hover and completion; ruff still lints and offers code actions.
      vim.lsp.config('ruff', {
        ---@param client vim.lsp.Client
        on_init = function(client)
          client.server_capabilities.hoverProvider = false
          client.server_capabilities.completionProvider = nil
        end,
      })
      -- Compiler is the language server: `goose lsp` on PATH.
      -- A buffer outside a git repo is its own program, so fall back to its directory.
      vim.lsp.config('goose', {
        cmd = { 'goose', 'lsp' },
        filetypes = { 'goose' },
        root_dir = function(bufnr, on_dir)
          local name = vim.api.nvim_buf_get_name(bufnr)
          on_dir(vim.fs.root(bufnr, { '.git' }) or vim.fs.dirname(name))
        end,
      })
      vim.lsp.config('dprint', {
        cmd = { 'dprint', 'lsp' },
        filetypes = { 'json5' },
        -- Without this, dprint lsp returns no formatting when the project has
        -- no dprint.json(c); the global config is used instead. Local still wins.
        init_options = { useGlobalConfig = true },
        -- No marker found → nil root; the global config above still formats.
        root_markers = {
          'dprint.json',
          '.dprint.json',
          'dprint.jsonc',
          '.dprint.jsonc',
        },
      })
      vim.lsp.enable {
        'cssls',
        'dprint',
        'fish_lsp',
        'goose',
        'jsonls',
        'lua_ls',
        'marksman',
        'nim_langserver',
        'nushell',
        'ruff',
        'rust_analyzer',
        'svelte',
        'tombi',
        'ty',
        'typos_lsp',
        'vtsls',
        'zls',
      }
    end,
  },
}
