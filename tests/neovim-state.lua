local root = vim.fn.getcwd()
local source = root .. "/config/nvim"
local temporary = vim.fn.tempname()
local config, state, data = temporary .. "/config", temporary .. "/state", temporary .. "/data"
local original_stdpath, original_system = vim.fn.stdpath, vim.fn.system
local original_lazy, original_module = package.loaded["lazy"], package.loaded["config.plugin_state"]
local original_json, original_rtp = vim.g.lazyvim_json, vim.o.rtp
local options, restored
local a, b, c = string.rep("a", 40), string.rep("b", 40), string.rep("c", 40)
local function write(path, value)
    vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
    assert(vim.fn.writefile({ vim.json.encode(value) }, path) == 0)
end
local function read(path)
    return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
end
local function pins(commit)
    return { ["lazy.nvim"] = { branch = "main", commit = a }, example = { branch = "main", commit = commit } }
end
local ok, err = xpcall(function()
    for _, path in ipairs(vim.fn.globpath(source, "**/*.lua", false, true)) do
        assert(loadfile(path))
    end
    write(config .. "/lazy-lock.json", pins(a))
    write(config .. "/lazyvim.json", { extras = {}, news = { baseline = true }, version = 8 })
    vim.fn.mkdir(data .. "/lazy/lazy.nvim", "p")
    vim.fn.stdpath = function(kind)
        return ({ config = config, state = state, data = data })[kind] or original_stdpath(kind)
    end
    local module = dofile(source .. "/lua/config/plugin_state.lua")
    package.loaded["config.plugin_state"] = module
    package.loaded["lazy"] = {
        setup = function(value) options = value end,
        restore = function(args) assert(args.wait); restored = true end,
        update = function(args) assert(args.wait) end,
    }
    package.loaded["lazy.manage.lock"] = { _loaded = true }
    package.loaded["lazy.core.config"] = { plugins = { example = { dir = "/example", _ = {} } } }
    dofile(source .. "/lua/config/lazy.lua")
    assert(options.lockfile == state .. "/lazy-lock.json")
    assert(read(options.lockfile).example.commit == a)
    assert(vim.fn.filewritable(options.lockfile) == 1)
    assert(not options.checker.enabled)

    -- A local upgrade survives restarts until pins change or reconcile is requested.
    write(options.lockfile, pins(b))
    write(vim.g.lazyvim_json, { extras = { "local-extra" }, news = { seen = "local" }, custom = true, version = 8 })
    dofile(source .. "/lua/config/lazy.lua")
    assert(read(options.lockfile).example.commit == b)
    assert(read(vim.g.lazyvim_json).extras[1] == "local-extra")

    -- A later deployment refreshes existing machines, not only fresh state.
    write(config .. "/lazy-lock.json", pins(c))
    write(config .. "/lazyvim.json", { extras = { "repo-extra" }, news = {}, version = 8 })
    dofile(source .. "/lua/config/lazy.lua")
    assert(read(options.lockfile).example.commit == c)
    local settings = read(vim.g.lazyvim_json)
    assert(settings.extras[1] == "repo-extra" and settings.news.seen == "local" and settings.custom)
    assert(#vim.fn.glob(options.lockfile .. ".before-dotfiles.*", false, true) == 1)
    local backups = #vim.fn.glob(options.lockfile .. ".before-dotfiles.*", false, true)
    dofile(source .. "/lua/config/lazy.lua")
    assert(#vim.fn.glob(options.lockfile .. ".before-dotfiles.*", false, true) == backups)

    write(options.lockfile, pins(b))
    local calls = {}
    vim.fn.system = function(command)
        calls[#calls + 1] = command
        return c .. "\n"
    end
    module.reconcile()
    assert(restored and not package.loaded["lazy.manage.lock"]._loaded)
    assert(read(options.lockfile).example.commit == c)
    assert(read(vim.g.lazyvim_json).custom)
    assert(not read(config .. "/lazyvim.json").custom)

    module.bootstrap(temporary .. "/bootstrap", a)
    assert(calls[#calls][1] == "git" and calls[#calls][4] == "checkout")
    assert(calls[#calls][6] == a)

    vim.env.DOTFILES_NVIM_EXPORT = temporary .. "/repo"
    write(temporary .. "/repo/config/nvim/lazyvim.json", { extras = {}, news = { kept = true }, version = 8 })
    module.capture()
    assert(read(temporary .. "/repo/config/nvim/lazy-lock.json").example.commit == c)
    assert(read(temporary .. "/repo/config/nvim/lazyvim.json").news.kept)
    assert(not read(temporary .. "/repo/config/nvim/lazyvim.json").custom)

    write(config .. "/lazy-lock.json", pins("unpinned"))
    assert(not pcall(module.prepare))
end, debug.traceback)
vim.fn.stdpath, vim.fn.system = original_stdpath, original_system
package.loaded["lazy"], package.loaded["config.plugin_state"] = original_lazy, original_module
package.loaded["lazy.manage.lock"], package.loaded["lazy.core.config"] = nil, nil
vim.env.DOTFILES_NVIM_EXPORT = nil
vim.g.lazyvim_json, vim.o.rtp = original_json, original_rtp
vim.fn.delete(temporary, "rf")
assert(ok, err)
print("Neovim fresh/existing pins, reconcile, bootstrap, capture, and settings preservation passed")
