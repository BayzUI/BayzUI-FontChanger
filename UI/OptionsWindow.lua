local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall, rawget =
    type, pairs, ipairs, tonumber, tostring, select, pcall, rawget

local SettingsDialog = ns.SettingsDialog or {}
ns.SettingsDialog = SettingsDialog

local Theme = ns.UIKit.Theme
local ACCENT = { 252 / 255, 196 / 255, 101 / 255 }
local WINDOW_WIDTH = 560
local HEADER_HEIGHT = 54
local TAB_BAR_Y = -60
local TAB_HEIGHT = 26
local PAGE_TOP = -92
local BLOCK_HEIGHT = 68
local FOOTER_HEIGHT = 118
local PREVIEW_SIZE = 14

local PREVIEW_SAMPLE = "한국어 ABC Русский 简体 繁體 かな 123"
local CUSTOM_ROWS = 5
local PICKER_ROWS = 8
local LANGUAGE_BUTTON_WIDTH, LANGUAGE_LIST_WIDTH, LANGUAGE_ROW_HEIGHT = 156, 200, 22

local TONES = {
    steel = {
        bg = { 0.125, 0.173, 0.212, 1 },
        hoverBg = { 0.165, 0.227, 0.278, 1 },
        downBg = { 0.086, 0.125, 0.157, 1 },
        border = { 0.220, 0.318, 0.380, 1 },
        hoverBorder = { 0.988, 0.769, 0.396, 1 },
        text = { 0.929, 0.957, 0.969, 1 },
        lookTone = "blue",
    },
    blue = {
        bg = { 0.114, 0.188, 0.235, 1 },
        hoverBg = { 0.155, 0.245, 0.305, 1 },
        downBg = { 0.082, 0.133, 0.169, 1 },
        border = { 0.294, 0.784, 0.910, 1 },
        hoverBorder = { 0.450, 0.870, 0.980, 1 },
        text = { 1, 1, 1, 1 },
        lookTone = "blue",
    },
    green = {
        bg = { 0.110, 0.212, 0.165, 1 },
        hoverBg = { 0.145, 0.275, 0.212, 1 },
        downBg = { 0.075, 0.149, 0.114, 1 },
        border = { 0.337, 0.784, 0.588, 1 },
        hoverBorder = { 0.480, 0.880, 0.690, 1 },
        text = { 1, 1, 1, 1 },
        lookTone = "green",
    },
    red = {
        bg = { 0.227, 0.110, 0.118, 1 },
        hoverBg = { 0.320, 0.145, 0.155, 1 },
        downBg = { 0.157, 0.075, 0.078, 1 },
        border = { 0.878, 0.388, 0.361, 1 },
        hoverBorder = { 0.980, 0.520, 0.490, 1 },
        text = { 1, 0.96, 0.95, 1 },
        lookTone = "red",
    },
    gold = {
        bg = { 0.212, 0.165, 0.094, 1 },
        hoverBg = { 0.285, 0.220, 0.120, 1 },
        downBg = { 0.141, 0.110, 0.063, 1 },
        border = { 0.898, 0.690, 0.290, 1 },
        hoverBorder = { 1.000, 0.830, 0.380, 1 },
        text = { 0.98, 0.88, 0.62, 1 },
        lookTone = "orange",
    },
}

local configFrame, pickerFrame, familyFrame, languageList
local activeTab = "fonts"
local PICKER_SOURCES = { "all", "bundled", "custom", "shared" }
local PICKER_STYLES = { "all", "gothic", "serif", "script", "mono", "bold" }
local COVERAGE_KEYS = { "korean", "latin", "cyrillic", "greek", "chinese", "japanese", "symbols" }

local function applyPanelChrome(frame, kind, accent, fallbackBg, fallbackBorder, useSkinCard)
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Panel) == "function" then
        look.Panel(frame, kind or "window")
        frame.__bzLook = true
    else
        ns.UIKit:ApplySurface(frame, fallbackBg or (kind == "card" and Theme.bgSecondary or Theme.bgPrimary), fallbackBorder or Theme.border)
        if ns.Skin then
            if useSkinCard then ns.Skin.Card(frame) else ns.Skin.Window(frame) end
        end
    end
    if accent and type(look) == "table" and type(look.WindowRim) == "function" then
        look.WindowRim(frame, accent)
        frame.__bzLook = true
    end
end

local function scriptCoverageCount(entry)
    if not entry then return nil end
    if entry.family then
        local total = 0
        for _, key in ipairs(COVERAGE_KEYS) do
            local alpha = (key == "chinese") and "simplifiedchinese" or (key == "cyrillic" and "russian" or (key == "korean" and "korean" or "roman"))
            local memberId = ns.db and ns.db.family and ns.db.family[alpha]
            local member = memberId and memberId ~= "default" and ns:ResolveFont(memberId) or nil
            local cov = member and ns:FontCoverage(member, key)
            if cov and cov >= 0.99 then total = total + 1 end
        end
        return total, #COVERAGE_KEYS
    end
    if not entry.file then return nil end
    local covTbl = ns.FONT_COVERAGE and ns.FONT_COVERAGE[entry.file]
    if type(covTbl) ~= "table" then return nil end
    local total = 0
    for _, key in ipairs(COVERAGE_KEYS) do
        if (tonumber(covTbl[key]) or 0) >= 0.99 then total = total + 1 end
    end
    return total, #COVERAGE_KEYS
end

function ns:IsFontFavorite(fontId)
    if type(fontId) ~= "string" or fontId == "" then return false end
    local favs = self.db and self.db.favoriteFonts
    return type(favs) == "table" and favs[fontId] == true
end

function ns:ToggleFontFavorite(fontId)
    if type(fontId) ~= "string" or fontId == "" then return false end
    local db = self.db or self:InitializeDatabase()
    if type(db.favoriteFonts) ~= "table" then db.favoriteFonts = {} end
    local nextState = not db.favoriteFonts[fontId]
    db.favoriteFonts[fontId] = nextState and true or nil
    return nextState
end

local function paintButtonState(btn)
    local t = TONES[btn.bzTone] or TONES.steel
    local enabled = (not btn.IsEnabled) or btn:IsEnabled()
    local bg = t.bg
    local bd = t.border
    local alpha = 1
    if not enabled then
        bg = { 0.10, 0.13, 0.16, 1 }
        bd = { 0.20, 0.26, 0.30, 1 }
        alpha = 0.55
    elseif btn.bzDown then
        bg = t.downBg
        bd = t.hoverBorder
    elseif btn.bzHover then
        bg = t.hoverBg
        bd = t.hoverBorder
    end
    if btn.bzPlate then
        btn.bzPlate:SetTone(enabled and t.lookTone or "gray")
        btn.bzPlate:SetRim((enabled and btn.bzHover) and "yellow" or nil)
        local pa = enabled and (btn.bzDown and 0.68 or 1) or 0.50
        btn.bzPlate.face:SetAlpha(pa)
    else
        if btn.SetBackdropColor then btn:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1) end
        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1) end
        if btn.__bzSkinFace and btn.__bzSkinFace.SetAlpha then
            btn.__bzSkinFace:SetAlpha(enabled and (btn.bzDown and 0.55 or 1) or 0.45)
        end
        if btn.__bzSkinRim and btn.__bzSkinRim.SetColorTexture then
            btn.__bzSkinRim:SetColorTexture(bd[1], bd[2], bd[3], 1)
        end
    end
    if btn.label and btn.label.SetTextColor then
        btn.label:SetTextColor(t.text[1], t.text[2], t.text[3], alpha)
    end
    local look = rawget(_G, "BayzUILook")
    if btn.bzControlArt and type(look) == "table" and type(look.ControlState) == "function" then
        pcall(look.ControlState, btn, btn.bzDown)
    end
end

function SettingsDialog.createButton(parent, width, height, text, onClick, tone, template)
    local button = CreateFrame("Button", nil, parent, template or "BackdropTemplate")
    button:SetSize(width, height)
    tone = tone or ((text == "x" or text == "X") and "red" or "steel")
    button.bzTone = tone
    local t = TONES[tone] or TONES.steel
    ns.UIKit:ApplySurface(button, t.bg, t.border)

    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Plate) == "function" then
        button.bzPlate = look.Plate(button, t.lookTone)
        local glow = button:CreateTexture(nil, "HIGHLIGHT")
        glow:SetColorTexture(1, 1, 1, 0.12)
        glow:SetAllPoints(button.bzPlate.face)
    elseif ns.Skin then
        ns.Skin.Button(button, tone)
    end

    button.label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if width < 40 then
        button.label:SetPoint("CENTER")
        button.label:SetJustifyH("CENTER")
    else
        button.label:SetPoint("LEFT", 8, 0)
        button.label:SetPoint("RIGHT", -8, 0)
        button.label:SetJustifyH("CENTER")
    end
    button.label:SetWordWrap(false)
    button.label:SetText(text or "")
    if type(look) == "table" and type(look.Text) == "function" then
        pcall(look.Text, button.label, "outline")
    end
    button.fitWidth = width >= 40 and width - 16 or nil

    button:SetScript("OnEnter", function(self)
        self.bzHover = true
        paintButtonState(self)
    end)
    button:SetScript("OnLeave", function(self)
        self.bzHover, self.bzDown = false, false
        paintButtonState(self)
    end)
    button:SetScript("OnMouseDown", function(self)
        if not self.IsEnabled or self:IsEnabled() then
            self.bzDown = true
            paintButtonState(self)
        end
    end)
    button:SetScript("OnMouseUp", function(self)
        self.bzDown = false
        paintButtonState(self)
    end)
    button:SetScript("OnHide", function(self)
        self.bzHover, self.bzDown = false, false
        paintButtonState(self)
    end)
    if onClick then button:SetScript("OnClick", onClick) end
    paintButtonState(button)
    return button
end

function SettingsDialog.setButtonText(button, text)
    button.label:SetText(text or "")
    if button.fitWidth then ns.UIKit:FitFontString(button.label, button.fitWidth, 1) end
end

local function isMouseOverFrame(frame)
    if not frame or not frame.IsShown or not frame:IsShown() then return false end
    if type(frame.IsMouseOver) ~= "function" then return false end
    local ok, over = pcall(frame.IsMouseOver, frame)
    if not ok or (issecretvalue and issecretvalue(over)) then return false end
    return over == true
end

