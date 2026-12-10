-- Package name changed from `fff.nvim` to `fff`. If you installed fff.nvim before, clean with `:Lazy clean`
return {
  'dmtrKovalenko/fff',
  build = function()
    -- downloads a prebuilt binary or falls back to cargo build
    require('fff.download').download_or_build_binary()
  end,
  -- for nixos:
  -- build = "nix run .#release",
  opts = {
    debug = {
      enabled = false,
      show_scores = false,
    },
  },
  lazy = false, -- the plugin lazy-initialises itself
  keys = {
    {
      '<leader>f',
      function() require('fff').find_files() end,
      desc = 'FFFind files',
    },
    {
      '<leader>g',
      function() require('fff').live_grep() end,
      desc = 'LiFFFe grep',
    },
    {
      '<leader>w',
      function() require('fff').live_grep_under_cursor() end,
      mode = { 'n', 'x' },
      desc = 'Search current word / selection',
    },
  },
}
