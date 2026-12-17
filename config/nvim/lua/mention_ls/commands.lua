local skills = require "mention_ls.skills"
local builtins = require "mention_ls.builtins"
local uv = vim.uv

local TTL_MS = 10000
local cache = {} ---@type table<string, { at: number, commands: table[] }>

local M = {}

--- Folders of command files per harness: `prefix` is the namespace the harness adds to the file name.
---@param harness string
---@return { path: string, prefix: string }[]
local function command_dirs(harness)
    local cwd, home = vim.fn.getcwd(), vim.env.HOME
    local function dirs(prefix, ...)
        return vim.tbl_map(function(path)
            return { path = path, prefix = prefix }
        end, { ... })
    end
    if harness == "claude" then
        local list = dirs("", cwd .. "/.claude/commands", home .. "/.claude/commands")
        for _, plugin in ipairs(skills.plugin_dirs()) do
            list[#list + 1] = { path = plugin.path .. "/commands", prefix = plugin.prefix }
        end
        return list
    elseif harness == "codex" then
        return dirs("prompts:", cwd .. "/.codex/prompts", home .. "/.codex/prompts")
    elseif harness == "pi" then
        return dirs("", cwd .. "/.pi/prompts", (vim.env.PI_AGENT_DIR or (home .. "/.pi/agent")) .. "/prompts")
    end
    return dirs(
        "",
        cwd .. "/.omp/commands",
        cwd .. "/.omp/prompts",
        home .. "/.omp/agent/commands",
        home .. "/.omp/agent/prompts"
    )
end

local function scan(dir, commands, seen)
    local handle = uv.fs_scandir(dir.path)
    if not handle then
        return
    end
    while true do
        local entry = uv.fs_scandir_next(handle)
        if not entry then
            break
        end
        -- `_conventions.md` and dotfiles are helpers, not commands.
        local base = entry:match "^([^_.].*)%.md$"
        local path = dir.path .. "/" .. entry
        if base and uv.fs_stat(path) and not seen[dir.prefix .. base] then
            local name = dir.prefix .. base
            seen[name] = true
            local _, description = skills.read_frontmatter(path)
            commands[#commands + 1] = { name = name, description = description, kind = "command", path = path }
        end
    end
end

--- Commands the `/` menu offers for a harness: built-ins, command files, and skills where `/` invokes them.
--- Earlier sources win on a name clash: built-in, then project, then home.
---@param harness string
---@return { name: string, description: string, kind: "builtin"|"command"|"skill", path: string? }[]
function M.list(harness)
    local key = vim.fn.getcwd() .. "\0" .. vim.env.HOME .. "\0" .. harness
    local hit = cache[key]
    if hit and uv.now() - hit.at < TTL_MS then
        return hit.commands
    end
    local commands, seen = {}, {}
    for name, description in pairs(builtins[harness] or {}) do
        seen[name] = true
        commands[#commands + 1] = { name = name, description = description, kind = "builtin" }
    end
    for _, dir in ipairs(command_dirs(harness)) do
        scan(dir, commands, seen)
    end
    -- Codex invokes skills with `$`, not `/`.
    if harness ~= "codex" then
        for _, skill in ipairs(skills.list()) do
            local name = skills.insert_text(skill.name, harness):sub(2)
            if not seen[name] then
                seen[name] = true
                commands[#commands + 1] =
                    { name = name, description = skill.description, kind = "skill", path = skill.path }
            end
        end
    end
    table.sort(commands, function(a, b)
        return a.name < b.name
    end)
    cache[key] = { at = uv.now(), commands = commands }
    return commands
end

return M
