local M = {}

function M.is_plugin_registered(name)
  local ok, lazy_config = pcall(require, 'lazy.core.config')
  return ok and lazy_config.plugins[name] ~= nil
end

return M
