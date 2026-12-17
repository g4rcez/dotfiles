return {
    {
        cond = not require("config.vscode").isVscode(),
        "jake-stewart/multicursor.nvim",
        config = function()
            local mc = require "multicursor-nvim"
            mc.setup()
            local set = vim.keymap.set
            -- skipEmpty = false: use the line next to the cursor, even when it is empty or short.
            set({ "n", "x" }, "<C-k>", function()
                mc.lineAddCursor(-1, { skipEmpty = false })
            end, { desc = "Add cursor on line above" })
            set({ "n", "x" }, "<C-j>", function()
                mc.lineAddCursor(1, { skipEmpty = false })
            end, { desc = "Add cursor on line below" })
            set({ "n", "x" }, "<leader>nn", function()
                mc.matchAddCursor(1)
            end, { desc = "[n]ew match" })
            -- In Normal mode, select the word first, so each marked word is highlighted.
            set({ "n", "x" }, "<C-n>", function()
                local col = vim.fn.col "."
                if vim.fn.mode() == "n" and vim.fn.matchstr(vim.fn.getline ".", "\\%" .. col .. "c\\k") ~= "" then
                    mc.action(function(ctx)
                        ctx:forEachCursor(function(cursor)
                            cursor:feedkeys "viw"
                        end)
                    end)
                end
                mc.matchAddCursor(1)
            end, { desc = "[n]ew match" })
            set({ "n", "x" }, "<leader>ns", function()
                mc.matchSkipCursor(1)
            end, { desc = "[s]kip match" })
            set({ "n", "x" }, "<leader>nN", function()
                mc.matchAddCursor(-1)
            end, { desc = "[N]ew prev match" })
            set({ "n", "x" }, "<leader>nS", function()
                mc.matchSkipCursor(-1)
            end, { desc = "[S]kip prev match" })
            set("n", "<c-leftmouse>", mc.handleMouse)
            set("n", "<c-leftdrag>", mc.handleMouseDrag)
            set("n", "<c-leftrelease>", mc.handleMouseRelease)
            mc.addKeymapLayer(function(layer)
                layer({ "n", "x" }, "<left>", mc.prevCursor)
                layer({ "n", "x" }, "<right>", mc.nextCursor)
                layer({ "n", "x" }, "<leader>x", mc.deleteCursor)
                -- In a terminal <C-m> is the same key as <Enter>, so Enter clears while cursors exist.
                layer("n", "<C-m>", mc.clearCursors)
                layer("n", "<esc>", function()
                    if not mc.cursorsEnabled() then
                        mc.enableCursors()
                    else
                        mc.clearCursors()
                    end
                end)
            end)
            -- mini.cursorword paints a window match, and window matches draw over the cursor highlights.
            mc.onSafeState(function()
                vim.b.minicursorword_disable = mc.hasCursors() or nil
            end)
            -- Extra cursors are filled cells, but the primary cursor is a bar in Insert mode. Underline them there.
            local function applyHighlights(insert)
                local hl = vim.api.nvim_set_hl
                local color = vim.api.nvim_get_hl(0, { name = "IncSearch", link = false }).bg
                if insert and color then
                    hl(0, "MultiCursorCursor", { fg = color, sp = color, underline = true, bold = true })
                else
                    hl(0, "MultiCursorCursor", { link = "IncSearch" })
                end
                hl(0, "MultiCursorVisual", { link = "Visual" })
                hl(0, "MultiCursorSign", { link = "SignColumn" })
                hl(0, "MultiCursorMatchPreview", { link = "Search" })
                hl(0, "MultiCursorDisabledCursor", { link = "Visual" })
                hl(0, "MultiCursorDisabledVisual", { link = "Visual" })
                hl(0, "MultiCursorDisabledSign", { link = "SignColumn" })
            end
            applyHighlights(false)
            local insertStyle = false
            vim.api.nvim_create_autocmd({ "ColorScheme", "ModeChanged" }, {
                group = vim.api.nvim_create_augroup("multicursor_highlights", { clear = true }),
                callback = function(event)
                    local insert = vim.startswith(vim.fn.mode(), "i")
                    if event.event == "ModeChanged" and insert == insertStyle then
                        return
                    end
                    insertStyle = insert
                    applyHighlights(insert)
                end,
            })
        end,
    },
}
