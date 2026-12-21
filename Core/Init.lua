local ADDON_NAME, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

_G.BayzUI_FontChanger = ns

ns.ADDON_NAME = ADDON_NAME or "BayzUI-FontChanger"
ns.ADDON_PATH = "Interface\\AddOns\\" .. ns.ADDON_NAME .. "\\"
ns.FONT_PATH = ns.ADDON_PATH .. "Fonts\\"

ns.CUSTOM_FONT_DIR = "Interface\\AddOns\\BayzUI-MyFonts\\"

ns.GAME_FOLDER = "_forever_\\"
ns.DONATE_URL = "https://buymeacoffee.com/qqhrqqhr2"

ns.TARGET_ORDER = { "ui", "chat", "tooltip", "combat", "nameplate" }

ns.DEFAULTS = {
    language = "auto",
    targets = {
        ui        = { font = "default", scale = 100 },
        chat      = { font = "default", scale = 100 },
        tooltip   = { font = "inherit", scale = 100 },
        combat    = { font = "default", scale = 100 },
        nameplate = { font = "default", scale = 100 },
    },
    customFonts = {},
    favoriteFonts = {},
    outlineMode = "inherit",
    windowPos = nil,
    worldTextScale = 100,
    questScale = 100,

    family = {
        roman = "default",
        korean = "default",
        simplifiedchinese = "bundled:worldsans",
        traditionalchinese = "bundled:worldsans",
        russian = "bundled:worldsans",
    },
}

ns.TYPOGRAPHY_PRESETS = {
    {
        key = "cleanRaid",
        targets = {
            ui        = { font = "bundled:worldsans", scale = 100 },
            chat      = { font = "bundled:worldsans", scale = 100 },
            tooltip   = { font = "inherit",           scale = 100 },
            combat    = { font = "bundled:sansbold",  scale = 115 },
            nameplate = { font = "bundled:sansbold",  scale = 105 },
        },
    },
    {
        key = "highContrast",
        targets = {
            ui        = { font = "bundled:roundgothic",  scale = 110 },
            chat      = { font = "bundled:roundgothic",  scale = 100 },
            tooltip   = { font = "inherit",              scale = 110 },
            combat    = { font = "bundled:blackhansans", scale = 125 },
            nameplate = { font = "bundled:sansbold",     scale = 115 },
        },
    },
    {
        key = "classicFeel",
        targets = {
            ui        = { font = "bundled:songmyung", scale = 105 },
            chat      = { font = "bundled:myeongjo",  scale = 100 },
            tooltip   = { font = "inherit",           scale = 100 },
            combat    = { font = "bundled:dohyeon",   scale = 115 },
            nameplate = { font = "bundled:songmyung", scale = 105 },
        },
    },
    {
        key = "classicRpg",
        targets = {
            ui        = { font = "bundled:hahmlet",     scale = 105 },
            chat      = { font = "bundled:gowunbatang", scale = 100 },
            tooltip   = { font = "inherit",             scale = 100 },
            combat    = { font = "bundled:heavyimpact", scale = 120 },
            nameplate = { font = "bundled:hahmlet",     scale = 105 },
        },
    },
    {
        key = "cleanMono",
        targets = {
            ui        = { font = "bundled:orbit",     scale = 100 },
            chat      = { font = "bundled:monocode",  scale = 100 },
            tooltip   = { font = "inherit",           scale = 100 },
            combat    = { font = "bundled:sunflower", scale = 115 },
            nameplate = { font = "bundled:orbit",     scale = 105 },
        },
    },
    {
        key = "cozyScript",
        targets = {
            ui        = { font = "bundled:dongle",      scale = 115 },
            chat      = { font = "bundled:himelody",    scale = 100 },
            tooltip   = { font = "inherit",             scale = 105 },
            combat    = { font = "bundled:brushscript", scale = 125 },
            nameplate = { font = "bundled:gamjaflower", scale = 110 },
        },
    },
}

ns.SCALE_MIN, ns.SCALE_MAX, ns.SCALE_STEP = 70, 150, 5
ns.QUEST_SCALE_MIN, ns.QUEST_SCALE_MAX, ns.QUEST_SCALE_STEP = 80, 160, 5

