local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall, rawget = type, pairs, ipairs, tonumber, tostring, select, pcall, rawget

local SettingsDialog = ns.SettingsDialog
local Theme = ns.UIKit.Theme

local TEST_LINES = {
    { key = "korean",   alphabet = "korean",            sample = "다람쥐 헌 쳇바퀴에 타고파 · 대족장 드랄" },
    { key = "latin",    alphabet = "roman",             sample = "Ŝtěfän Ørjåsæter Çağrı Łódź ÀÉÎÕÜß" },
    { key = "cyrillic", alphabet = "russian",           sample = "Съешь же ещё этих мягких булок" },
    { key = "greek",    alphabet = "roman",             sample = "Ξεσκεπάζω την ψυχοφθόρα βδελυγμία" },
    { key = "chinese",  alphabet = "simplifiedchinese", sample = "小龍女 大家好 一起刷副本吗 臺灣 謝謝" },
    { key = "japanese", alphabet = "roman",             sample = "さくら カタカナ こんにちは" },
    { key = "symbols",  alphabet = "roman",             sample = "★☆♥♡♪→←✓※●◆■▲…«»€©™" },
}
local SAMPLE_SIZE = 15
local ROW_HEIGHT = 26

local testFrame
local testTargetKey = "chat"

function SettingsDialog.testEntryFor(targetKey, line)
    local cfg = ns:TargetConfig(targetKey)
    local entry = ns:TargetFontEntry(targetKey)
    if entry and entry.family then
        local memberId = ns.db.family[line.alphabet]
        return memberId and memberId ~= "default" and ns:ResolveFont(memberId) or nil
    end
    if entry and entry.autoMix and ns:FamilySupported() and line.key == "chinese" then
        return ns:ResolveFont("bundled:worldsans")
    end
    return entry
end

function SettingsDialog.testStatus(entry, coverageKey)
    local coverage = ns:FontCoverage(entry, coverageKey)
    if coverage == nil then return ns:L("STATUS_UNKNOWN"), Theme.textMuted end
    if coverage >= 0.99 then return ns:L("STATUS_OK"), { 0.45, 0.85, 0.45, 1 } end
    if coverage > 0 then return ns:L("STATUS_PART"), Theme.warning end
    return ns:L("STATUS_NONE"), Theme.warning
end

local function positionTestWindow()
    local parent = SettingsDialog.configFrame
    if not (testFrame and parent) then return end
    testFrame:ClearAllPoints()
    local left = parent.GetLeft and parent:GetLeft()
    local testWidth = testFrame.GetWidth and testFrame:GetWidth() or 470
    if issecretvalue and (issecretvalue(left) or issecretvalue(testWidth)) then
        left = nil
    end
    if type(left) == "number" and (left - 8 - testWidth) < 12 then
        testFrame:SetPoint("TOPLEFT", parent, "TOPRIGHT", 8, 0)
    else
        testFrame:SetPoint("TOPRIGHT", parent, "TOPLEFT", -8, 0)
    end
end

