--- Label-based jump and Treesitter selection (flash.nvim).
---
--- `S` jumps (`n`, `x`, `o`).
--- `<leader>v` selects a syntax node. Char mode is disabled so builtin
--- `f`/`F`/`t`/`T`/`;`/`,` find-char motions stay Vim's.

---@type Flash.Config
local config_options = {
  modes = {
    char = {
      -- Disabled: builtin f/F/t/T/;/, stay plain find-char motions.
      enabled = false,
    },
    treesitter = {
      label = { style = 'overlay' },
    },
  },
}

return {
  'folke/flash.nvim',
  event = 'VimEnter',
  opts = config_options,
  keys = {
    {
      '<leader>v',
      function() require('flash').treesitter() end,
      mode = { 'n', 'x' },
      desc = 'Select syntax node',
    },
    {
      'S',
      function() require('flash').jump() end,
      mode = { 'n', 'x', 'o' },
      desc = 'Jump to location',
    },
  },
  config = function(_, opts)
    require('flash').setup(opts)
    vim.api.nvim_set_hl(
      0,
      'FlashLabel',
      { bg = '#b16286', fg = '#fbf1c7', bold = true }
    )
  end,
}
