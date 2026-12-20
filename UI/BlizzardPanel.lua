local _, ns = ...
local rawget, type = rawget, type

local Theme = ns.UIKit.Theme
local PANEL_TITLE = "BayzUI - Font Changer"
local canvasHandle

function ns:RefreshBlizzardPanel()
    if canvasHandle and canvasHandle.Refresh then canvasHandle.Refresh() end
end

function ns:RegisterBlizzardOptions()
    if canvasHandle then return end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.RegisterCanvas) == "function" then
        canvasHandle = lib.RegisterCanvas({
            name = PANEL_TITLE,
            frameName = "BayzUIFontChangerOptionsPanel",
            icon = ns.ADDON_PATH .. "Media\\Icon",
            accent = Theme.accent,
            command = "/bzfont",
            desc = function() return ns:L("PANEL_DESC") end,
            openText = function() return ns:L("PANEL_OPEN") end,
            hint = function() return ns:L("PANEL_HINT") end,
            onOpen = function() ns:OpenOptions() end,
        })
    end
end