function SettingsDialog.attachInputFocusBorder(editBox)
    if not editBox or editBox.__bzFocusEdges then return editBox end
    local function makeEdge()
        local tex = editBox:CreateTexture(nil, "OVERLAY", nil, 5)
        tex:SetColorTexture(Theme.accent[1], Theme.accent[2], Theme.accent[3], 0.95)
        tex:Hide()
        return tex
    end
    local top, bot, left, right = makeEdge(), makeEdge(), makeEdge(), makeEdge()
    top:SetPoint("TOPLEFT", editBox, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", editBox, "TOPRIGHT", 0, 0)
    top:SetHeight(1)
    bot:SetPoint("BOTTOMLEFT", editBox, "BOTTOMLEFT", 0, 0)
    bot:SetPoint("BOTTOMRIGHT", editBox, "BOTTOMRIGHT", 0, 0)
    bot:SetHeight(1)
    left:SetPoint("TOPLEFT", editBox, "TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", editBox, "BOTTOMLEFT", 0, 0)
    left:SetWidth(1)
    right:SetPoint("TOPRIGHT", editBox, "TOPRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", editBox, "BOTTOMRIGHT", 0, 0)
    right:SetWidth(1)
    local edges = { top, bot, left, right }
    editBox.__bzFocusEdges = edges
    local function setFocused(on)
        for _, tex in ipairs(edges) do
            if on then tex:Show() else tex:Hide() end
        end
        if editBox.SetBackdropBorderColor then
            local col = on and Theme.accent or Theme.border
            editBox:SetBackdropBorderColor(col[1], col[2], col[3], col[4] or 1)
        end
    end
    editBox:HookScript("OnEditFocusGained", function() setFocused(true) end)
    editBox:HookScript("OnEditFocusLost", function() setFocused(false) end)
    editBox:HookScript("OnHide", function() setFocused(false) end)
    return editBox
end

function SettingsDialog.createSubHeader(frame, opts)
    opts = opts or {}
    local height = opts.height or 40
    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    header:SetHeight(height)

    if opts.draggable then
        header:EnableMouse(true)
        header:RegisterForDrag("LeftButton")
        header:SetScript("OnDragStart", function() frame:StartMoving() end)
        header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    end

    local topBar = header:CreateTexture(nil, "ARTWORK", nil, 3)
    topBar:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    topBar:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
    topBar:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, 0)
    topBar:SetHeight(2)

    local accentLine = header:CreateTexture(nil, "ARTWORK", nil, 2)
    accentLine:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.85)
    accentLine:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    accentLine:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    accentLine:SetHeight(2)

    local title = ns.UIKit:CreateLabel(header, opts.font or "GameFontNormal", "LEFT", header, "LEFT", 14, 0, ACCENT, opts.title or "")
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    header.title = title

    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Text) == "function" then
        pcall(look.Text, title, "outline")
    end

    if ns.Skin and type(ns.Skin.Header) == "function" then
        ns.Skin.Header(header, accentLine)
    else
        local band = header:CreateTexture(nil, "BACKGROUND")
        band:SetColorTexture(0.090, 0.129, 0.165, 0.98)
        band:SetAllPoints(header)
        local leftMark = header:CreateTexture(nil, "ARTWORK", nil, 2)
        leftMark:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
        leftMark:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
        leftMark:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
        leftMark:SetWidth(3)
    end

    local closeSize = opts.closeSize or 22
    local close = SettingsDialog.createButton(header, closeSize, closeSize, "X", function() frame:Hide() end, "red")
    close:SetPoint("RIGHT", header, "RIGHT", -(opts.closeInset or 10), 0)
    close.label:SetJustifyH("CENTER")
    if type(look) == "table" and type(look.ControlIcon) == "function" then
        pcall(look.ControlIcon, close, "close", closeSize <= 20 and 12 or 14, close.label, true)
    end

    header.topBar = topBar
    header.accentLine = accentLine
    header.close = close
    frame.header = header
    return header, title, close
end

function SettingsDialog.showTip(owner, text)
    if not text or text == "" then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    local title, body = text:match("^([^\n]*)\n?(.*)$")
    GameTooltip:AddLine(title, Theme.accent[1], Theme.accent[2], Theme.accent[3])
    for line in (body or ""):gmatch("[^\n]+") do
        GameTooltip:AddLine(line, 0.929, 0.957, 0.969, true)
    end
    GameTooltip:Show()
end

function SettingsDialog.attachTip(widget, tipKey)
    if not (widget and widget.HookScript) then return end
    if widget.EnableMouse then widget:EnableMouse(true) end
    widget._bzTipKey = tipKey
    if widget._bzTipHooked then return end
    widget._bzTipHooked = true
    widget:HookScript("OnEnter", function(self)
        local key = self._bzTipKey
        if key == nil then return end
        SettingsDialog.showTip(self, type(key) == "function" and key(self) or ns:L(key))
    end)
    widget:HookScript("OnLeave", function(self)
        if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
    end)
end

