vim.opt.runtimepath:prepend(vim.fn.getcwd())

local mention = require "mention_ls"
local failures = 0

local function check(actual, expected, label)
    if actual == expected then
        return
    end
    failures = failures + 1
    io.stderr:write(string.format("FAIL %s: expected %q, got %q\n", label, expected, actual))
end

local function show(ctx)
    return ctx and (ctx.trigger .. ":" .. ctx.query .. ":" .. ctx.start_col) or "nil"
end

check(show(mention.context("@", 1)), "@::0", "bare @")
check(show(mention.context("see @src/fo", 11)), "@:src/fo:4", "@ with path")
check(show(mention.context("/com", 4)), "/:com:0", "slash at line start")
check(show(mention.context("  /com", 6)), "/:com:2", "slash after indentation")
check(show(mention.context("see /com", 8)), "nil", "slash inside a sentence")
check(show(mention.context("src/foo", 7)), "nil", "slash inside a path")
check(show(mention.context("@src/fo", 7)), "@:src/fo:0", "slash inside an @ query")
check(show(mention.context("run $co", 7)), "$:co:4", "$ with query")
check(show(mention.context("(@foo", 5)), "@:foo:1", "@ after parenthesis")
check(show(mention.context("mail a@b.com", 12)), "nil", "@ inside a word")
check(show(mention.context("cost x$y", 8)), "nil", "$ inside a word")
check(show(mention.context("@foo bar", 8)), "nil", "cursor after the mention")

local root = vim.fn.tempname()
local project, home = root .. "/project", root .. "/home"

local function write(path, lines)
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.fn.writefile(lines, path)
end

local function skill(base, dir, name, description)
    write(("%s/%s/SKILL.md"):format(base, dir), { "---", "name: " .. name, "description: " .. description, "---", "body" })
end

write(project .. "/a/b/c/deep.lua", { "return" })
write(project .. "/ignored.log", { "x" })
write(project .. "/.gitignore", { "*.log" })
skill(project .. "/.claude/skills", "review", "review", "Project review")
skill(project .. "/.claude/skills", ".trash/old", "old", "Trashed")
write(project .. "/.claude/skills/synced/notes.txt", { "no skill file" })
skill(home .. "/.agents/skills", "review", "review", "Home review")
skill(home .. "/.agents/skills", "deploy", "deploy", "Deploy it")
vim.fn.mkdir(home .. "/.claude/skills", "p")
vim.uv.fs_symlink(home .. "/.agents/skills/deploy", home .. "/.claude/skills/deploy")
skill(home .. "/.codex/skills", "banner", "banner", "Codex banner")
skill(home .. "/.pi/agent/skills", "rebase", "rebase", "Pi rebase")
skill(home .. "/.omp/agent/skills", "audit", "audit", "Omp audit")
skill(home .. "/.claude/plugins/cache/dir/design/1.0/skills", "critique", "critique", "Plugin critique")
skill(home .. "/.claude/plugins/cache/dir/off/1.0/skills", "hidden", "hidden", "Disabled plugin")
write(project .. "/.claude/commands/deliver.md", { "---", "description: Ship the branch", "---", "body" })
write(home .. "/.claude/commands/_helper.md", { "no command" })
write(home .. "/.claude/plugins/cache/dir/design/1.0/commands/polish.md", { "---", "description: Polish the UI", "---" })
write(home .. "/.pi/agent/prompts/standup.md", { "---", "description: Write the standup", "---" })
write(home .. "/.codex/prompts/fix.md", { "---", "description: Fix the failing test", "---" })
write(home .. "/.claude/settings.json", { '{"enabledPlugins":{"design@dir":true,"off@dir":false}}' })
write(home .. "/.claude/plugins/installed_plugins.json", {
    vim.json.encode {
        version = 2,
        plugins = {
            ["design@dir"] = { { installPath = home .. "/.claude/plugins/cache/dir/design/1.0" } },
            ["off@dir"] = { { installPath = home .. "/.claude/plugins/cache/dir/off/1.0" } },
        },
    },
})

vim.env.HOME = home
vim.env.CLAUDE_CODE_ENTRYPOINT = nil
vim.cmd.cd(project)

