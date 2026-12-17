local uv = vim.uv

local TTL_MS = 10000
local cache = {} ---@type table<string, { at: number, skills: table[] }>

local M = {}

--- Skill roots in priority order: project roots win over home roots when names collide.
function M.roots()
    local cwd, home = vim.fn.getcwd(), vim.env.HOME
    local pi_agent = vim.env.PI_AGENT_DIR or (home .. "/.pi/agent")
    return {
        cwd .. "/.claude/skills",
        cwd .. "/.agents/skills",
        cwd .. "/.codex/skills",
        cwd .. "/.pi/skills",
        cwd .. "/.omp/skills",
        home .. "/.claude/skills",
        home .. "/.agents/skills",
        home .. "/.codex/skills",
        pi_agent .. "/skills",
        home .. "/.omp/agent/skills",
    }
end

--- Skill roots of the Claude Code plugins that settings.json enables, with the `plugin:` name prefix.
---@return { path: string, prefix: string }[]
function M.plugin_dirs()
    local function read_json(path)
        local ok, lines = pcall(vim.fn.readfile, path)
        local decoded = ok and select(2, pcall(vim.json.decode, table.concat(lines, "\n")))
        return type(decoded) == "table" and decoded or {}
    end
    local claude = vim.env.HOME .. "/.claude"
    local enabled = read_json(claude .. "/settings.json").enabledPlugins
    local installed = read_json(claude .. "/plugins/installed_plugins.json").plugins
    local roots = {}
    for key, on in pairs(type(enabled) == "table" and enabled or {}) do
        local install = type(installed) == "table" and installed[key]
        local path = type(install) == "table" and type(install[1]) == "table" and install[1].installPath
        if on == true and type(path) == "string" then
            roots[#roots + 1] = { path = path, prefix = key:match "^[^@]+" .. ":" }
        end
    end
    table.sort(roots, function(a, b)
        return a.prefix < b.prefix
    end)
    return roots
end

local function unquote(value)
    return (value:gsub("^[\"'](.*)[\"']$", "%1"))
end

---@return string? name, string description
function M.read_frontmatter(path)
    local ok, lines = pcall(vim.fn.readfile, path, "", 20)
    if not ok or lines[1] ~= "---" then
        return nil, ""
    end
    local name, description
    for i = 2, #lines do
        if lines[i] == "---" then
            break
        end
        name = name or lines[i]:match "^name:%s*(.-)%s*$"
        description = description or lines[i]:match "^description:%s*(.-)%s*$"
    end
    description = description and unquote(description) or ""
    if description == ">" or description == "|" then
        description = ""
    end
    return name and name ~= "" and unquote(name) or nil, description
end

local function scan(root, skills, seen, prefix)
    local handle = uv.fs_scandir(root)
    if not handle then
        return
    end
    while true do
        local entry = uv.fs_scandir_next(handle)
        if not entry then
            break
        end
        local dir = root .. "/" .. entry
        local file = dir .. "/SKILL.md"
        -- fs_stat follows symlinks, so linked skill directories count.
        if entry:sub(1, 1) ~= "." and uv.fs_stat(file) then
            local name, description = M.read_frontmatter(file)
            name = (prefix or "") .. (name or entry)
            if not seen[name] then
                seen[name] = true
                skills[#skills + 1] = { name = name, description = description, path = file }
            end
        end
    end
end

---@return { name: string, description: string, path: string }[]
function M.list()
    local key = vim.fn.getcwd() .. "\0" .. vim.env.HOME
    local hit = cache[key]
    if hit and uv.now() - hit.at < TTL_MS then
        return hit.skills
    end
    local skills, seen = {}, {}
    for _, root in ipairs(M.roots()) do
        scan(root, skills, seen)
    end
    for _, plugin in ipairs(M.plugin_dirs()) do
        scan(plugin.path .. "/skills", skills, seen, plugin.prefix)
    end
    table.sort(skills, function(a, b)
        return a.name < b.name
    end)
    cache[key] = { at = uv.now(), skills = skills }
    return skills
end

local INSERT = { claude = "/%s", pi = "/skill:%s", omp = "/skill:%s" }
local HARNESSES = { claude = true, codex = true, pi = true, omp = true }

--- Harness that opened this buffer as its external editor. nil when unknown.
--- Each harness names its editor temp file; Claude Code also exports CLAUDE_CODE_ENTRYPOINT (not CLAUDECODE) to the editor.
---@param bufnr integer
---@return "claude"|"codex"|"pi"|"omp"|nil
function M.harness(bufnr)
    -- Harnesses that leave no signal (Codex) are chosen by exporting MENTION_HARNESS.
    local forced = vim.env.MENTION_HARNESS
    if HARNESSES[forced] then
        return forced
    end
    local name = vim.fs.basename(vim.api.nvim_buf_get_name(bufnr))
    if name:match "%.omp%.md$" then
        return "omp"
    elseif name:match "^pi%-extension%-editor%-" or name:match "^pi%-editor%-" then
        return "pi"
    elseif name:match "^claude%-prompt%-" or vim.env.CLAUDE_CODE_ENTRYPOINT then
        return "claude"
    end
end

--- Text that invokes a skill in the harness prompt. Codex syntax (`$name`) is the fallback.
---@param name string
---@param harness string?
function M.insert_text(name, harness)
    return (INSERT[harness] or "$%s"):format(name)
end

return M
