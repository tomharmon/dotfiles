local M = {}

local function read(path)
    if vim.fn.filereadable(path) == 1 then
        return table.concat(vim.fn.readfile(path), "\n")
    end
end

local function write(path, content)
    vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
    local temporary = path .. ".tmp." .. vim.uv.hrtime()
    assert(vim.fn.writefile(vim.split(content, "\n", { plain = true }), temporary) == 0)
    assert(vim.uv.fs_rename(temporary, path))
end

local function backup(path)
    local current = read(path)
    if current then
        write(path .. ".before-dotfiles." .. os.time() .. "." .. vim.uv.hrtime(), current)
    end
end

function M.prepare(force)
    local config = vim.env.DOTFILES_NVIM_SOURCE or vim.fn.stdpath("config")
    local state = vim.fn.stdpath("state")
    local canonical = assert(read(config .. "/lazy-lock.json"), "Missing dotfiles lazy-lock.json")
    local lock = vim.json.decode(canonical)
    for name, pin in pairs(lock) do
        assert(type(pin.commit) == "string" and #pin.commit == 40 and pin.commit:match("^%x+$"),
            "Invalid plugin commit: " .. name)
    end
    local working = state .. "/lazy-lock.json"
    local marker = state .. "/dotfiles-lazy-lock.sha256"
    local hash = vim.fn.sha256(canonical)
    if force or read(working) == nil or read(marker) ~= hash then
        if read(working) ~= canonical then
            backup(working)
            write(working, canonical)
        end
        write(marker, hash)
    end

    -- Extras are inventory; news, migration metadata, and other local settings are not.
    local baseline = vim.json.decode(assert(read(config .. "/lazyvim.json")))
    local extras_hash = vim.fn.sha256(vim.json.encode(baseline.extras))
    local settings_path = state .. "/lazyvim.json"
    local extras_marker = state .. "/dotfiles-lazyvim-extras.sha256"
    if read(settings_path) == nil then
        write(settings_path, vim.json.encode(baseline))
    elseif force or read(extras_marker) ~= extras_hash then
        local settings = vim.json.decode(assert(read(settings_path)))
        if not vim.deep_equal(settings.extras, baseline.extras) then
            backup(settings_path)
            settings.extras = baseline.extras
            write(settings_path, vim.json.encode(settings))
        end
    end
    write(extras_marker, extras_hash)
    vim.g.lazyvim_json = settings_path
    return working, lock
end

function M.bootstrap(path, pin)
    if vim.uv.fs_stat(path) then
        return
    end
    local function git(args)
        local result = vim.fn.system(args)
        assert(vim.v.shell_error == 0, "lazy.nvim bootstrap failed: " .. result)
    end
    git({ "git", "clone", "--filter=blob:none", "--no-checkout", "https://github.com/folke/lazy.nvim.git", path })
    git({ "git", "-C", path, "checkout", "--detach", pin })
end

function M.reconcile()
    M.prepare(true)
    -- Lazy caches its lock in memory; refresh it after replacing the writable copy.
    local lock = require("lazy.manage.lock")
    lock._loaded = false
    require("lazy").restore({ wait = true })
    M.verify()
end

function M.verify()
    local pins = vim.json.decode(assert(read((vim.env.DOTFILES_NVIM_SOURCE or vim.fn.stdpath("config")) .. "/lazy-lock.json")))
    local plugins = require("lazy.core.config").plugins
    for name, pin in pairs(pins) do
        local plugin = plugins[name]
        if plugin and not plugin._.is_local then
            local commit = vim.trim(vim.fn.system({ "git", "-C", plugin.dir, "rev-parse", "HEAD" }))
            assert(vim.v.shell_error == 0 and commit == pin.commit, "Plugin pin not restored: " .. name)
        end
    end
end

function M.upgrade()
    require("lazy").update({ wait = true })
    local plugins = require("lazy.core.config").plugins
    for name, plugin in pairs(plugins) do
        for _, task in ipairs(plugin._.tasks or {}) do
            assert(not task:has_errors(), "Plugin update failed: " .. name)
        end
    end
end

function M.capture()
    local destination = assert(vim.env.DOTFILES_NVIM_EXPORT, "Set DOTFILES_NVIM_EXPORT to the dotfiles checkout") .. "/config/nvim"
    local working = assert(read(vim.fn.stdpath("state") .. "/lazy-lock.json"))
    local lock = vim.json.decode(working)
    for name, pin in pairs(lock) do
        assert(#pin.commit == 40 and pin.commit:match("^%x+$"), "Invalid plugin commit: " .. name)
    end
    local baseline = vim.json.decode(assert(read(destination .. "/lazyvim.json")))
    local settings = vim.json.decode(assert(read(vim.g.lazyvim_json)))
    baseline.extras = settings.extras
    write(destination .. "/lazy-lock.json", working)
    write(destination .. "/lazyvim.json", vim.json.encode(baseline))
end

return M
