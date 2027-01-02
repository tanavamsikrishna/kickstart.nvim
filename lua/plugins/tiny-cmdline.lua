return {
  'rachartier/tiny-cmdline.nvim',
  config = function()
    vim.o.cmdheight = 0
    require('vim._core.ui2').enable()
    require('tiny-cmdline').setup {
      on_reposition = require('tiny-cmdline').adapters.blink,
      border = 'rounded',
      native_dialogs = false,
      stack_dialog = true,
    }
  end,
}
