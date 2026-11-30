-- Loading indicator at the end of the tab label while a pane works: "1: claude · dotfiles ┊ ⠋".
-- Sources: program status (OSC 7501) and the progress report that Ghostty uses (OSC 9;4).
-- dofile() from init.lua starts this file as a watcher through watcher.lua, which registers the handlers.
if os.getenv("REX_PROGRESS_WATCHER") ~= "1" then
  local script = debug.getinfo(1, "S").source:gsub("^@", "")
  dofile(script:gsub("progress%.lua$", "watcher.lua")).spawn("progress", script)
  return
end

-- Rex limits labels to 128 characters.
local LIMIT = 128
-- Everything from this separator on belongs to this extension.
local SEP = " ┊ "
local FRAMES = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local CELLS = 5
local TICK = 0.25

local attached = {}
-- block_id -> { session_id, records = { [id] = status record }, report = OSC 9;4 payload, pid = its owner }
local blocks = {}
-- Sessions that can show an indicator, and thus need a render.
local dirty = {}
local frame = 1
local timer

local function bar(percent)
  percent = math.min(percent, 100)
  local full = math.floor(percent * CELLS / 100)
  return string.rep("▰", full) .. string.rep("▱", CELLS - full) .. " " .. percent .. "%"
end

-- Returns busy, percent. percent is nil when the program did not report it.
local function progress_of(block)
  local busy, percent = false, nil
  for _, rec in pairs(block.records) do
    if rec.state == "working" then
      busy = true
      percent = percent or tonumber(rec.progress)
    end
  end
  local report = block.report
  if report and (report.state == "set" or report.state == "pause" or report.state == "indeterminate") then
    busy = true
    percent = tonumber(report.progress) or percent
  end
  return busy, percent
end

local function labelled(label, indicator)
  local at = label:find(SEP, 1, true)
  local base = at and label:sub(1, at - 1) or label
  if not indicator then return base end
  local room = LIMIT - #SEP - #indicator
  -- Cut by bytes, then drop the last multibyte character, which can be partial.
  if #base > room then base = base:sub(1, room):gsub("[\194-\244][\128-\191]*$", "") end
  return base .. SEP .. indicator
end

local function render_session(session_id)
  local view = rex.session.view{ session_id = session_id }
  local list = rex.session.list_blocks{ session_id = session_id }
  if not view or not list then return false end

  local windows, busy_session = {}, false
  for _, b in ipairs(list.blocks) do
    local block = blocks[b.block_id]
    if block and b.window_id then
      local busy, percent = progress_of(block)
      if busy then
        busy_session = true
        -- With several busy panes in one tab, a known percentage wins over the spinner.
        local current = windows[b.window_id]
        if percent then
          windows[b.window_id] = { percent = percent }
        elseif not current then
          windows[b.window_id] = {}
        end
      end
    end
  end

  for _, w in ipairs(view.windows or {}) do
    local state = windows[w.window_id]
    local indicator = state and (state.percent and bar(state.percent) or FRAMES[frame])
    local label = w.label or ""
    local want = labelled(label, indicator)
    -- Only rename on a difference, so the rename events this causes settle.
    if want ~= label then
      rex.session.set_window_label{ session_id = session_id, window_id = w.window_id, label = want }
    end
  end
  return busy_session
end

local function render()
  frame = frame % #FRAMES + 1
  local busy = false
  for session_id in pairs(dirty) do
    if render_session(session_id) then busy = true else dirty[session_id] = nil end
  end
  if not busy and timer then
    timer:cancel()
    timer = nil
  end
end

local function block_for(ctx)
  if not attached[ctx.session_id] then
    local _, err = rex.session.attach{ session_id = ctx.session_id }
    if err ~= nil then return nil end
    attached[ctx.session_id] = true
  end
  local block = blocks[ctx.block_id] or { records = {} }
  block.session_id = ctx.session_id
  blocks[ctx.block_id] = block
  return block
end

local function changed(block)
  dirty[block.session_id] = true
  if not timer then timer = rex.every(TICK, render) end
end

rex.on("terminal.program_status_changed", function(ctx, ev)
  local block = block_for(ctx)
  if not block then return end
  block.records[ev.id] = ev.record
  changed(block)
end)

rex.on("terminal.program_status_removed", function(ctx, ev)
  local block = blocks[ctx.block_id]
  if not block then return end
  for _, id in ipairs(ev.ids) do block.records[id] = nil end
  changed(block)
end)

rex.on("terminal.progress_report", function(ctx, ev)
  local block = block_for(ctx)
  if not block then return end
  -- The report names no process, so remember the one in the foreground when it started.
  if not block.report then
    local p = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
    block.pid = p and p.foreground and p.foreground.pid
  end
  block.report = ev.state ~= "remove" and ev or nil
  changed(block)
end)

-- A program that dies (Ctrl+C) does not send "remove", so a new foreground process clears its report.
rex.on("terminal.process_changed", function(ctx, ev)
  local block = blocks[ctx.block_id]
  if not block or not block.report or not block.pid then return end
  if type(ev.foreground) ~= "table" or ev.foreground.pid ~= block.pid then
    block.report = nil
    changed(block)
  end
end)

rex.on("terminal.child_exited", function(ctx)
  local block = blocks[ctx.block_id]
  if not block then return end
  block.records, block.report = {}, nil
  changed(block)
end)

-- A config reload restarts the watcher: load the current status, and remove old indicators.
for _, s in ipairs((rex.call("session.list") or {}).sessions or {}) do
  local list = rex.session.attach{ session_id = s.session_id } and rex.session.list_blocks{ session_id = s.session_id }
  if list then
    attached[s.session_id] = true
    for _, b in ipairs(list.blocks) do
      -- Fails for blocks that are not terminals, which have no status.
      local status = rex.block.call("com.superlogical.terminal", "program_status",
        { session_id = s.session_id, block_id = b.block_id })
      if status and #(status.records or {}) > 0 then
        local block = { session_id = s.session_id, records = {} }
        for _, rec in ipairs(status.records) do block.records[rec.id or ""] = rec end
        blocks[b.block_id] = block
      end
    end
    changed({ session_id = s.session_id })
  end
end