function SettingsDialog.fontTip(entry)
    if entry and entry.inherit then return ns:L("TIP_TOOLTIP_INHERIT") end
    if not entry or entry.id == "default" then return ns:L("TIP_FONT_default") end
    if entry.family then return ns:L("TIP_FAMILY") end
    local lines = { entry.name }
    if entry.source == "bundled" then
        local key = "FONTDESC_" .. entry.id:gsub("^bundled:", "")
        if ns:L(key) ~= key then lines[#lines + 1] = ns:L(key) end
        local allHan = (ns:FontCoverage(entry, "chinese") or 0) >= 0.99 and entry.id == "bundled:worldsans"
        lines[#lines + 1] = ns:L(allHan and "TIP_FONT_HAN_ALL" or "TIP_FONT_HAN_COMMON")
    elseif entry.source == "custom" then
        lines[#lines + 1] = ns:L("TIP_FONT_custom")
    elseif entry.source == "shared" then
        lines[#lines + 1] = ns:L("TIP_FONT_shared")
    end
    return table.concat(lines, "\n")
end

function SettingsDialog.setFontSafely(fontString, path, size)
    if not path then fontString:SetFontObject(GameFontHighlight) return end
    local function apply()
        local ok, accepted = pcall(fontString.SetFont, fontString, path, size, "")
        return ok and accepted ~= false and fontString:GetFont() ~= nil
    end

    if not apply() and not (ns:IsFontFileUsable(path) and apply()) then
        fontString:SetFontObject(GameFontHighlight)
    end
end

function SettingsDialog.renderFontSample(fontString, entry, targetKey, size)
    if ns:UsesFamily(entry) then
        local family = ns:GetFamilyFont(targetKey, size, "", entry)
        if family and ns:SetFontObjectKeepLook(fontString, family) then return end
        SettingsDialog.setFontSafely(fontString, entry.family and ns:FamilyPrimaryPath(targetKey) or entry.path, size)
        return
    end
    SettingsDialog.setFontSafely(fontString, entry and entry.path or ns:DefaultFontPath(targetKey), size)
end

function SettingsDialog.applyPickerFilter()
    if not pickerFrame then return end
    local needle = type(pickerFrame.searchText) == "string"
        and pickerFrame.searchText:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    local src = pickerFrame.sourceFilter or "all"
    local style = pickerFrame.styleFilter or "all"
    local pinned, favs, rest = {}, {}, {}
    local totalFonts = 0
    for _, entry in ipairs(pickerFrame.allEntries or {}) do
        local isSpecial = (entry.id == "default" or entry.id == "inherit" or entry.id == "family")
        local nameLow = (entry.name or ""):lower()
        local idLow = (entry.id or ""):lower()
        local matchSearch = (needle == "") or nameLow:find(needle, 1, true) ~= nil or idLow:find(needle, 1, true) ~= nil
        if isSpecial then
            if src == "all" and style == "all" and matchSearch then
                pinned[#pinned + 1] = entry
            end
        else
            totalFonts = totalFonts + 1
            local matchSrc = (src == "all") or (entry.source == src)
            local matchStyle = (style == "all") or (entry.style == style)
            if matchSrc and matchStyle and matchSearch then
                if ns:IsFontFavorite(entry.id) then
                    favs[#favs + 1] = entry
                else
                    rest[#rest + 1] = entry
                end
            end
        end
    end
    local filtered = {}
    for _, e in ipairs(pinned) do filtered[#filtered + 1] = e end
    for _, e in ipairs(favs) do filtered[#filtered + 1] = e end
    for _, e in ipairs(rest) do filtered[#filtered + 1] = e end
    pickerFrame.entries = filtered
    pickerFrame.totalFonts = totalFonts
    pickerFrame.matchingFonts = #favs + #rest
    pickerFrame.isFiltered = (needle ~= "" or src ~= "all" or style ~= "all")
    local maxOffset = math.max(0, #filtered - PICKER_ROWS)
    pickerFrame.offset = math.min(maxOffset, math.max(0, pickerFrame.offset or 0))
    SettingsDialog.fillPicker()
end

function SettingsDialog.buildPicker()
    if pickerFrame then return pickerFrame end
    pickerFrame = CreateFrame("Frame", "BayzUIFontChangerPicker", configFrame, "BackdropTemplate")
    pickerFrame:SetSize(366, 144 + PICKER_ROWS * 24)
    pickerFrame:SetFrameStrata("DIALOG")
    pickerFrame:SetFrameLevel(configFrame:GetFrameLevel() + 40)
    pickerFrame:EnableMouse(true)
    pickerFrame:EnableMouseWheel(true)
    pickerFrame:SetClampedToScreen(true)
    applyPanelChrome(pickerFrame, "window", ACCENT, Theme.bgPrimary, Theme.accent, false)
    if UISpecialFrames then tinsert(UISpecialFrames, "BayzUIFontChangerPicker") end
    local gp = _G.BayzUI_GamePad or ns.GamePad
    if gp and type(gp.RegisterWindow) == "function" then gp.RegisterWindow(pickerFrame) end

    local header, title, close = SettingsDialog.createSubHeader(pickerFrame, {
        height = 34, closeSize = 20, closeInset = 8, title = ns:L("PICK_TITLE"),
    })
    pickerFrame.title = title

    local badge = CreateFrame("Frame", nil, header)
    badge:SetHeight(18)
    badge:SetPoint("RIGHT", close, "LEFT", -6, 0)
    local badgeRim = badge:CreateTexture(nil, "BACKGROUND", nil, 0)
    badgeRim:SetPoint("TOPLEFT", badge, "TOPLEFT", -1, 1)
    badgeRim:SetPoint("BOTTOMRIGHT", badge, "BOTTOMRIGHT", 1, -1)
    badgeRim:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.45)
    badge.bg = badge:CreateTexture(nil, "BACKGROUND", nil, 1)
    badge.bg:SetAllPoints(badge)
    badge.bg:SetColorTexture(0.055, 0.082, 0.110, 0.95)
    badge.text = ns.UIKit:CreateLabel(badge, "GameFontHighlightSmall", "CENTER", badge, "CENTER", 0, 0, ACCENT, "")
    badge.text:SetWordWrap(false)
    pickerFrame.countBadge = badge

    -- Search box
    local search = CreateFrame("EditBox", nil, pickerFrame, "BackdropTemplate")
    search:SetSize(342, 22)
    search:SetPoint("TOPLEFT", 12, -42)
    ns.UIKit:ApplySurface(search, Theme.bgInput, Theme.border)
    if ns.Skin then ns.Skin.Input(search) end
    search:SetFontObject(ChatFontNormal)
    search:SetTextInsets(8, 8, 0, 0)
    search:SetAutoFocus(false)
    local placeholder = ns.UIKit:CreateLabel(search, "GameFontDisableSmall", "LEFT", search, "LEFT", 8, 0, Theme.textMuted)
    local function syncPlaceholder()
        placeholder:SetText(ns:L("PICK_SEARCH"))
        placeholder:SetShown((search:GetText() or "") == "" and not search:HasFocus())
    end
    search:SetScript("OnEditFocusGained", function() syncPlaceholder() end)
    search:SetScript("OnEditFocusLost", function() syncPlaceholder() end)
    SettingsDialog.attachInputFocusBorder(search)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged", function(self)
        syncPlaceholder()
        local val = self:GetText() or ""
        if val ~= pickerFrame.searchText then
            pickerFrame.searchText = val
            pickerFrame.offset = 0
            SettingsDialog.applyPickerFilter()
        end
    end)
    pickerFrame.searchBox = search
    pickerFrame.syncPlaceholder = syncPlaceholder

    -- Source filter chips (All / Bundled / Custom / Shared)
    pickerFrame.sourceChips = {}
    local chipW = 82
    for idx, srcKey in ipairs(PICKER_SOURCES) do
        local chip = SettingsDialog.createButton(pickerFrame, chipW, 20, "", function()
            pickerFrame.sourceFilter = srcKey
            pickerFrame.offset = 0
            SettingsDialog.applyPickerFilter()
        end, "steel")
        chip:SetPoint("TOPLEFT", 12 + (idx - 1) * (chipW + 4), -68)
        chip.srcKey = srcKey
        pickerFrame.sourceChips[idx] = chip
    end

    -- Style filter chips (All / Sans / Serif / Script / Mono / Bold)
    pickerFrame.styleChips = {}
    local sChipW = 55
    for idx, styleKey in ipairs(PICKER_STYLES) do
        local chip = SettingsDialog.createButton(pickerFrame, sChipW, 20, "", function()
            pickerFrame.styleFilter = styleKey
            pickerFrame.offset = 0
            SettingsDialog.applyPickerFilter()
        end, "steel")
        chip:SetPoint("TOPLEFT", 12 + (idx - 1) * (sChipW + 2), -92)
        chip.styleKey = styleKey
        chip.fitWidth = sChipW - 6
        pickerFrame.styleChips[idx] = chip
    end

    pickerFrame.empty = ns.UIKit:CreateLabel(pickerFrame, "GameFontDisableSmall", "CENTER", pickerFrame, "CENTER", 0, -40, Theme.textMuted)
    pickerFrame.scrollHint = ns.UIKit:CreateLabel(pickerFrame, "GameFontDisableSmall", "BOTTOMRIGHT", pickerFrame, "BOTTOMRIGHT", -12, 8, Theme.textMuted)
    pickerFrame.rows = {}
    for index = 1, PICKER_ROWS do
        local row = CreateFrame("Button", nil, pickerFrame)
        row:SetSize(332, 22)
        row:SetPoint("TOPLEFT", 12, -118 - (index - 1) * 24)
        row.bg = row:CreateTexture(nil, "BACKGROUND", nil, 0)
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(0.75, 0.86, 0.96, (index % 2 == 1) and 0.05 or 0.09)
        row.highlight = row:CreateTexture(nil, "BACKGROUND", nil, 1)
        row.highlight:SetAllPoints()
        row.highlight:SetColorTexture(Theme.accent[1], Theme.accent[2], Theme.accent[3], 0.22)
        row.highlight:Hide()

        local star = CreateFrame("Button", nil, row)
        star:SetSize(20, 20)
        star:SetPoint("LEFT", 2, 0)
        star.label = star:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        star.label:SetPoint("CENTER")
        star:SetScript("OnClick", function(self)
            local fid = row.fontId
            if not fid or fid == "default" or fid == "inherit" or fid == "family" then return end
            ns:ToggleFontFavorite(fid)
            SettingsDialog.applyPickerFilter()
        end)
        SettingsDialog.attachTip(star, "TIP_FAVORITE")
        row.star = star

        row.text = row:CreateFontString(nil, "OVERLAY")
        row.text:SetPoint("LEFT", 24, 0)
        row.text:SetPoint("RIGHT", -78, 0)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row.tag = ns.UIKit:CreateLabel(row, "GameFontDisableSmall", "RIGHT", row, "RIGHT", -4, 0, Theme.textMuted)
        row:SetScript("OnEnter", function(self)
            self.highlight:Show()
            local entry = self.fontId == "inherit" and { inherit = true } or (self.fontId == "default" and { id = "default" } or ns:ResolveFont(self.fontId))
            SettingsDialog.showTip(self, SettingsDialog.fontTip(entry))
        end)
        row:SetScript("OnLeave", function(self)
            self.highlight:Hide()
            if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        end)
        row:SetScript("OnClick", function(self)
            local onSelect = pickerFrame.onSelect
            pickerFrame:Hide()
            onSelect(self.fontId)
            ns:RefreshOptions()
        end)
        pickerFrame.rows[index] = row
    end
    pickerFrame:SetScript("OnMouseWheel", function(self, delta)
        local maxOffset = math.max(0, #(self.entries or {}) - PICKER_ROWS)
        self.offset = math.min(maxOffset, math.max(0, (self.offset or 0) - delta))
        SettingsDialog.fillPicker()
    end)
    pickerFrame:SetScript("OnEvent", function(self, event)
        if event ~= "GLOBAL_MOUSE_DOWN" or not self:IsShown() then return end
        if isMouseOverFrame(self) or isMouseOverFrame(self.anchorButton) then return end
        self:Hide()
    end)
    pickerFrame:HookScript("OnShow", function(self)
        pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
    end)
    pickerFrame:HookScript("OnHide", function(self)
        pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN")
        if self.searchBox then self.searchBox:ClearFocus() end
    end)
    if ns.GamePad and ns.GamePad.AttachRowListBar then
        pickerFrame.scrollBar = ns.GamePad.AttachRowListBar(pickerFrame, {
            topOffset = -118, bottomOffset = 24, rightOffset = -5, wheelStep = 1, color = Theme.accent,
            getState = function() return pickerFrame.offset or 0, PICKER_ROWS, #(pickerFrame.entries or {}) end,
            setOffset = function(v) pickerFrame.offset = v; SettingsDialog.fillPicker() end,
        })
    end
    pickerFrame:Hide()
    return pickerFrame
end

function SettingsDialog.entryTag(entry)
    if entry.family then return ns:L("SRC_family") end
    if entry.multilingual then return ns:L("SRC_multi") end
    if entry.source == "custom" then return ns:L("SRC_custom") end
    if entry.source == "shared" then return ns:L("SRC_shared") end
    return ""
end

function SettingsDialog.fillPicker()
    pickerFrame.title:SetText(ns:L("PICK_TITLE"))
    ns.UIKit:FitFontString(pickerFrame.title, 200, 1)
    if pickerFrame.countBadge and pickerFrame.countBadge.text then
        local matchCount = pickerFrame.matchingFonts or 0
        local totalCount = pickerFrame.totalFonts or matchCount
        local badgeText = pickerFrame.isFiltered
            and string.format("%d / %d", matchCount, totalCount)
            or string.format(ns:L("PICK_COUNT"), totalCount)
        pickerFrame.countBadge.text:SetText(badgeText)
        local tw = pickerFrame.countBadge.text.GetUnboundedStringWidth
            and pickerFrame.countBadge.text:GetUnboundedStringWidth()
            or pickerFrame.countBadge.text:GetStringWidth() or 32
        pickerFrame.countBadge:SetWidth(math.max(30, math.ceil(tw) + 12))
    end
    if pickerFrame.syncPlaceholder then pickerFrame.syncPlaceholder() end
    for _, chip in ipairs(pickerFrame.sourceChips or {}) do
        SettingsDialog.setButtonText(chip, ns:L("PICK_SRC_" .. chip.srcKey))
        chip.bzTone = (pickerFrame.sourceFilter == chip.srcKey) and "blue" or "steel"
        paintButtonState(chip)
    end
    for _, chip in ipairs(pickerFrame.styleChips or {}) do
        SettingsDialog.setButtonText(chip, ns:L("PICK_STYLE_" .. chip.styleKey))
        chip.bzTone = (pickerFrame.styleFilter == chip.styleKey) and "blue" or "steel"
        paintButtonState(chip)
    end
    local entries = pickerFrame.entries or {}
    local total = #entries
    if pickerFrame.empty then
        pickerFrame.empty:SetText(total == 0 and ns:L("PICK_EMPTY") or "")
        pickerFrame.empty:SetShown(total == 0)
    end
    pickerFrame.scrollHint:SetText(total > PICKER_ROWS and string.format(ns:L("PICK_SCROLL"),
        pickerFrame.offset + 1, math.min(total, pickerFrame.offset + PICKER_ROWS), total) or "")
    local selectedId = pickerFrame.selectedId
    if selectedId and selectedId ~= "default" and selectedId ~= "inherit" and not ns:ResolveFont(selectedId) then selectedId = "default" end
    for index, row in ipairs(pickerFrame.rows) do
        local entry = entries[index + pickerFrame.offset]
        if entry then
            row.fontId = entry.id
            local isSpecial = (entry.id == "default" or entry.id == "inherit" or entry.id == "family")
            if row.star then
                if isSpecial then
                    row.star:Hide()
                else
                    local fav = ns:IsFontFavorite(entry.id)
                    row.star.label:SetText(fav and "★" or "☆")
                    if fav then
                        row.star.label:SetTextColor(1.0, 0.82, 0.25, 1)
                    else
                        row.star.label:SetTextColor(Theme.textMuted[1], Theme.textMuted[2], Theme.textMuted[3], 0.75)
                    end
                    row.star:Show()
                end
            end
            SettingsDialog.renderFontSample(row.text, entry.id ~= "default" and entry or nil, pickerFrame.previewTarget, 14)
            local selected = selectedId == entry.id
            row.text:SetText((selected and "> " or "") .. entry.name)
            local color = selected and Theme.accent or Theme.textBody
            row.text:SetTextColor(color[1], color[2], color[3])
            if ns:FontLacksClientScript(entry) and not pickerFrame.isMember then
                row.tag:SetText("!")
                row.tag:SetTextColor(unpack(Theme.warning))
            else
                row.tag:SetText(SettingsDialog.entryTag(entry))
                row.tag:SetTextColor(unpack(Theme.textMuted))
            end
            row:Show()
        else
            row:Hide()
        end
    end
    if pickerFrame.scrollBar then pickerFrame.scrollBar:Sync() end
end

function SettingsDialog.openPicker(opts)
    SettingsDialog.buildPicker()
    if languageList then languageList:Hide() end
    if pickerFrame:IsShown() and pickerFrame.key == opts.key then
        pickerFrame:Hide()
        return
    end
    pickerFrame.key = opts.key
    pickerFrame.anchorButton = opts.anchor
    pickerFrame.selectedId = opts.selectedId
    pickerFrame.previewTarget = opts.previewTarget
    pickerFrame.isMember = opts.isMember
    pickerFrame.onSelect = opts.onSelect
    pickerFrame.searchText = ""
    pickerFrame.sourceFilter = "all"
    pickerFrame.styleFilter = "all"
    if pickerFrame.searchBox then pickerFrame.searchBox:SetText("") end
    pickerFrame.allEntries = { { id = "default", name = ns:L("FONT_DEFAULT") } }
    if opts.includeInherit then table.insert(pickerFrame.allEntries, 1, { id = "inherit", name = ns:L("FONT_INHERIT_UI"), inherit = true }) end
    local familyEntry = opts.includeFamily and ns:FamilyEntry()
    if familyEntry then pickerFrame.allEntries[#pickerFrame.allEntries + 1] = familyEntry end
    for _, entry in ipairs(ns:FontCatalog()) do pickerFrame.allEntries[#pickerFrame.allEntries + 1] = entry end
    pickerFrame.offset = 0
    pickerFrame:SetParent(configFrame)
    pickerFrame:SetFrameStrata("DIALOG")
    pickerFrame:SetFrameLevel(math.max(configFrame:GetFrameLevel(), opts.anchor:GetFrameLevel()) + 40)
    pickerFrame:ClearAllPoints()
    local anchorBottom = opts.anchor and opts.anchor.GetBottom and opts.anchor:GetBottom()
    local pickerHeight = pickerFrame.GetHeight and pickerFrame:GetHeight() or 312
    if issecretvalue and (issecretvalue(anchorBottom) or issecretvalue(pickerHeight)) then
        anchorBottom = nil
    end
    if type(anchorBottom) == "number" and (anchorBottom - 2 - pickerHeight) < 12 then
        pickerFrame:SetPoint("BOTTOMLEFT", opts.anchor, "TOPLEFT", 0, 2)
    else
        pickerFrame:SetPoint("TOPLEFT", opts.anchor, "BOTTOMLEFT", 0, -2)
    end
    SettingsDialog.applyPickerFilter()
    pickerFrame:Show()
end

function SettingsDialog.openTargetPicker(targetKey, anchor)
    SettingsDialog.openPicker({
        key = "target:" .. targetKey, anchor = anchor, previewTarget = targetKey, includeFamily = true,
        includeInherit = targetKey == "tooltip",
        selectedId = ns:TargetConfig(targetKey).font,
        onSelect = function(fontId)
            ns:TargetConfig(targetKey).font = fontId
            ns:RememberFontPath(targetKey)
            ns:ApplyTarget(targetKey)
        end,
    })
end

function SettingsDialog.applyFontToAll(fontId)
    for _, targetKey in ipairs(ns.TARGET_ORDER) do
        ns:TargetConfig(targetKey).font = fontId
        ns:RememberFontPath(targetKey)
        ns:ApplyTarget(targetKey)
    end
    ns:RefreshOptions()
end

function SettingsDialog.resetTarget(targetKey)
    local cfg = ns:TargetConfig(targetKey)
    cfg.font, cfg.scale = ns.DEFAULTS.targets[targetKey].font, 100
    ns:RememberFontPath(targetKey)
    ns:ApplyTarget(targetKey)
    ns:RefreshOptions()
end

function SettingsDialog.openAllFontPicker(anchor)
    SettingsDialog.openPicker({
        key = "all", anchor = anchor, previewTarget = "chat", includeFamily = false,
        selectedId = false, onSelect = SettingsDialog.applyFontToAll,
    })
end

function SettingsDialog.positionFamilyWindow()
    if not (familyFrame and configFrame) then return end
    familyFrame:ClearAllPoints()
    local right = configFrame.GetRight and configFrame:GetRight()
    local uiWidth = UIParent and UIParent.GetWidth and UIParent:GetWidth()
    local famWidth = familyFrame.GetWidth and familyFrame:GetWidth() or 400
    if issecretvalue and (issecretvalue(right) or issecretvalue(uiWidth) or issecretvalue(famWidth)) then
        right, uiWidth = nil, nil
    end
    if type(right) == "number" and type(uiWidth) == "number" and (right + 8 + famWidth) > (uiWidth - 12) then
        familyFrame:SetPoint("TOPRIGHT", configFrame, "TOPLEFT", -8, 0)
    else
        familyFrame:SetPoint("TOPLEFT", configFrame, "TOPRIGHT", 8, 0)
    end
end

function SettingsDialog.buildFamilyWindow()
    if familyFrame then return familyFrame end
    familyFrame = CreateFrame("Frame", "BayzUIFontChangerFamily", configFrame, "BackdropTemplate")
    familyFrame:SetSize(400, 162 + #ns.FAMILY_ALPHABETS * 34)
    familyFrame:SetFrameStrata("DIALOG")
    familyFrame:SetFrameLevel(configFrame:GetFrameLevel() + 10)
    familyFrame:SetMovable(true)
    familyFrame:EnableMouse(true)
    familyFrame:RegisterForDrag("LeftButton")
    familyFrame:SetScript("OnDragStart", familyFrame.StartMoving)
    familyFrame:SetScript("OnDragStop", familyFrame.StopMovingOrSizing)
    familyFrame:SetClampedToScreen(true)
    applyPanelChrome(familyFrame, "window", ACCENT, Theme.bgPrimary, Theme.accent, false)
    if UISpecialFrames then tinsert(UISpecialFrames, "BayzUIFontChangerFamily") end
    local gp = _G.BayzUI_GamePad or ns.GamePad
    if gp and type(gp.RegisterWindow) == "function" then gp.RegisterWindow(familyFrame) end

    local _, title = SettingsDialog.createSubHeader(familyFrame, { height = 40, draggable = true })
    familyFrame.title = title
    familyFrame.hint = ns.UIKit:CreateLabel(familyFrame, "GameFontHighlightSmall", "TOPLEFT", familyFrame, "TOPLEFT", 16, -48, Theme.textMuted)
    familyFrame.hint:SetWidth(368)
    familyFrame.hint:SetJustifyH("LEFT")

    familyFrame.rows = {}
    for index, alphabet in ipairs(ns.FAMILY_ALPHABETS) do
        local top = -90 - (index - 1) * 34
        local row = {}
        row.label = ns.UIKit:CreateLabel(familyFrame, "GameFontHighlight", "TOPLEFT", familyFrame, "TOPLEFT", 16, top - 6, Theme.textBody)
        row.label:SetWidth(140)
        row.label:SetJustifyH("LEFT")
        row.button = SettingsDialog.createButton(familyFrame, 220, 26, "", function(self)
            SettingsDialog.openPicker({
                key = "member:" .. alphabet, anchor = self, previewTarget = "chat", isMember = true,
                selectedId = ns.db.family[alphabet],
                onSelect = function(fontId)
                    ns.db.family[alphabet] = fontId
                    ns:RefreshFamilies()
                end,
            })
        end, "steel")
        row.button:SetPoint("TOPLEFT", 164, top)
        row.button.label:SetJustifyH("LEFT")
        SettingsDialog.attachTip(row.button, "TIP_FAMILY_ROW")
        familyFrame.rows[alphabet] = row
    end
    familyFrame.presetButton = SettingsDialog.createButton(familyFrame, 368, 28, "", function() ns:ApplyMultilingualPreset() end, "blue")
    familyFrame.presetButton:SetPoint("BOTTOMLEFT", 16, 44)
    SettingsDialog.attachTip(familyFrame.presetButton, "TIP_PRESET")

    local previewStrip = familyFrame:CreateTexture(nil, "ARTWORK")
    previewStrip:SetColorTexture(0.047, 0.067, 0.086, 0.72)
    previewStrip:SetPoint("BOTTOMLEFT", 14, 12)
    previewStrip:SetPoint("BOTTOMRIGHT", -14, 12)
    previewStrip:SetHeight(24)

    familyFrame.preview = familyFrame:CreateFontString(nil, "OVERLAY")
    familyFrame.preview:SetPoint("LEFT", previewStrip, "LEFT", 8, 0)
    familyFrame.preview:SetPoint("RIGHT", previewStrip, "RIGHT", -8, 0)
    familyFrame.preview:SetJustifyH("LEFT")
    familyFrame.preview:SetWordWrap(false)
    familyFrame.preview:SetTextColor(unpack(Theme.textBody))
    familyFrame:HookScript("OnHide", function() if pickerFrame then pickerFrame:Hide() end end)
    SettingsDialog.positionFamilyWindow()
    familyFrame:Hide()
    return familyFrame
end

function SettingsDialog.refreshFamilyWindow()
    if not (familyFrame and familyFrame:IsShown()) then return end
    familyFrame.title:SetText(ns:L("FAMILY_TITLE"))
    ns.UIKit:FitFontString(familyFrame.title, 336, 1)
    familyFrame.hint:SetText(ns:L("FAMILY_HINT"))
    SettingsDialog.setButtonText(familyFrame.presetButton, ns:L("PRESET_BUTTON"))
    for alphabet, row in pairs(familyFrame.rows) do
        row.label:SetText(ns:L("ALPHA_" .. alphabet))
        ns.UIKit:FitFontString(row.label, 140, 1)
        local entry = ns:ResolveFont(ns.db.family[alphabet])
        row.button.label:SetText(entry and entry.name or ns:L("FONT_DEFAULT"))
        SettingsDialog.setFontSafely(row.button.label, entry and entry.path or ns:DefaultFontPath("chat"), 13)
    end
    SettingsDialog.renderFontSample(familyFrame.preview, ns:FamilyEntry(), "chat", PREVIEW_SIZE)
    familyFrame.preview:SetText(ns:L("FAMILY_PREVIEW"))
end

function SettingsDialog.toggleFamilyWindow()
    SettingsDialog.buildFamilyWindow()
    local willShow = not familyFrame:IsShown()
    if willShow then SettingsDialog.positionFamilyWindow() end
    familyFrame:SetShown(willShow)
    SettingsDialog.refreshFamilyWindow()
end

function SettingsDialog.buildTargetBlock(parent, targetKey, index, baseTop)
    local top = (baseTop or -118) - (index - 1) * BLOCK_HEIGHT
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetPoint("TOPLEFT", 0, top)
    card:SetPoint("TOPRIGHT", 0, top)
    card:SetHeight(BLOCK_HEIGHT - 5)
    applyPanelChrome(card, "card", nil, Theme.bgSecondary, Theme.border, true)

    local block = { card = card }
    block.title = ns.UIKit:CreateLabel(card, "GameFontNormal", "TOPLEFT", card, "TOPLEFT", 10, -4, Theme.accent)
    block.title:SetWidth(290)
    block.title:SetWordWrap(false)
    SettingsDialog.attachTip(block.title, "TIP_" .. targetKey)

    block.note = ns.UIKit:CreateLabel(card, "GameFontHighlightSmall", "TOPRIGHT", card, "TOPRIGHT", -10, -5, Theme.warning)
    block.note:SetWidth(190)
    block.note:SetWordWrap(false)
    block.note:SetJustifyH("RIGHT")

    block.fontButton = SettingsDialog.createButton(card, 300, 22, "", function(self)
        SettingsDialog.openTargetPicker(targetKey, self)
    end, "steel")
    block.fontButton:SetPoint("TOPLEFT", 10, -19)
    block.fontButton.label:SetJustifyH("LEFT")
    SettingsDialog.attachTip(block.fontButton, "TIP_" .. targetKey)

    local function stepScale(delta)
        local cfg = ns:TargetConfig(targetKey)
        cfg.scale = math.min(ns.SCALE_MAX, math.max(ns.SCALE_MIN, (cfg.scale or 100) + delta))
        ns:ApplyTarget(targetKey)
        ns:RefreshOptions()
    end
    block.sizeLabel = ns.UIKit:CreateLabel(card, "GameFontHighlightSmall", "TOPLEFT", card, "TOPLEFT", 316, -24, Theme.textMuted, ns:L("SIZE"))
    block.minus = SettingsDialog.createButton(card, 24, 22, "-", function() stepScale(-ns.SCALE_STEP) end, "steel")
    block.minus:SetPoint("TOPLEFT", 356, -19)
    block.value = SettingsDialog.createButton(card, 48, 22, "", function()
        ns:TargetConfig(targetKey).scale = 100
        ns:ApplyTarget(targetKey)
        ns:RefreshOptions()
    end, "steel")
    block.value:SetPoint("TOPLEFT", 383, -19)
    SettingsDialog.attachTip(block.value, "TIP_SIZE_RESET")
    block.plus = SettingsDialog.createButton(card, 24, 22, "+", function() stepScale(ns.SCALE_STEP) end, "steel")
    block.plus:SetPoint("TOPLEFT", 434, -19)
    block.reset = SettingsDialog.createButton(card, 28, 22, ns:L("RESET_SHORT"), function() SettingsDialog.resetTarget(targetKey) end, "steel")
    block.reset:SetPoint("TOPRIGHT", -10, -19)
    block.reset.fitWidth = 22
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.ControlIcon) == "function" then
        pcall(look.ControlIcon, block.reset, "reset", 14, block.reset.label, true)
    end
    SettingsDialog.attachTip(block.reset, targetKey == "tooltip" and "TIP_TOOLTIP_RESET" or "TIP_TARGET_RESET")
    SettingsDialog.attachTip(block.minus, "TIP_SIZE")
    SettingsDialog.attachTip(block.plus, "TIP_SIZE")

    local previewStrip = card:CreateTexture(nil, "ARTWORK")
    previewStrip:SetColorTexture(0.047, 0.067, 0.086, 0.65)
    previewStrip:SetPoint("BOTTOMLEFT", 1, 1)
    previewStrip:SetPoint("BOTTOMRIGHT", -1, 1)
    previewStrip:SetHeight(19)

    block.preview = card:CreateFontString(nil, "OVERLAY")
    block.preview:SetPoint("BOTTOMLEFT", 10, 3)
    block.preview:SetPoint("BOTTOMRIGHT", -10, 3)
    block.preview:SetJustifyH("LEFT")
    block.preview:SetWordWrap(false)
    block.preview:SetTextColor(unpack(Theme.textBody))
    return block
end

function SettingsDialog.refreshTargetBlock(targetKey, block)
    local cfg = ns:TargetConfig(targetKey)
    local entry = ns:TargetFontEntry(targetKey)
    block.title:SetText(ns:L("TARGET_" .. targetKey))
    block.title:SetWidth(290)
    ns.UIKit:FitFontString(block.title, 290, 1)

    local titleWidth = block.title.GetUnboundedStringWidth and block.title:GetUnboundedStringWidth() or block.title:GetStringWidth()
    block.title:SetWidth(math.min(290, math.ceil(titleWidth or 290) + 2))
    block.sizeLabel:SetText(ns:L("SIZE"))
    ns.UIKit:FitFontString(block.sizeLabel, 36, 1)
    block.fontButton.label:SetText(cfg.font == "inherit" and ns:L("FONT_INHERIT_UI") or (entry and entry.name or ns:L("FONT_DEFAULT")))
    SettingsDialog.renderFontSample(block.fontButton.label, entry, targetKey, 13)

    local chat = targetKey == "chat"
    block.sizeLabel:SetShown(not chat)
    block.minus:SetShown(not chat)
    block.plus:SetShown(not chat)
    block.value:SetShown(not chat)
    if block.reset and not block.reset.bzControlArt then
        block.reset.label:SetText(ns:L("RESET_SHORT"))
        ns.UIKit:FitFontString(block.reset.label, 22, 1)
    end
    SettingsDialog.setButtonText(block.value, (cfg.scale or 100) .. "%")

    local scale = chat and 1 or (cfg.scale or 100) / 100
    SettingsDialog.renderFontSample(block.preview, entry, targetKey, math.floor(PREVIEW_SIZE * scale + 0.5))
    block.preview:SetText(PREVIEW_SAMPLE)

    if ns:FontLacksClientScript(entry) then
        block.note:SetText(ns:L("MISSING_GLYPH_SHORT"))
    elseif ns:NeedsRelog(targetKey) then
        block.note:SetText(ns:L("NOTE_RELOG_SHORT"))
    else
        block.note:SetText("")
    end
    ns.UIKit:FitFontString(block.note, 190, 1)
end

function SettingsDialog.addCustomFont(text)
    local file = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if file == "" then return end
    if not file:lower():find("%.[ot]tf$") then file = file .. ".ttf" end
    for _, custom in ipairs(ns:CustomFontFiles()) do
        if custom.file:lower() == file:lower() then
            ns:Print(string.format(ns:L("MSG_CUSTOM_DUP"), file))
            return
        end
    end
    if not ns:IsFontFileUsable(ns:CustomFontPath(file)) then
        ns:Print(string.format(ns:L("MSG_CUSTOM_FAIL"), ns.GAME_FOLDER .. ns:CustomFontPath(file)))
        return
    end
    table.insert(ns.db.customFonts, { file = file })
    if ns.InvalidateFontCatalog then ns:InvalidateFontCatalog() end
    ns:Print(string.format(ns:L("MSG_CUSTOM_OK"), file))
    if configFrame and configFrame.customInput then
        configFrame.customInput:SetText("")
    end
    ns:RefreshOptions()
end

function SettingsDialog.removeCustomFont(file)
    local removed
    for index, custom in ipairs(ns.db.customFonts) do
        if custom.file == file then removed = table.remove(ns.db.customFonts, index) break end
    end
    if not removed then return end
    if ns.InvalidateFontCatalog then ns:InvalidateFontCatalog() end

    for _, targetKey in ipairs(ns.TARGET_ORDER) do
        local cfg = ns:TargetConfig(targetKey)
        if cfg.font == "custom:" .. removed.file then
            cfg.font, cfg.path = "default", nil
            ns:ApplyTarget(targetKey)
        end
    end
    ns:RefreshOptions()
end

function SettingsDialog.buildCustomSection(parent, top)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetPoint("TOPLEFT", 0, top)
    card:SetPoint("TOPRIGHT", 0, top)
    card:SetHeight(268)
    card:EnableMouseWheel(true)
    applyPanelChrome(card, "card", nil, Theme.bgSecondary, Theme.border, true)
    configFrame.customCard = card
    configFrame.customOffset = 0

    configFrame.customTitle = ns.UIKit:CreateLabel(card, "GameFontNormal", "TOPLEFT", card, "TOPLEFT", 12, -10, Theme.accent)
    configFrame.customHint = ns.UIKit:CreateLabel(card, "GameFontHighlightSmall", "TOPLEFT", card, "TOPLEFT", 12, -30, Theme.textMuted)
    configFrame.customHint:SetWidth(WINDOW_WIDTH - 64)
    configFrame.customHint:SetJustifyH("LEFT")
    configFrame.customHint:SetWordWrap(false)

    local input = CreateFrame("EditBox", nil, card, "BackdropTemplate")
    input:SetSize(376, 26)
    input:SetPoint("TOPLEFT", 12, -52)
    ns.UIKit:ApplySurface(input, Theme.bgInput, Theme.border)
    if ns.Skin then ns.Skin.Input(input) end
    input:SetFontObject(ChatFontNormal)
    input:SetJustifyH("LEFT")
    input:SetTextInsets(8, 8, 0, 0)
    input:SetAutoFocus(false)
    local customPH = ns.UIKit:CreateLabel(input, "GameFontDisableSmall", "LEFT", input, "LEFT", 8, 0, Theme.textMuted)
    local function syncCustomPH()
        customPH:SetText(ns:L("CUSTOM_PLACEHOLDER"))
        customPH:SetShown((input:GetText() or "") == "" and not input:HasFocus())
    end
    input:SetScript("OnEditFocusGained", syncCustomPH)
    input:SetScript("OnEditFocusLost", syncCustomPH)
    input:SetScript("OnTextChanged", syncCustomPH)
    input:SetScript("OnEnterPressed", function(self) SettingsDialog.addCustomFont(self:GetText()) end)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    SettingsDialog.attachInputFocusBorder(input)
    configFrame.customInput = input
    configFrame.syncCustomPlaceholder = syncCustomPH
    SettingsDialog.attachTip(input, "TIP_CUSTOM")

    configFrame.customAdd = SettingsDialog.createButton(card, 108, 26, "", function()
        SettingsDialog.addCustomFont(input:GetText())
    end, "blue")
    configFrame.customAdd:SetPoint("LEFT", input, "RIGHT", 10, 0)
    SettingsDialog.attachTip(configFrame.customAdd, "TIP_CUSTOM")

    configFrame.customEmpty = ns.UIKit:CreateLabel(card, "GameFontDisableSmall", "TOPLEFT", card, "TOPLEFT", 14, -92, Theme.textMuted)
    configFrame.customMore = ns.UIKit:CreateLabel(card, "GameFontDisableSmall", "BOTTOMLEFT", card, "BOTTOMLEFT", 14, 10, Theme.textMuted)
    configFrame.customRows = {}
    for index = 1, CUSTOM_ROWS do
        local rowTop = -90 - (index - 1) * 26
        local row = {}
        row.text = card:CreateFontString(nil, "OVERLAY")
        row.text:SetPoint("TOPLEFT", 14, rowTop - 4)
        row.text:SetWidth(362)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row.remove = SettingsDialog.createButton(card, 104, 22, "", function()
            SettingsDialog.removeCustomFont(row.file)
        end, "red")
        row.remove:SetPoint("TOPRIGHT", -18, rowTop)
        configFrame.customRows[index] = row
    end
    card:SetScript("OnMouseWheel", function(_, delta)
        local total = #(ns:CustomFontFiles())
        local maxOffset = math.max(0, total - CUSTOM_ROWS)
        configFrame.customOffset = math.min(maxOffset, math.max(0, (configFrame.customOffset or 0) - delta))
        SettingsDialog.refreshCustomSection()
    end)
    if ns.GamePad and ns.GamePad.AttachRowListBar then
        configFrame.customScrollBar = ns.GamePad.AttachRowListBar(card, {
            topOffset = -90, bottomOffset = 28, rightOffset = -5, wheelStep = 1, color = Theme.accent,
            getState = function() return configFrame.customOffset or 0, CUSTOM_ROWS, #(ns:CustomFontFiles()) end,
            setOffset = function(v) configFrame.customOffset = v; SettingsDialog.refreshCustomSection() end,
        })
    end
end

function SettingsDialog.refreshCustomSection()
    if not configFrame or not configFrame.customTitle then return end
    configFrame.customTitle:SetText(ns:L("CUSTOM_TITLE"))
    configFrame.customHint:SetText("BayzUI-MyFonts\\  ·  font1.ttf ~ font30.ttf")
    SettingsDialog.attachTip(configFrame.customHint, "TIP_CUSTOM")
    if configFrame.syncCustomPlaceholder then configFrame.syncCustomPlaceholder() end
    SettingsDialog.setButtonText(configFrame.customAdd, ns:L("CUSTOM_ADD"))
    local customs = ns:CustomFontFiles()
    local total = #customs
    local maxOffset = math.max(0, total - CUSTOM_ROWS)
    local offset = math.min(maxOffset, math.max(0, configFrame.customOffset or 0))
    configFrame.customOffset = offset
    configFrame.customEmpty:SetText(total == 0 and ns:L("CUSTOM_EMPTY") or "")
    configFrame.customMore:SetText(total > CUSTOM_ROWS
        and string.format(ns:L("CUSTOM_SCROLL"), offset + 1, math.min(total, offset + CUSTOM_ROWS), total) or "")
    for index, row in ipairs(configFrame.customRows) do
        local custom = customs[index + offset]
        row.file = custom and custom.file
        if custom then
            row.text:SetText(custom.file .. (custom.auto and ("  |cffA7B9C5(" .. ns:L("SRC_auto") .. ")|r") or ""))
            SettingsDialog.setFontSafely(row.text, ns:CustomFontPath(custom.file), 13)
            row.text:SetTextColor(unpack(Theme.textBody))
            SettingsDialog.setButtonText(row.remove, ns:L("CUSTOM_REMOVE"))
        end
        row.text:SetShown(custom ~= nil)
        row.remove:SetShown(custom ~= nil and not custom.auto)
    end
    if configFrame.customScrollBar then configFrame.customScrollBar:Sync() end
end

function SettingsDialog.buildLanguageList()
    if languageList then return languageList end
    languageList = CreateFrame("Frame", "BayzUIFontChangerLangMenu", configFrame, "BackdropTemplate")
    languageList:SetSize(LANGUAGE_LIST_WIDTH, 14 + #ns.LANGUAGE_ORDER * LANGUAGE_ROW_HEIGHT)
    languageList:SetFrameStrata("DIALOG")
    languageList:SetFrameLevel(configFrame:GetFrameLevel() + 50)
    languageList:EnableMouse(true)
    languageList:SetClampedToScreen(true)
    ns.UIKit:ApplySurface(languageList, Theme.bgPrimary, Theme.accent)
    if ns.Skin then ns.Skin.Card(languageList) end
    local langTopBar = languageList:CreateTexture(nil, "ARTWORK", nil, 3)
    langTopBar:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    langTopBar:SetPoint("TOPLEFT", languageList, "TOPLEFT", 1, -1)
    langTopBar:SetPoint("TOPRIGHT", languageList, "TOPRIGHT", -1, -1)
    langTopBar:SetHeight(2)
    if UISpecialFrames then tinsert(UISpecialFrames, "BayzUIFontChangerLangMenu") end
    languageList.rows = {}
    for index, code in ipairs(ns.LANGUAGE_ORDER) do
        local row = CreateFrame("Button", nil, languageList)
        row:SetSize(LANGUAGE_LIST_WIDTH - 12, LANGUAGE_ROW_HEIGHT)
        row:SetPoint("TOPLEFT", 6, -8 - (index - 1) * LANGUAGE_ROW_HEIGHT)
        row.code = code
        row.highlight = row:CreateTexture(nil, "BACKGROUND")
        row.highlight:SetAllPoints()
        row.highlight:SetColorTexture(Theme.accent[1], Theme.accent[2], Theme.accent[3], 0.18)
        row.highlight:Hide()
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.text:SetPoint("LEFT", 8, 0)
        row.text:SetPoint("RIGHT", -8, 0)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row:SetScript("OnEnter", function(self) self.highlight:Show() end)
        row:SetScript("OnLeave", function(self) self.highlight:Hide() end)
        row:SetScript("OnClick", function(self)
            languageList:Hide()
            ns:SetLanguage(self.code)
        end)
        languageList.rows[index] = row
    end
    languageList:SetScript("OnEvent", function(self, event)
        if event ~= "GLOBAL_MOUSE_DOWN" or not self:IsShown() then return end
        if isMouseOverFrame(self) or isMouseOverFrame(configFrame and configFrame.languageButton) then return end
        self:Hide()
    end)
    languageList:HookScript("OnShow", function(self)
        pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
    end)
    languageList:HookScript("OnHide", function(self)
        pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN")
    end)
    languageList:Hide()
    return languageList
end

function SettingsDialog.fillLanguageList()
    local current = ns.db.language or "auto"
    for _, row in ipairs(languageList.rows) do
        local selected = row.code == current
        row.text:SetText((selected and "> " or "") .. ns:LanguageName(row.code))
        local color = selected and Theme.accent or Theme.textBody
        row.text:SetTextColor(color[1], color[2], color[3])
        ns.UIKit:FitFontString(row.text, LANGUAGE_LIST_WIDTH - 28, 1)
    end
end

function SettingsDialog.toggleLanguageList()
    SettingsDialog.buildLanguageList()
    if languageList:IsShown() then
        languageList:Hide()
        return
    end
    if pickerFrame then pickerFrame:Hide() end
    languageList:ClearAllPoints()
    languageList:SetPoint("TOPRIGHT", configFrame.languageButton, "BOTTOMRIGHT", 0, -2)
    SettingsDialog.fillLanguageList()
    languageList:Show()
end

function SettingsDialog.buildLanguageButton(header)
    local button = SettingsDialog.createButton(header, LANGUAGE_BUTTON_WIDTH, 22, "", SettingsDialog.toggleLanguageList, "steel")
    button:SetPoint("TOPRIGHT", -42, -18)
    button.label:ClearAllPoints()
    button.label:SetPoint("LEFT", 8, 0)
    button.label:SetPoint("RIGHT", -22, 0)
    button.label:SetJustifyH("LEFT")
    button.fitWidth = LANGUAGE_BUTTON_WIDTH - 30

    button.arrow = button:CreateTexture(nil, "OVERLAY")
    button.arrow:SetSize(12, 12)
    button.arrow:SetPoint("RIGHT", -7, 0)
    button.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    button.arrow:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)
    button.arrow:SetVertexColor(Theme.accent[1], Theme.accent[2], Theme.accent[3])
    SettingsDialog.attachTip(button, "TIP_LANGUAGE")
    configFrame.languageButton = button

    configFrame.languageLabel = ns.UIKit:CreateLabel(header, "GameFontHighlightSmall", "RIGHT", button, "LEFT", -6, 0, Theme.textMuted)
    configFrame.languageLabel:SetJustifyH("RIGHT")
end

function SettingsDialog.refreshLanguageButton()
    configFrame.languageLabel:SetText(ns:L("LANGUAGE"))
    ns.UIKit:FitFontString(configFrame.languageLabel, 80, 1)
    SettingsDialog.setButtonText(configFrame.languageButton, ns:LanguageName(ns.db.language))
    if languageList and languageList:IsShown() then SettingsDialog.fillLanguageList() end
end

function ns:SetLanguage(code)
    if code ~= "auto" and not self.LANGUAGE_NAMES[code] then return end
    local db = self.db or self:InitializeDatabase()
    db.language = code
    self:RefreshOptions()
    if self.RefreshBlizzardPanel then self:RefreshBlizzardPanel() end
    self:Print(string.format(self:L("MSG_LANGUAGE"), self:LanguageName(code)))
end

local function styleTabButton(tab, on)
    tab.bzActive = on and true or false
    if tab.stripe then tab.stripe:SetShown(on) end
    if ns.Skin then
        ns.Skin.Select(tab, on)
    end
    if tab.bzPlate then
        tab.bzPlate:SetTone(on and "orange" or "gray")
        tab.bzPlate:SetRim(on and "yellow" or nil)
    else
        local bg = on and { 0.212, 0.165, 0.094, 1 } or { 0.114, 0.157, 0.192, 1 }
        local bd = on and ACCENT or Theme.border
        if tab.SetBackdropColor then tab:SetBackdropColor(bg[1], bg[2], bg[3], 1) end
        if tab.SetBackdropBorderColor then tab:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1) end
    end
    if on then
        tab.label:SetTextColor(1, 0.94, 0.72, 1)
    else
        tab.label:SetTextColor(Theme.textMuted[1], Theme.textMuted[2], Theme.textMuted[3], 1)
    end
end

function SettingsDialog.selectTab(key)
    if not configFrame or not configFrame.pages then return end
    activeTab = configFrame.pages[key] and key or "fonts"
    for k, page in pairs(configFrame.pages) do
        page:SetShown(k == activeTab)
    end
    for _, tab in ipairs(configFrame.tabs or {}) do
        styleTabButton(tab, tab.key == activeTab)
    end
    if pickerFrame then pickerFrame:Hide() end
    if languageList then languageList:Hide() end
    ns:RefreshOptions()
end

function SettingsDialog.toggleAdvanced()
    SettingsDialog.build()
    if not configFrame:IsShown() then
        configFrame:Show()
    end
    SettingsDialog.selectTab(activeTab == "advanced" and "fonts" or "advanced")
end

function SettingsDialog.build()
    if configFrame then return configFrame end

    local presets = ns.TYPOGRAPHY_PRESETS or {}
    local pCols = 3
    local pRows = math.max(1, math.ceil(#presets / pCols))
    local PRESET_Y, PRESET_H, PRESET_STRIDE = -68, 20, 24
    local blocksTop = PRESET_Y - (pRows - 1) * PRESET_STRIDE - PRESET_H - 6
    local QUEST_BAR_H = 38
    local pageHeight = (-blocksTop) + #ns.TARGET_ORDER * BLOCK_HEIGHT + QUEST_BAR_H + 4
    local totalHeight = (-PAGE_TOP) + pageHeight + FOOTER_HEIGHT
    configFrame = CreateFrame("Frame", "BayzUIFontChangerSettings", UIParent, "BackdropTemplate")
    if ns.GamePad and ns.GamePad.KeepOnScreen then ns.GamePad.KeepOnScreen(configFrame) end
    SettingsDialog.configFrame = configFrame
    configFrame:SetSize(WINDOW_WIDTH, totalHeight)
    local savedPos = ns.db and ns.db.windowPos
    if type(savedPos) == "table" and type(savedPos[1]) == "string" and type(savedPos[3]) == "number" and type(savedPos[4]) == "number" then
        configFrame:SetPoint(savedPos[1], UIParent, savedPos[2] or savedPos[1], savedPos[3], savedPos[4])
    else
        configFrame:SetPoint("CENTER")
    end
    configFrame:SetFrameStrata("HIGH")
    configFrame:SetToplevel(true)
    configFrame:SetClampedToScreen(false)
    configFrame:SetMovable(true)
    configFrame:EnableMouse(true)
    configFrame:SetScript("OnHide", function()
        if pickerFrame then pickerFrame:Hide() end
        if languageList then languageList:Hide() end
        if familyFrame then familyFrame:Hide() end
    end)
    applyPanelChrome(configFrame, "window", ACCENT, Theme.bgPrimary, Theme.border, false)
    local look = rawget(_G, "BayzUILook")
    tinsert(UISpecialFrames, "BayzUIFontChangerSettings")
    local gp = _G.BayzUI_GamePad or ns.GamePad
    if gp and type(gp.RegisterWindow) == "function" then gp.RegisterWindow(configFrame) end

    -- Header band (draggable) matching BayzUISettings / BayzUILook chrome
    local header = CreateFrame("Frame", nil, configFrame)
    header:SetPoint("TOPLEFT", 2, -2)
    header:SetPoint("TOPRIGHT", -2, -2)
    header:SetHeight(HEADER_HEIGHT)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() configFrame:StartMoving() end)
    header:SetScript("OnDragStop", function()
        configFrame:StopMovingOrSizing()
        configFrame:SetUserPlaced(false)
        local point, _, relPoint, x, y = configFrame:GetPoint(1)
        if ns.db and point then
            ns.db.windowPos = { point, relPoint or point, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    configFrame.header = header

    local headerBand = header:CreateTexture(nil, "BACKGROUND")
    headerBand:SetColorTexture(0.090, 0.129, 0.165, 0.98)
    headerBand:SetAllPoints(header)

    local leftMark = header:CreateTexture(nil, "ARTWORK")
    leftMark:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    leftMark:SetPoint("TOPLEFT", 0, 0)
    leftMark:SetPoint("BOTTOMLEFT", 0, 0)
    leftMark:SetWidth(3)

    local accentLine = header:CreateTexture(nil, "ARTWORK")
    accentLine:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    accentLine:SetPoint("BOTTOMLEFT", 0, 0)
    accentLine:SetPoint("BOTTOMRIGHT", 0, 0)
    accentLine:SetHeight(2)

    local brandIcon = header:CreateTexture(nil, "OVERLAY")
    brandIcon:SetSize(28, 28)
    brandIcon:SetPoint("TOPLEFT", 14, -14)
    brandIcon:SetTexture(ns.ADDON_PATH .. "Media\\Icon")

    configFrame.titleText = ns.UIKit:CreateLabel(header, "GameFontNormalLarge", "TOPLEFT", header, "TOPLEFT", 50, -11, ACCENT)
    configFrame.titleText:SetJustifyH("LEFT")
    if type(look) == "table" and type(look.Text) == "function" then
        pcall(look.Text, configFrame.titleText, "outline")
    end
    configFrame.subtitle = ns.UIKit:CreateLabel(header, "GameFontHighlightSmall", "TOPLEFT", header, "TOPLEFT", 50, -35, Theme.textMuted)
    configFrame.subtitle:SetJustifyH("LEFT")

    local close = SettingsDialog.createButton(header, 22, 22, "X", function() configFrame:Hide() end, "red")
    close:SetPoint("TOPRIGHT", -12, -18)
    if type(look) == "table" and type(look.ControlIcon) == "function" then
        pcall(look.ControlIcon, close, "close", 14, close.label, true)
    end
    configFrame.closeButton = close
    SettingsDialog.buildLanguageButton(header)

    -- Tabs row
    local tabSpecs = {
        { key = "fonts" },
        { key = "advanced" },
    }
    local tabW = math.floor((WINDOW_WIDTH - 40 - 8) / #tabSpecs)
    configFrame.tabs = {}
    configFrame.pages = {}
    for index, spec in ipairs(tabSpecs) do
        local tab = CreateFrame("Button", nil, configFrame, "BackdropTemplate")
        tab:SetSize(tabW, TAB_HEIGHT)
        tab:SetPoint("TOPLEFT", 20 + (index - 1) * (tabW + 8), TAB_BAR_Y)
        ns.UIKit:ApplySurface(tab, Theme.bgSecondary, Theme.border)
        if type(look) == "table" and type(look.Plate) == "function" then
            tab.bzPlate = look.Plate(tab, "gray")
        elseif ns.Skin then
            ns.Skin.Button(tab, "steel")
        end
        tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        tab.label:SetPoint("CENTER")
        tab.label:SetJustifyH("CENTER")
        tab.label:SetWordWrap(false)
        tab.stripe = tab:CreateTexture(nil, "OVERLAY")
        tab.stripe:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
        tab.stripe:SetPoint("BOTTOMLEFT", 6, 1)
        tab.stripe:SetPoint("BOTTOMRIGHT", -6, 1)
        tab.stripe:SetHeight(2)
        tab.stripe:Hide()
        tab.key = spec.key
        tab:SetScript("OnEnter", function(self)
            if not self.bzActive then
                self.label:SetTextColor(1, 1, 1, 1)
            end
        end)
        tab:SetScript("OnLeave", function(self)
            styleTabButton(self, self.bzActive)
        end)
        tab:SetScript("OnClick", function() SettingsDialog.selectTab(spec.key) end)
        configFrame.tabs[index] = tab

        local page = CreateFrame("Frame", nil, configFrame)
        page:SetPoint("TOPLEFT", 20, PAGE_TOP)
        page:SetPoint("BOTTOMRIGHT", -20, FOOTER_HEIGHT)
        page:Hide()
        configFrame.pages[spec.key] = page
    end

    -- Tab 1: KPI Strip + Quick Action Bar + Presets + Live Preview Cards
    local fontsPage = configFrame.pages.fonts

    configFrame.kpiTiles = {}
    local kGap, kW, kH = 5, 126, 36
    local kpiDefs = {
        { key = "font", tip = "TIP_ui" },
        { key = "scale", tip = "TIP_SIZE" },
        { key = "outline", tip = "TIP_OUTLINE" },
        { key = "coverage", tip = "TIP_TEST" },
    }
    for idx, def in ipairs(kpiDefs) do
        local tile = CreateFrame("Frame", nil, fontsPage, "BackdropTemplate")
        tile:SetSize(kW, kH)
        tile:SetPoint("TOPLEFT", (idx - 1) * (kW + kGap), 0)
        applyPanelChrome(tile, "card", nil, Theme.bgSecondary, Theme.border, true)
        tile.label = ns.UIKit:CreateLabel(tile, "GameFontDisableSmall", "TOPLEFT", tile, "TOPLEFT", 7, -4, Theme.textMuted)
        tile.label:SetWidth(kW - 14)
        tile.label:SetWordWrap(false)
        tile.value = ns.UIKit:CreateLabel(tile, "GameFontHighlightSmall", "BOTTOMLEFT", tile, "BOTTOMLEFT", 7, 5, Theme.accent)
        tile.value:SetWidth(kW - 14)
        tile.value:SetWordWrap(false)
        tile.key = def.key
        SettingsDialog.attachTip(tile, def.tip)
        configFrame.kpiTiles[def.key] = tile
    end

    configFrame.allFontButton = SettingsDialog.createButton(fontsPage, 172, 24, "", SettingsDialog.openAllFontPicker, "blue")
    configFrame.allFontButton:SetPoint("TOPLEFT", 0, -40)
    SettingsDialog.attachTip(configFrame.allFontButton, "TIP_ALL_FONTS")

    local function cycleOutline(delta)
        local modes = ns.OUTLINE_MODES or { "inherit", "none", "outline", "thick" }
        local cur = ns:GetOutlineMode()
        local idx = 1
        for i, m in ipairs(modes) do if m == cur then idx = i break end end
        idx = (idx - 1 + delta) % #modes + 1
        ns:SetOutlineMode(modes[idx])
    end
    configFrame.outlineButton = SettingsDialog.createButton(fontsPage, 134, 24, "", function(_, mouseBtn)
        cycleOutline(mouseBtn == "RightButton" and -1 or 1)
    end, "steel")
    configFrame.outlineButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    configFrame.outlineButton:SetPoint("TOPLEFT", 177, -40)
    SettingsDialog.attachTip(configFrame.outlineButton, "TIP_OUTLINE")

    configFrame.testButton = SettingsDialog.createButton(fontsPage, 100, 24, "", function()
        if SettingsDialog.toggleTestWindow then SettingsDialog.toggleTestWindow() end
    end, "steel")
    configFrame.testButton:SetPoint("TOPLEFT", 316, -40)
    SettingsDialog.attachTip(configFrame.testButton, "TIP_TEST")

    local function makeReloadButton(secure)
        local tpl = secure and "SecureActionButtonTemplate,BackdropTemplate" or "BackdropTemplate"
        local btn = SettingsDialog.createButton(fontsPage, 99, 24, "", nil, "steel", tpl)
        btn:SetPoint("TOPLEFT", 421, -40)
        SettingsDialog.attachTip(btn, "TIP_RELOAD")
        if secure then
            btn._isSecure = true
            if btn.RegisterForClicks then btn:RegisterForClicks("LeftButtonUp") end
            if btn.SetAttribute then
                btn:SetAttribute("useOnKeyDown", false)
                btn:SetAttribute("type", "macro")
                btn:SetAttribute("macrotext", "/stopmacro [combat]\n/reload")
            end
            if btn.HookScript then
                btn:HookScript("PreClick", function()
                    if type(InCombatLockdown) == "function" and InCombatLockdown() and ns.Print then
                        local isKo = ns.ActiveLocale and ns:ActiveLocale() == "koKR"
                        ns:Print(isKo and "전투 중에는 UI를 다시 불러올 수 없습니다." or "Cannot reload UI during combat.")
                    end
                end)
            end
        else
            btn:SetScript("OnClick", function()
                if ns.Print then
                    local isKo = ns.ActiveLocale and ns:ActiveLocale() == "koKR"
                    ns:Print(isKo and "전투 중에는 UI를 다시 불러올 수 없습니다." or "Cannot reload UI during combat.")
                end
            end)
        end
        return btn
    end
    -- 보안 버튼이 붙어 있으면 창 전체가 보호되어 전투 중 열기·닫기·이동이 막힌다. 전투가 시작되면 보안 버튼을
    -- 창에서 떼고 일반 버튼을 대신 보이며, 전투가 끝나면 되돌린다.
    do
        local plainBtn, secureBtn = makeReloadButton(false), nil
        configFrame.reloadButton = plainBtn
        local function swapReloadButton(secure)
            if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
            if secure then
                secureBtn = secureBtn or makeReloadButton(true)
                secureBtn:SetParent(fontsPage)
                secureBtn:SetFrameLevel(plainBtn:GetFrameLevel())
                secureBtn:ClearAllPoints()
                secureBtn:SetPoint("TOPLEFT", 421, -40)
                secureBtn:Show()
                plainBtn:Hide()
            else
                plainBtn:Show()
                if secureBtn then
                    secureBtn:Hide()
                    secureBtn:ClearAllPoints()
                    secureBtn:SetParent(UIParent)
                end
            end
            local btn = secure and secureBtn or plainBtn
            btn.bzTone = configFrame.reloadButton.bzTone
            configFrame.reloadButton = btn
            SettingsDialog.setButtonText(btn, ns:L("RELOAD_SHORT"))
            paintButtonState(btn)
        end
        local watch = CreateFrame("Frame")
        watch:RegisterEvent("PLAYER_REGEN_DISABLED")
        watch:RegisterEvent("PLAYER_REGEN_ENABLED")
        watch:SetScript("OnEvent", function(_, event) swapReloadButton(event == "PLAYER_REGEN_ENABLED") end)
        SettingsDialog.setButtonText(plainBtn, ns:L("RELOAD_SHORT"))
        swapReloadButton(true)
    end

    -- 1-Click Typography Presets grid (3 per row)
    configFrame.presetLabel = ns.UIKit:CreateLabel(fontsPage, "GameFontHighlightSmall", "TOPLEFT", fontsPage, "TOPLEFT", 2, PRESET_Y - 3, Theme.textMuted)
    configFrame.presetLabel:SetWidth(94)
    configFrame.presetLabel:SetWordWrap(false)
    configFrame.presetButtons = {}
    local pGap = 6
    local pAvail = (WINDOW_WIDTH - 40) - 98
    local pBtnW = math.floor((pAvail - pGap * (pCols - 1)) / pCols)
    for idx, preset in ipairs(presets) do
        local rowIdx = math.floor((idx - 1) / pCols)
        local colIdx = (idx - 1) % pCols
        local btn = SettingsDialog.createButton(fontsPage, pBtnW, PRESET_H, "", function()
            ns:ApplyTypographyPreset(preset.key)
        end, "steel")
        btn:SetPoint("TOPLEFT", 98 + colIdx * (pBtnW + pGap), PRESET_Y - rowIdx * PRESET_STRIDE)
        btn.presetKey = preset.key
        SettingsDialog.attachTip(btn, "TIP_PRESET_" .. preset.key)
        configFrame.presetButtons[idx] = btn
    end

    configFrame.blocks = {}
    for index, targetKey in ipairs(ns.TARGET_ORDER) do
        configFrame.blocks[targetKey] = SettingsDialog.buildTargetBlock(fontsPage, targetKey, index, blocksTop)
    end

    -- Independent Quest & Gossip Text Scale row
    local qCard = CreateFrame("Frame", nil, fontsPage, "BackdropTemplate")
    qCard:SetSize(WINDOW_WIDTH - 40, 34)
    qCard:SetPoint("TOPLEFT", 0, blocksTop - #ns.TARGET_ORDER * BLOCK_HEIGHT - 2)
    applyPanelChrome(qCard, "card", nil, Theme.bgSecondary, Theme.border, true)
    SettingsDialog.attachTip(qCard, "TIP_QUEST_SCALE")

    qCard.title = ns.UIKit:CreateLabel(qCard, "GameFontHighlight", "LEFT", qCard, "LEFT", 12, 0, Theme.textBody)
    qCard.title:SetWidth(270)
    qCard.title:SetWordWrap(false)

    local function bumpQuestScale(delta)
        local step = (IsShiftKeyDown and IsShiftKeyDown()) and 10 or (ns.QUEST_SCALE_STEP or 5)
        ns:SetQuestScale((ns:GetQuestScale() or 100) + delta * step)
    end
    qCard.minusBtn = SettingsDialog.createButton(qCard, 26, 22, "-", function() bumpQuestScale(-1) end, "steel")
    qCard.minusBtn:SetPoint("RIGHT", qCard, "RIGHT", -114, 0)
    SettingsDialog.attachTip(qCard.minusBtn, "TIP_QUEST_SCALE")

    qCard.valBtn = SettingsDialog.createButton(qCard, 74, 22, "100%", function(_, mouseBtn)
        if mouseBtn == "RightButton" then ns:SetQuestScale(100) end
    end, "steel")
    qCard.valBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    qCard.valBtn:SetPoint("RIGHT", qCard, "RIGHT", -36, 0)
    SettingsDialog.attachTip(qCard.valBtn, "TIP_QUEST_SCALE")

    qCard.plusBtn = SettingsDialog.createButton(qCard, 26, 22, "+", function() bumpQuestScale(1) end, "steel")
    qCard.plusBtn:SetPoint("RIGHT", qCard, "RIGHT", -6, 0)
    SettingsDialog.attachTip(qCard.plusBtn, "TIP_QUEST_SCALE")
    configFrame.questScaleCard = qCard

    -- Tab 2: Advanced & Custom Fonts
    local advPage = configFrame.pages.advanced
    if ns:FamilySupported() then
        configFrame.familyButton = SettingsDialog.createButton(advPage, 254, 28, "", SettingsDialog.toggleFamilyWindow, "steel")
        configFrame.familyButton:SetPoint("TOPLEFT", 0, -6)
        SettingsDialog.attachTip(configFrame.familyButton, "TIP_FAMILY")
    end
    configFrame.diagButton = SettingsDialog.createButton(advPage, configFrame.familyButton and 254 or (WINDOW_WIDTH - 40), 28, "", function()
        if ns.ShowFontDiagnostics then ns:ShowFontDiagnostics() end
    end, "steel")
    configFrame.diagButton:SetPoint("TOPRIGHT", 0, -6)

    SettingsDialog.buildCustomSection(advPage, -44)

    -- Footer: Full-width Reset Position, Reset Fonts, Gold Donate, and Green Close bar (AGENTS.md)
    local footerLine = configFrame:CreateTexture(nil, "ARTWORK")
    footerLine:SetColorTexture(Theme.border[1], Theme.border[2], Theme.border[3], 0.7)
    footerLine:SetPoint("BOTTOMLEFT", 12, 114)
    footerLine:SetPoint("BOTTOMRIGHT", -12, 114)
    footerLine:SetHeight(1)

    configFrame.resetPosButton = SettingsDialog.createButton(configFrame, WINDOW_WIDTH - 40, 24, "", function()
        if ns.db then ns.db.windowPos = nil end
        configFrame:ClearAllPoints()
        configFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        if pickerFrame then
            pickerFrame:ClearAllPoints()
            pickerFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
        if familyFrame then
            familyFrame:ClearAllPoints()
            familyFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
        local testWin = rawget(_G, "BayzUIFontTestWindow")
        if testWin and testWin.ClearAllPoints then
            testWin:ClearAllPoints()
            testWin:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
        if ns.Print then ns:Print(ns:L("MSG_RESET_POS")) end
    end, "steel")
    configFrame.resetPosButton:SetPoint("BOTTOMLEFT", 20, 86)
    SettingsDialog.attachTip(configFrame.resetPosButton, "TIP_RESET_POS")

    configFrame.resetButton = SettingsDialog.createButton(configFrame, WINDOW_WIDTH - 40, 24, "", function() ns:ResetAllTargets() end, "steel")
    configFrame.resetButton:SetPoint("BOTTOMLEFT", 20, 58)
    SettingsDialog.attachTip(configFrame.resetButton, "TIP_RESET")

    configFrame.donateButton = SettingsDialog.createButton(configFrame, WINDOW_WIDTH - 40, 24, "", function()
        if ns.ShowDonate then ns:ShowDonate() end
    end, "gold")
    configFrame.donateButton:SetPoint("BOTTOMLEFT", 20, 30)

    configFrame.footerHint = ns.UIKit:CreateLabel(configFrame, "GameFontHighlightSmall", "BOTTOMLEFT", configFrame, "BOTTOMLEFT", 20, 8, Theme.textMuted)
    configFrame.footerHint:SetWidth(WINDOW_WIDTH - 150)
    configFrame.footerHint:SetJustifyH("LEFT")
    configFrame.footerHint:SetWordWrap(false)
    SettingsDialog.attachTip(configFrame.footerHint, "TIP_ALL_HINT")

    configFrame.closeFooterButton = SettingsDialog.createButton(configFrame, 96, 22, "", function() configFrame:Hide() end, "green")
    configFrame.closeFooterButton:SetPoint("BOTTOMRIGHT", -20, 4)

    SettingsDialog.selectTab("fonts")
    configFrame:Hide()
    return configFrame
end

function ns:RefreshOptions()
    if not configFrame or not configFrame:IsShown() then return end
    configFrame.titleText:SetText(self:L("TITLE"))
    SettingsDialog.refreshLanguageButton()
    local subMaxW = math.max(180, WINDOW_WIDTH - LANGUAGE_BUTTON_WIDTH - 140)
    configFrame.subtitle:SetText(self:L("SIMPLE_SUBTITLE"))
    configFrame.subtitle:SetJustifyH("LEFT")
    configFrame.subtitle:SetWidth(subMaxW)
    configFrame.subtitle:SetWordWrap(false)
    ns.UIKit:FitFontString(configFrame.subtitle, subMaxW, 1)

    if configFrame.tabs then
        if configFrame.tabs[1] then
            configFrame.tabs[1].label:SetText(self:L("TAB_FONTS"))
            ns.UIKit:FitFontString(configFrame.tabs[1].label, 240, 1)
        end
        if configFrame.tabs[2] then
            configFrame.tabs[2].label:SetText(self:L("TAB_ADVANCED"))
            ns.UIKit:FitFontString(configFrame.tabs[2].label, 240, 1)
        end
    end

    local activePreset = self.GetActivePresetKey and self:GetActivePresetKey() or nil
    local outlineMode = self.GetOutlineMode and self:GetOutlineMode() or "inherit"
    local needsRelog = self:NeedsRelog("combat") or self:NeedsRelog("nameplate")
    local pendingCombat = self.HasPendingWorldTextScale and self:HasPendingWorldTextScale() or false

    if configFrame.kpiTiles then
        local uiEntry = self:TargetFontEntry("ui")
        local fontTile = configFrame.kpiTiles.font
        if fontTile then
            fontTile.label:SetText(self:L("KPI_FONT"))
            local fontVal = activePreset and self:L("PRESET_" .. activePreset)
                or (uiEntry and (uiEntry.name:gsub("^BayzUI ", "")) or self:L("KPI_DEFAULT_SHORT"))
            fontTile.value:SetText(fontVal)
            fontTile.value:SetTextColor(unpack(Theme.accent))
            ns.UIKit:FitFontString(fontTile.value, 112, 1)
        end

        local scaleTile = configFrame.kpiTiles.scale
        if scaleTile then
            scaleTile.label:SetText(self:L("KPI_SCALE"))
            local lo, hi = 999, 0
            for _, tk in ipairs(self.TARGET_ORDER) do
                if tk ~= "chat" then
                    local sc = tonumber(self:TargetConfig(tk).scale) or 100
                    if sc < lo then lo = sc end
                    if sc > hi then hi = sc end
                end
            end
            scaleTile.value:SetText(lo == hi and (lo .. "%") or (lo .. "%-" .. hi .. "%"))
            scaleTile.value:SetTextColor(unpack(Theme.textBody))
            ns.UIKit:FitFontString(scaleTile.value, 112, 1)
        end

        local outTile = configFrame.kpiTiles.outline
        if outTile then
            outTile.label:SetText(self:L("KPI_OUTLINE"))
            outTile.value:SetText(self:L("OUTLINE_" .. outlineMode))
            outTile.value:SetTextColor(unpack(outlineMode == "inherit" and Theme.textBody or { 0.45, 0.85, 0.96, 1 }))
            ns.UIKit:FitFontString(outTile.value, 112, 1)
        end

        local covTile = configFrame.kpiTiles.coverage
        if covTile then
            covTile.label:SetText(self:L("KPI_COVERAGE"))
            if needsRelog then
                covTile.value:SetText(self:L("KPI_RELOG"))
                covTile.value:SetTextColor(unpack(Theme.warning))
            elseif pendingCombat then
                covTile.value:SetText(self:L("KPI_COMBAT_WAIT"))
                covTile.value:SetTextColor(unpack(Theme.warning))
            else
                local have, total = scriptCoverageCount(uiEntry)
                if have then
                    covTile.value:SetText(have .. " / " .. total)
                    if have >= total then
                        covTile.value:SetTextColor(0.34, 0.78, 0.59, 1)
                    else
                        covTile.value:SetTextColor(unpack(Theme.warning))
                    end
                else
                    covTile.value:SetText("—")
                    covTile.value:SetTextColor(unpack(Theme.textMuted))
                end
            end
            ns.UIKit:FitFontString(covTile.value, 112, 1)
        end
    end

    SettingsDialog.setButtonText(configFrame.allFontButton, self:L("ALL_FONTS"))
    if configFrame.outlineButton then
        SettingsDialog.setButtonText(configFrame.outlineButton, string.format(self:L("OUTLINE_LABEL"), self:L("OUTLINE_" .. outlineMode)))
        configFrame.outlineButton.bzTone = outlineMode == "inherit" and "steel" or "blue"
        paintButtonState(configFrame.outlineButton)
    end
    if configFrame.presetLabel then
        configFrame.presetLabel:SetText(self:L("PRESET_LABEL"))
        ns.UIKit:FitFontString(configFrame.presetLabel, 92, 1)
    end
    for _, btn in ipairs(configFrame.presetButtons or {}) do
        SettingsDialog.setButtonText(btn, self:L("PRESET_" .. btn.presetKey))
        btn.bzTone = (activePreset == btn.presetKey) and "blue" or "steel"
        paintButtonState(btn)
    end
    for targetKey, block in pairs(configFrame.blocks) do
        SettingsDialog.refreshTargetBlock(targetKey, block)
    end
    if configFrame.questScaleCard then
        local qc = configFrame.questScaleCard
        local qPct = self.GetQuestScale and self:GetQuestScale() or 100
        qc.title:SetText(self:L("QUEST_SCALE_LABEL"))
        ns.UIKit:FitFontString(qc.title, 266, 1)
        SettingsDialog.setButtonText(qc.valBtn, qPct == 100 and self:L("QUEST_SCALE_AUTO") or (tostring(qPct) .. "%"))
        qc.valBtn.bzTone = qPct == 100 and "steel" or "blue"
        paintButtonState(qc.valBtn)
    end
    if configFrame.resetPosButton then SettingsDialog.setButtonText(configFrame.resetPosButton, self:L("RESET_POS")) end
    SettingsDialog.setButtonText(configFrame.resetButton, self:L("RESET_ALL"))
    if configFrame.reloadButton then
        SettingsDialog.setButtonText(configFrame.reloadButton, self:L("RELOAD_SHORT"))
        configFrame.reloadButton.bzTone = (needsRelog or pendingCombat) and "gold" or "steel"
        paintButtonState(configFrame.reloadButton)
    end
    if configFrame.testButton then SettingsDialog.setButtonText(configFrame.testButton, self:L("TEST_OPEN_SHORT")) end
    if configFrame.familyButton then SettingsDialog.setButtonText(configFrame.familyButton, self:L("FAMILY_BUTTON")) end
    if configFrame.diagButton then SettingsDialog.setButtonText(configFrame.diagButton, self:L("DIAG_BTN")) end
    if configFrame.donateButton then
        SettingsDialog.setButtonText(configFrame.donateButton, self:L("SUPPORT_BTN"))
    end
    if configFrame.closeFooterButton then
        SettingsDialog.setButtonText(configFrame.closeFooterButton, self:L("CLOSE_BTN"))
    end
    if configFrame.footerHint then
        configFrame.footerHint:SetText(self:L("FOOTER_HINT"))
        ns.UIKit:FitFontString(configFrame.footerHint, WINDOW_WIDTH - 150, 1)
    end
    SettingsDialog.refreshCustomSection()
    if SettingsDialog.refreshTestWindow then SettingsDialog.refreshTestWindow() end
    SettingsDialog.refreshFamilyWindow()
    if pickerFrame and pickerFrame:IsShown() then SettingsDialog.applyPickerFilter() end
end

function ns:OpenOptions()
    SettingsDialog.build()
    configFrame:Show()
    configFrame:Raise()
    self:RefreshOptions()
end

function ns:ShowDonate()
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.OpenDonate) == "function" then
        local isKo = (self:ActiveLocale() == "koKR")
        lib.OpenDonate({
            url = self.DONATE_URL,
            icon = self.ADDON_PATH .. "Media\\Icon",
            text = function(ko, en) return isKo and ko or en end,
        })
    end
end

function ns:ToggleOptions()
    SettingsDialog.build()
    if configFrame:IsShown() then
        configFrame:Hide()
    else
        self:OpenOptions()
    end
end
