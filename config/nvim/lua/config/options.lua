-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

if vim.env.SSH_CONNECTION or vim.env.SSH_TTY then
  local osc52 = require("vim.ui.clipboard.osc52")
  local contents = { { "" }, "v" }
  local function copy(lines, regtype)
    contents = { vim.deepcopy(lines), regtype }
    osc52.copy("+")(lines)
  end
  local function paste()
    -- Keep p local and instant; use the terminal's paste for the Mac clipboard.
    return vim.deepcopy(contents)
  end

  vim.g.clipboard = {
    name = "OSC 52 (SSH)",
    copy = { ["+"] = copy, ["*"] = copy },
    paste = { ["+"] = paste, ["*"] = paste },
    cache_enabled = 0,
  }
  vim.opt.clipboard = "unnamedplus"
end
