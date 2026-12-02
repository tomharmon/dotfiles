local ok, err = xpcall(function()
    local state = require("config.plugin_state")
    local action = vim.env.DOTFILES_NVIM_ACTION
    if action == "upgrade" then
        state.upgrade()
        state.capture()
    elseif action == "capture" then
        state.capture()
    elseif action == "reconcile" then
        state.reconcile()
    elseif action == "verify" then
        state.verify()
    else
        error("Unknown plugin action: " .. tostring(action))
    end
end, debug.traceback)
if not ok then
    vim.api.nvim_err_writeln(err)
    vim.cmd("cquit 1")
end
