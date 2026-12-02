-- Run: nvim --headless -u NONE -i NONE -l tests/neovim-clipboard.lua
local options = vim.fn.getcwd() .. "/config/nvim/lua/config/options.lua"
local original_connection, original_tty = vim.env.SSH_CONNECTION, vim.env.SSH_TTY
local original_osc52 = package.loaded["vim.ui.clipboard.osc52"]
local original_clipboard, original_option = vim.g.clipboard, vim.o.clipboard

local ok, err = xpcall(function()
  local writes = {}
  package.loaded["vim.ui.clipboard.osc52"] = {
    copy = function(register)
      assert(register == "+")
      return function(lines)
        writes[#writes + 1] = vim.deepcopy(lines)
      end
    end,
  }

  vim.env.SSH_CONNECTION, vim.env.SSH_TTY = nil, nil
  vim.g.clipboard, vim.o.clipboard = nil, ""
  dofile(options)
  assert(vim.g.clipboard == nil and vim.o.clipboard == "", "Local clipboard must stay unchanged")

  for _, variable in ipairs({ "SSH_CONNECTION", "SSH_TTY" }) do
    vim.env[variable] = "test"
    dofile(options)
    assert(vim.o.clipboard == "unnamedplus")
    assert(vim.g.clipboard.name == "OSC 52 (SSH)")
    assert(vim.deep_equal(vim.g.clipboard.paste["+"](), { { "" }, "v" }))

    for _, register in ipairs({ "+", "*" }) do
      for _, regtype in ipairs({ "v", "V", "\0223" }) do
        local lines = { "first", "second", "" }
        vim.g.clipboard.copy[register](lines, regtype)
        assert(vim.deep_equal(writes[#writes], lines))
        lines[1] = "changed"
        local pasted = vim.g.clipboard.paste[register]()
        assert(vim.deep_equal(pasted, { { "first", "second", "" }, regtype }))
        pasted[1][1] = "changed again"
        assert(vim.g.clipboard.paste[register]()[1][1] == "first")
      end
    end
    vim.env[variable] = nil
  end

  vim.fn.setreg("+", { "provider integration" }, "V")
  assert(vim.deep_equal(writes[#writes], { "provider integration", "" }))
  assert(vim.fn.getreg("+") == "provider integration\n")
  assert(vim.fn.getregtype("+") == "V")
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "normal yank" })
  vim.cmd("normal! yy")
  assert(vim.deep_equal(writes[#writes], { "normal yank", "" }))
  vim.cmd("normal! p")
  assert(vim.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "normal yank", "normal yank" }))
end, debug.traceback)

vim.env.SSH_CONNECTION, vim.env.SSH_TTY = original_connection, original_tty
package.loaded["vim.ui.clipboard.osc52"] = original_osc52
vim.g.clipboard, vim.o.clipboard = original_clipboard, original_option
assert(ok, err)
print("PASS: local clipboard unchanged; SSH OSC 52 copies and cached pastes preserve register types")
