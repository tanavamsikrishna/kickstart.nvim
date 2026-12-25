-- Mini.nvim: picker, floating file explorer, sessions, and surround.
--
-- `\` toggles the explorer; `|` reveals the current file in it.
-- `<leader>n` clears active notifications (history is kept).
-- Pickers sit directly on free `<leader>` leaves (`<leader>k`, `<leader>D`,
-- …); `/` and `?` remain Vim search. Picker/explorer use Mini defaults
-- (fuzzy matching, default float window); only `trash` behaviour
-- from the previous explorer is kept (`permanent_delete = false`).

return {
  {
    'nvim-mini/mini.nvim',
    lazy = false,
    config = function()
      -- session management
      require('mini.sessions').setup { directory = '', autoread = true }
      -- icons for pickers (LSP symbols in mini.extra) and blink.cmp
      require('mini.icons').setup {}
      -- notifications
      require('mini.notify').setup {
        window = { max_width_share = 0.5, winblend = 0 },
      }
      -- picker; sets vim.ui.select and provides :Pick
      local MiniPick = require 'mini.pick'
      MiniPick.setup {
        window = {
          config = function()
            local height = math.floor(0.618 * vim.o.lines)
            local width = math.floor(0.8 * vim.o.columns)
            return {
              anchor = 'NW',
              height = height,
              width = width,
              row = math.floor(0.5 * (vim.o.lines - height)),
              col = math.floor(0.5 * (vim.o.columns - width)),
            }
          end,
        },
      }

      MiniPick.registry.buffers = function()
        local items, cwd = {}, vim.fn.getcwd()
        for _, buf_info in ipairs(vim.fn.getbufinfo()) do
          if buf_info.listed == 1 then
            local name = vim.fs.relpath(cwd, buf_info.name) or buf_info.name
            table.insert(
              items,
              { text = name, bufnr = buf_info.bufnr, _lastused = buf_info.lastused }
            )
          end
        end

        table.sort(items, function(a, b) return a._lastused > b._lastused end)

        local show = function(buf_id, items_to_show, query)
          MiniPick.default_show(buf_id, items_to_show, query, { show_icons = true })
        end
        local opts = { source = { name = 'Buffers', items = items, show = show } }
        return MiniPick.start(opts)
      end

      -- extra pickers (keymaps, diagnostics, commands, oldfiles, LSP)
      require('mini.extra').setup {}
      -- global vim.ui.input; must precede mini.files, which saves the current
      -- vim.ui.input at setup and restores it when the explorer closes
      local MiniInput = require 'mini.input'
      MiniInput.setup {
        handlers = {
          key = function(state, key)
            if key == vim.keycode '<C-a>' then
              state.caret = 1
            elseif key == vim.keycode '<M-f>' then
              return MiniInput.default_key(state, vim.keycode '<S-Right>')
            elseif key == vim.keycode '<M-b>' then
              return MiniInput.default_key(state, vim.keycode '<S-Left>')
            elseif key == vim.keycode '<M-BS>' then
              return MiniInput.default_key(state, vim.keycode '<C-w>')
            end
            return MiniInput.default_key(state, key)
          end,
          -- Some terminals render the default '▏' caret double-cell, leaving a
          -- blank cell after it mid-text; ASCII '|' has unambiguous width
          view = MiniInput.gen_view.floatwin {
            to_chunks = function(state, max_width)
              local winborder =
                vim.fn.exists('+winborder') == 0 and '' or vim.o.winborder
              local no_border = winborder == 'none'
              return MiniInput.state_to_chunks(state, max_width, {
                include_prompt = no_border,
                include_hint = no_border,
                symbol_caret = '|',
              })
            end,
          },
        },
      }
      -- file explorer; deletes go to the mini trash, not permanent
      require('mini.files').setup { options = { permanent_delete = false } }
      -- surround: `sa`/`sd`/`sr` (`sf`/`sF` find, `sh` highlight)
      require('mini.surround').setup {}
    end,
    keys = {
      {
        '\\',
        function()
          local files = require 'mini.files'
          if files.close() == nil then files.open() end
        end,
        desc = 'Explorer toggle',
      },
      {
        '|',
        function()
          local path = vim.api.nvim_buf_get_name(0)
          require('mini.files').open(path ~= '' and path or nil)
        end,
        desc = 'Explorer current file reveal',
      },
      {
        '<leader>n',
        function() require('mini.notify').clear() end,
        desc = 'Clear notifications',
      },
      {
        '<leader>k',
        function() require('mini.extra').pickers.keymaps() end,
        desc = 'Search Keymaps',
      },
      {
        '<leader>D',
        function() require('mini.extra').pickers.diagnostic() end,
        desc = 'Search Diagnostics (all buffers)',
      },
      {
        '<leader>r',
        function() require('mini.pick').builtin.resume() end,
        desc = 'Search Resume',
      },
      {
        '<leader>.',
        function() require('mini.extra').pickers.oldfiles() end,
        desc = 'Search Recent Files ("." for repeat)',
      },
      {
        '<leader>c',
        function() require('mini.extra').pickers.git_files { scope = 'modified' } end,
        desc = 'Find Git changes',
      },
      {
        '<leader>C',
        function() require('mini.extra').pickers.commands() end,
        desc = 'Search Commands',
      },
      {
        '<leader><leader>',
        function() require('mini.pick').registry.buffers() end,
        desc = 'Find existing buffers',
      },
    },
  },
}