local function fillDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then target[key] = {} end
            fillDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

function ns:InitializeDatabase()
    if type(BayzUI_FontChangerDB) ~= "table" then BayzUI_FontChangerDB = {} end
    local oldTargets = BayzUI_FontChangerDB.targets
    local addTooltip = oldTargets and not oldTargets.tooltip
    fillDefaults(BayzUI_FontChangerDB, self.DEFAULTS)
    self.db = BayzUI_FontChangerDB
    if addTooltip then self.db.targets.tooltip.scale = self.db.targets.ui.scale end

    local renamed = self.RENAMED_FONT_IDS or {}
    for _, cfg in pairs(self.db.targets) do cfg.font = renamed[cfg.font] or cfg.font end
    for alphabet, fontId in pairs(self.db.family) do self.db.family[alphabet] = renamed[fontId] or fontId end
    return self.db
end

function ns:TargetConfig(targetKey)
    local db = self.db or self:InitializeDatabase()
    return db.targets[targetKey]
end

function ns:TargetFontEntry(targetKey)
    local cfg = self:TargetConfig(targetKey)
    local fontId = cfg.font
    if targetKey == "tooltip" and fontId == "inherit" then fontId = self:TargetConfig("ui").font end
    return self:ResolveFont(fontId)
end

ns.OUTLINE_MODES = { "inherit", "none", "outline", "thick" }
local VALID_OUTLINES = { inherit = true, none = true, outline = true, thick = true }

function ns:GetOutlineMode()
    local mode = self.db and self.db.outlineMode
    if VALID_OUTLINES[mode] then return mode end
    return "inherit"
end

function ns:SetOutlineMode(mode)
    if not VALID_OUTLINES[mode] then return false end
    local db = self.db or self:InitializeDatabase()
    db.outlineMode = mode
    if self.ApplyAll then self:ApplyAll() end
    if self.RefreshOptions then self:RefreshOptions() end
    return true
end

function ns:GetQuestScale()
    local db = self.db or self:InitializeDatabase()
    local v = tonumber(db.questScale) or 100
    if v ~= v then v = 100 end
    return math.max(self.QUEST_SCALE_MIN or 80, math.min(self.QUEST_SCALE_MAX or 160, math.floor(v + 0.5)))
end

function ns:SetQuestScale(pct)
    local db = self.db or self:InitializeDatabase()
    local v = tonumber(pct) or 100
    if v ~= v then v = 100 end
    v = math.max(self.QUEST_SCALE_MIN or 80, math.min(self.QUEST_SCALE_MAX or 160, math.floor(v + 0.5)))
    db.questScale = v
    if self.ApplyQuestTextScale then self:ApplyQuestTextScale() end
    if self.RefreshOptions then self:RefreshOptions() end
    return v
end

function ns:GetActivePresetKey()
    for _, preset in ipairs(self.TYPOGRAPHY_PRESETS or {}) do
        local matched = true
        for _, targetKey in ipairs(self.TARGET_ORDER or {}) do
            local spec = preset.targets and preset.targets[targetKey]
            local cfg = self:TargetConfig(targetKey)
            if spec and cfg then
                local wantScale = spec.scale or 100
                if cfg.font ~= spec.font or (targetKey ~= "chat" and (tonumber(cfg.scale) or 100) ~= wantScale) then
                    matched = false
                    break
                end
            end
        end
        if matched then return preset.key end
    end
    return nil
end

function ns:Print(message)
    print("|cffF2C46D[BayzUI - Font Changer]|r " .. tostring(message))
end

SLASH_BAYZUIFONTCHANGER1 = "/bzfont"
SLASH_BAYZUIFONTCHANGER2 = "/bayzuifontchanger"
SlashCmdList.BAYZUIFONTCHANGER = function(message)
    message = (message or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if message == "reset" or message == "초기화" then
        ns:ResetAllTargets()
    elseif message == "diag" or message == "진단" then
        ns:ShowFontDiagnostics()
    else
        ns:ToggleOptions()
    end
end

function BayzUI_FontChanger_OnAddonCompartmentClick()
    ns:ToggleOptions()
end