function SettingsDialog.buildTestWindow()
    if testFrame then return testFrame end
    local parent = SettingsDialog.configFrame
    testFrame = CreateFrame("Frame", "BayzUIFontChangerTest", parent, "BackdropTemplate")
    testFrame:SetSize(470, 214 + #TEST_LINES * ROW_HEIGHT)
    testFrame:SetFrameStrata("DIALOG")
    testFrame:SetFrameLevel(parent:GetFrameLevel() + 10)
    testFrame:SetClampedToScreen(true)
    testFrame:SetMovable(true)
    testFrame:EnableMouse(true)
    testFrame:RegisterForDrag("LeftButton")
    testFrame:SetScript("OnDragStart", testFrame.StartMoving)
    testFrame:SetScript("OnDragStop", testFrame.StopMovingOrSizing)
    ns.UIKit:ApplySurface(testFrame, Theme.bgPrimary, Theme.accent)
    if ns.Skin then ns.Skin.Window(testFrame) end
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.WindowRim) == "function" then look.WindowRim(testFrame, Theme.accent) end
    if UISpecialFrames then tinsert(UISpecialFrames, "BayzUIFontChangerTest") end
    local gp = _G.BayzUI_GamePad or ns.GamePad
    if gp and type(gp.RegisterWindow) == "function" then gp.RegisterWindow(testFrame) end

    local _, title = SettingsDialog.createSubHeader(testFrame, { height = 40, draggable = true })
    testFrame.title = title
    testFrame.hint = ns.UIKit:CreateLabel(testFrame, "GameFontHighlightSmall", "TOPLEFT", testFrame, "TOPLEFT", 16, -48, Theme.textMuted)
    testFrame.hint:SetWidth(438)
    testFrame.hint:SetJustifyH("LEFT")

    testFrame.targetButton = SettingsDialog.createButton(testFrame, 438, 26, "", function()
        for index, targetKey in ipairs(ns.TARGET_ORDER) do
            if targetKey == testTargetKey then
                testTargetKey = ns.TARGET_ORDER[index % #ns.TARGET_ORDER + 1]
                break
            end
        end
        SettingsDialog.refreshTestWindow()
    end)
    testFrame.targetButton:SetPoint("TOPLEFT", 16, -80)
    SettingsDialog.attachTip(testFrame.targetButton, "TIP_TEST_TARGET")

    testFrame.rows = {}
    for index, line in ipairs(TEST_LINES) do
        local top = -114 - (index - 1) * ROW_HEIGHT
        local row = {}
        row.bg = testFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
        row.bg:SetPoint("TOPLEFT", testFrame, "TOPLEFT", 14, top)
        row.bg:SetPoint("TOPRIGHT", testFrame, "TOPRIGHT", -14, top)
        row.bg:SetHeight(ROW_HEIGHT - 2)
        row.bg:SetColorTexture(0.75, 0.86, 0.96, (index % 2 == 1) and 0.08 or 0.11)
        row.label = ns.UIKit:CreateLabel(testFrame, "GameFontHighlightSmall", "TOPLEFT", testFrame, "TOPLEFT", 20, top - 6, Theme.textMuted)
        row.label:SetWidth(76)
        row.label:SetJustifyH("LEFT")
        row.sample = testFrame:CreateFontString(nil, "OVERLAY")
        row.sample:SetPoint("TOPLEFT", 100, top - 3)
        row.sample:SetWidth(276)
        row.sample:SetJustifyH("LEFT")
        row.sample:SetWordWrap(false)
        row.sample:SetTextColor(unpack(Theme.textBody))
        row.status = ns.UIKit:CreateLabel(testFrame, "GameFontHighlightSmall", "TOPRIGHT", testFrame, "TOPRIGHT", -20, top - 6, Theme.textMuted)
        row.status:SetWidth(74)
        row.status:SetJustifyH("RIGHT")
        testFrame.rows[index] = row
    end

    local inputTop = -124 - #TEST_LINES * ROW_HEIGHT
    testFrame.inputLabel = ns.UIKit:CreateLabel(testFrame, "GameFontHighlightSmall", "TOPLEFT", testFrame, "TOPLEFT", 16, inputTop, Theme.textMuted)
    local input = CreateFrame("EditBox", nil, testFrame, "BackdropTemplate")
    input:SetSize(438, 26)
    input:SetPoint("TOPLEFT", 16, inputTop - 16)
    ns.UIKit:ApplySurface(input, Theme.bgInput, Theme.border)
    if ns.Skin then ns.Skin.Input(input) end
    input:SetTextInsets(8, 8, 0, 0)
    input:SetAutoFocus(false)
    input:SetFontObject(ChatFontNormal)
    input:SetScript("OnTextChanged", function() SettingsDialog.refreshTestPreview() end)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    input:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    if SettingsDialog.attachInputFocusBorder then SettingsDialog.attachInputFocusBorder(input) end
    testFrame.input = input
    SettingsDialog.attachTip(input, "TIP_TEST_INPUT")

    local previewStrip = testFrame:CreateTexture(nil, "ARTWORK")
    previewStrip:SetColorTexture(0.047, 0.067, 0.086, 0.72)
    previewStrip:SetPoint("TOPLEFT", testFrame, "TOPLEFT", 16, inputTop - 48)
    previewStrip:SetPoint("TOPRIGHT", testFrame, "TOPRIGHT", -16, inputTop - 48)
    previewStrip:SetHeight(26)

    testFrame.preview = testFrame:CreateFontString(nil, "OVERLAY")
    testFrame.preview:SetPoint("LEFT", previewStrip, "LEFT", 8, 0)
    testFrame.preview:SetPoint("RIGHT", previewStrip, "RIGHT", -8, 0)
    testFrame.preview:SetJustifyH("LEFT")
    testFrame.preview:SetWordWrap(false)
    testFrame.preview:SetTextColor(unpack(Theme.textBody))

    parent:HookScript("OnHide", function() testFrame:Hide() end)
    positionTestWindow()
    testFrame:Hide()
    return testFrame
end

function SettingsDialog.renderTargetFont(fontString, targetKey)
    local cfg = ns:TargetConfig(targetKey)
    local scale = targetKey == "chat" and 1 or (cfg.scale or 100) / 100
    SettingsDialog.renderFontSample(fontString, ns:TargetFontEntry(targetKey), targetKey, math.floor(SAMPLE_SIZE * scale + 0.5))
end

function SettingsDialog.refreshTestPreview()
    if not (testFrame and testFrame:IsShown()) then return end
    SettingsDialog.renderTargetFont(testFrame.preview, testTargetKey)
    local text = testFrame.input:GetText()
    testFrame.preview:SetText(text ~= "" and text or "|cff63727B" .. ns:L("TEST_INPUT_EMPTY") .. "|r")
end

function SettingsDialog.refreshTestWindow()
    if not (testFrame and testFrame:IsShown()) then return end
    testFrame.title:SetText(ns:L("TEST_TITLE"))
    ns.UIKit:FitFontString(testFrame.title, 406, 1)
    testFrame.hint:SetText(ns:L("TEST_HINT"))
    testFrame.inputLabel:SetText(ns:L("TEST_INPUT"))
    local entry = ns:TargetFontEntry(testTargetKey)
    SettingsDialog.setButtonText(testFrame.targetButton, string.format(ns:L("TEST_TARGET"), ns:L("TARGET_" .. testTargetKey), entry and entry.name or ns:L("FONT_DEFAULT")))
    local singleFile = testTargetKey == "combat" or testTargetKey == "nameplate"
    for index, line in ipairs(TEST_LINES) do
        local row = testFrame.rows[index]
        row.label:SetText(ns:L("LANG_" .. line.key))
        ns.UIKit:FitFontString(row.label, 76, 1)
        SettingsDialog.renderTargetFont(row.sample, testTargetKey)
        row.sample:SetText(line.sample)
        local drawingEntry = SettingsDialog.testEntryFor(testTargetKey, line)
        if singleFile and entry and entry.family then

            drawingEntry = ns:ResolveFont("bundled:worldsans")
        elseif singleFile and entry and entry.autoMix then

            drawingEntry = entry
        end
        local statusText, color = SettingsDialog.testStatus(drawingEntry, line.key)
        row.status:SetText(statusText)
        ns.UIKit:FitFontString(row.status, 74, 1)
        row.status:SetTextColor(color[1], color[2], color[3])
    end
    SettingsDialog.refreshTestPreview()
end

function SettingsDialog.toggleTestWindow()
    SettingsDialog.buildTestWindow()
    local willShow = not testFrame:IsShown()
    if willShow then positionTestWindow() end
    testFrame:SetShown(willShow)
    SettingsDialog.refreshTestWindow()
end