local buf = vim.api.nvim_create_buf(true, false)
vim.api.nvim_buf_set_name(buf, project .. "/prompt.md")
local client_id = vim.lsp.start({ name = "mention_ls", cmd = mention.cmd, root_dir = project }, { bufnr = buf })
local client = vim.lsp.get_client_by_id(client_id)

local function complete(line)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { line })
    local response = client:request_sync("textDocument/completion", {
        textDocument = { uri = vim.uri_from_bufnr(buf) },
        position = { line = 0, character = #line },
    }, 5000, buf)
    return response and response.result and response.result.items or {}
end

local function labels(items)
    return table.concat(
        vim.tbl_map(function(i)
            return i.label
        end, items),
        ","
    )
end

local files = complete "see @deep"
check(labels(files), "a/b/c/deep.lua", "deep file found")
check(files[1].textEdit.newText, "@a/b/c/deep.lua", "file edit text")
check(files[1].textEdit.range.start.character, 4, "file edit starts at @")
check(files[1].textEdit.range["end"].character, 9, "file edit ends at cursor")
check(labels(complete "@ignored"), "", "gitignored file hidden without a git repo")

check(
    labels(complete "$"),
    "audit,banner,deploy,design:critique,rebase,review",
    "skills from every harness, plugin skills prefixed, duplicates, trash and disabled plugins skipped"
)
local review = complete "use $rev"
check(labels(review), "review", "skill filtered by query")
check(review[1].textEdit.newText, "$review", "skill edit text without a known harness")
check(review[1].textEdit.range.start.character, 4, "skill edit starts at $")
check(review[1].documentation.value:find("Project review", 1, true) ~= nil, true, "project skill wins over home skill")
check(labels(complete "plain text"), "", "no completion without a trigger")

local function insert_text_in(name)
    vim.api.nvim_buf_set_name(buf, project .. "/" .. name)
    return complete("$rev")[1].textEdit.newText
end

check(insert_text_in "pi-extension-editor-1.md", "/skill:review", "pi buffer inserts /skill:name")
check(insert_text_in "prompt.omp.md", "/skill:review", "omp buffer inserts /skill:name")
check(insert_text_in "claude-prompt-1.md", "/review", "Claude Code temp file inserts /name")
vim.env.CLAUDE_CODE_ENTRYPOINT = "cli"
check(insert_text_in "prompt.md", "/review", "Claude Code environment inserts /name")

local function menu(line)
    local items = complete(line)
    return labels(items), items
end

vim.env.MENTION_HARNESS = nil
vim.env.CLAUDE_CODE_ENTRYPOINT = nil
check(menu "/com", "", "no slash menu without a harness")
vim.env.CLAUDE_CODE_ENTRYPOINT = "cli"
local names, claude = menu "/compact"
check(names, "compact,autocompact", "Claude built-in, fuzzy")
check(claude[1].labelDetails.description, "Free up context by summarizing the conversation", "built-in description")
check(claude[1].textEdit.newText, "/compact", "built-in edit text")
local ship, ship_items = menu "/deliv"
check(ship, "deliver", "project command from .claude/commands")
check(ship_items[1].labelDetails.description, "Ship the branch", "command description")
check(menu "/polish", "design:polish", "plugin command")
check(menu "/helper", "", "underscore files are not commands")
local rev, rev_items = menu "/review"
check(rev, "review,code-review,security-review,ultrareview", "built-in wins over a skill with the same name")
check(rev_items[1].detail, "builtin", "built-in kind")
local deploy, deploy_items = menu "/deploy"
check(deploy, "deploy", "Claude skill")
check(deploy_items[1].detail .. "," .. deploy_items[1].labelDetails.description, "skill,Deploy it", "skill kind and description")
check(menu "/design:crit", "design:critique", "plugin skill")

vim.api.nvim_buf_set_name(buf, project .. "/pi-editor-1.md")
check(menu "/standup", "standup", "pi prompt template")
check(menu "/skill:rebase", "skill:rebase", "pi skill")
check(menu "/scoped", "scoped-models", "pi built-in")

vim.env.MENTION_HARNESS = "codex"
check(menu "/prompts:fix", "prompts:fix", "Codex prompt")
check(menu "/init", "init", "Codex built-in")
check(menu "/banner", "", "Codex skills use $, not /")

client:stop(true)

if failures > 0 then
    vim.cmd "cquit 1"
end
print "mention_ls: PASS"
vim.cmd "qa!"
