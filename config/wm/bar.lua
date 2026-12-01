--
-- The status bar of wm. See https://wm.garcez.dev/docs/bar
local bar = wm.bar({
    size = 32,
    margin = 0,
    radius = 0,
    spacing = 5,
    font_size = 13,
    reserve = true,
    position = "top",
})

-- `compact`: less room around each icon of the macOS menu bar, so macOS hides fewer of them. Log out once to apply.
wm.config({
    menubar = {
        compact = true,
        hide_native = true,
    }
})

bar:left(function()
    bar:widget("apple", { icon = "sf:gear", font_size = 16 })
    -- A click on the app name shows its menus.
    bar:widget("workspaces")
    -- A click on an icon focuses its window; drag it to another workspace to move the window.
    bar:widget("front_app")
end)

bar:center(function()
    -- The time here (UTC-03) and at UTC-05, in the tokens of date-fns (https://date-fns.org/docs/format); `HH:mm@GMT-5` is
    -- the time at that zone, as in Calendr. Without `icon`, the icon is the day of the month. A click opens the calendar.
    bar:widget("clock", { format = "yyyy-MM-dd HH:mm | HH:mm@GMT-5", icon = "sf:calendar" })
end)

bar:right(function()
    bar:widget("now_playing")
    -- The icons of the menu bar (Screen Recording). The widgets show Wi-Fi, battery and the clock already.
    -- `inline` names the icons that stay in the bar; the others go behind the chevron. `limit = 4` keeps the first 4.
    bar:tray({ exclude = { "wifi", "battery", "clock", "wm" } })
    bar:widget("indicator")
    bar:widget("battery")
    bar:widget("volume")
    bar:widget("wifi")
    bar:widget("notifications", { icon = "sf:message" })
    bar:widget("theme")
end)
