local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall, rawget = type, pairs, ipairs, tonumber, tostring, select, pcall, rawget

local SAMPLE = "大家好 小龍女 扫荡者 · 가나다 ABC"
local diagFrame
local diagAllFamily, diagMixedFamily

local function ensureDiagFamily(slot, name, members)
    if slot then
        if type(slot.GetFontObjectForAlphabet) == "function" then
            for _, m in ipairs(members) do
                local okObj, obj = pcall(slot.GetFontObjectForAlphabet, slot, m.alphabet)
                if okObj and obj and type(obj.SetFont) == "function" then
                    pcall(obj.SetFont, obj, m.file, m.height, m.flags or "")
                end
            end
        end
        return true, slot
    end
    if type(CreateFontFamily) ~= "function" then return false, nil end
    return pcall(CreateFontFamily, name, members)
end

function ns:ShowFontDiagnostics()
    local jua = self.FONT_PATH .. "BayzUI-Jua.ttf"
    if not diagFrame then
        local accent = { 252 / 255, 196 / 255, 101 / 255 }
        diagFrame = CreateFrame("Frame", "BayzUIFontChangerDiag", UIParent, "BackdropTemplate")
        diagFrame:SetSize(620, 284)
        diagFrame:SetPoint("CENTER", 0, 120)
        diagFrame:SetFrameStrata("DIALOG")
        diagFrame:SetClampedToScreen(true)
        diagFrame:EnableMouse(true)
        diagFrame:SetMovable(true)
        diagFrame:RegisterForDrag("LeftButton")
        diagFrame:SetScript("OnDragStart", diagFrame.StartMoving)
        diagFrame:SetScript("OnDragStop", diagFrame.StopMovingOrSizing)
        local look = rawget(_G, "BayzUILook")
        if type(look) == "table" and type(look.Panel) == "function" then
            look.Panel(diagFrame, "window")
        else
            ns.UIKit:ApplySurface(diagFrame, ns.UIKit.Theme.bgPrimary, ns.UIKit.Theme.accent)
            if ns.Skin then ns.Skin.Window(diagFrame) end
        end
        if type(look) == "table" and type(look.WindowRim) == "function" then
            look.WindowRim(diagFrame, accent)
        end
        if UISpecialFrames then tinsert(UISpecialFrames, "BayzUIFontChangerDiag") end
        local gp = _G.BayzUI_GamePad or ns.GamePad
        if gp and type(gp.RegisterWindow) == "function" then gp.RegisterWindow(diagFrame) end

        local title
        if ns.SettingsDialog and type(ns.SettingsDialog.createSubHeader) == "function" then
            _, title = ns.SettingsDialog.createSubHeader(diagFrame, { height = 40, draggable = true, title = ns:L("DIAG_TITLE") })
        else
            local header = CreateFrame("Frame", nil, diagFrame)
            header:SetPoint("TOPLEFT", diagFrame, "TOPLEFT", 1, -1)
            header:SetPoint("TOPRIGHT", diagFrame, "TOPRIGHT", -1, -1)
            header:SetHeight(40)
            header:EnableMouse(true)
            header:RegisterForDrag("LeftButton")
            header:SetScript("OnDragStart", function() diagFrame:StartMoving() end)
            header:SetScript("OnDragStop", function() diagFrame:StopMovingOrSizing() end)

            local topBar = header:CreateTexture(nil, "ARTWORK", nil, 3)
            topBar:SetColorTexture(accent[1], accent[2], accent[3], 1)
            topBar:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
            topBar:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, 0)
            topBar:SetHeight(2)

            local accentLine = header:CreateTexture(nil, "ARTWORK", nil, 2)
            accentLine:SetColorTexture(accent[1], accent[2], accent[3], 0.85)
            accentLine:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
            accentLine:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
            accentLine:SetHeight(2)

            title = ns.UIKit:CreateLabel(header, "GameFontNormal", "LEFT", header, "LEFT", 14, 0, accent, ns:L("DIAG_TITLE"))
            title:SetJustifyH("LEFT")
            title:SetWordWrap(false)
            header.title = title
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
                leftMark:SetColorTexture(accent[1], accent[2], accent[3], 1)
                leftMark:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
                leftMark:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
                leftMark:SetWidth(3)
            end
            diagFrame.header = header

            local close
            if ns.SettingsDialog and type(ns.SettingsDialog.createButton) == "function" then
                close = ns.SettingsDialog.createButton(header, 22, 22, "X", function() diagFrame:Hide() end, "red")
            else
                close = CreateFrame("Button", nil, header, "BackdropTemplate")
                close:SetSize(22, 22)
                ns.UIKit:ApplySurface(close, { 0.227, 0.110, 0.118, 1 }, { 0.878, 0.388, 0.361, 1 })
                close.label = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                close.label:SetPoint("CENTER")
                close.label:SetJustifyH("CENTER")
                close.label:SetText("X")
                if ns.Skin then ns.Skin.Button(close, "red") end
                close:SetScript("OnClick", function() diagFrame:Hide() end)
            end
            close:SetPoint("RIGHT", header, "RIGHT", -10, 0)
            if type(look) == "table" and type(look.ControlIcon) == "function" then
                pcall(look.ControlIcon, close, "close", 14, close.label, true)
            end
            diagFrame.close = close
        end
        diagFrame.title = title

        diagFrame.rows = {}
        for index = 1, 4 do
            local top = -52 - (index - 1) * 56
            local card = CreateFrame("Frame", nil, diagFrame)
            card:SetPoint("TOPLEFT", diagFrame, "TOPLEFT", 12, top)
            card:SetPoint("TOPRIGHT", diagFrame, "TOPRIGHT", -12, top)
            card:SetHeight(50)
            if type(look) == "table" and type(look.Panel) == "function" then
                look.Panel(card, "card")
            else
                local bg = card:CreateTexture(nil, "BACKGROUND", nil, 0)
                bg:SetAllPoints(card)
                bg:SetColorTexture(0.75, 0.86, 0.96, (index % 2 == 1) and 0.08 or 0.11)
            end
            local label = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            label:SetPoint("TOPLEFT", 8, -6)
            local text = card:CreateFontString(nil, "OVERLAY")
            text:SetPoint("TOPLEFT", 8, -22)
            diagFrame.rows[index] = { bg = card, label = label, text = text }
        end
    end
    if diagFrame.title then diagFrame.title:SetText(ns:L("DIAG_TITLE")) end
    local rows = diagFrame.rows
    local results = {}

    local ok1 = pcall(rows[1].text.SetFont, rows[1].text, jua, 22, "")
    rows[1].label:SetText("1) SetFont(BayzUI Jua)  ok=" .. tostring(ok1))
    results[1] = ok1

    local members = {}
    for _, alphabet in ipairs(self.FAMILY_ALPHABETS) do
        members[#members + 1] = { alphabet = alphabet, file = jua, height = 22, flags = "" }
    end
    local okFamily, family = ensureDiagFamily(diagAllFamily, "BayzUIFontChangerDiagAll", members)
    if okFamily and family then diagAllFamily = family end
    local okSet = okFamily and family and pcall(rows[2].text.SetFontObject, rows[2].text, family)
    rows[2].label:SetText("2) CreateFontFamily(all = Jua)  create=" .. tostring(okFamily) .. "  apply=" .. tostring(okSet)
        .. (okFamily and "" or ("  " .. tostring(family))))
    if not okSet then rows[2].text:SetFontObject(GameFontHighlight) end

    local gameFont = STANDARD_TEXT_FONT
    local mixed = {}
    for _, alphabet in ipairs(self.FAMILY_ALPHABETS) do
        local chinese = alphabet == "simplifiedchinese" or alphabet == "traditionalchinese"
        mixed[#mixed + 1] = { alphabet = alphabet, file = chinese and jua or gameFont, height = 22, flags = "" }
    end
    local okMixed, mixedFamily = ensureDiagFamily(diagMixedFamily, "BayzUIFontChangerDiagMixed", mixed)
    if okMixed and mixedFamily then diagMixedFamily = mixedFamily end
    local okSet3 = okMixed and mixedFamily and pcall(rows[3].text.SetFontObject, rows[3].text, mixedFamily)
    rows[3].label:SetText("3) family(Chinese = Jua, others = game font)  apply=" .. tostring(okSet3))
    if not okSet3 then rows[3].text:SetFontObject(GameFontHighlight) end

    rows[4].text:SetFontObject(ChatFontNormal)
    rows[4].label:SetText("4) ChatFontNormal (game)  " .. tostring(select(1, ChatFontNormal:GetFont())))

    for _, row in ipairs(rows) do
        row.text:SetText(SAMPLE)
        row.text:SetTextColor(1, 1, 1)
    end
    diagFrame:Show()
    self:Print("locale=" .. tostring(GetLocale()) .. "  CreateFontFamily=" .. tostring(CreateFontFamily ~= nil)
        .. "  STANDARD_TEXT_FONT=" .. tostring(STANDARD_TEXT_FONT))
end
