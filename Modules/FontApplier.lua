local ADDON_NAME, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local FontApplier = ns.FontApplier or {}
ns.FontApplier = FontApplier

local CHAT_FONT_OBJECTS = { ChatFontNormal = true, ChatFontSmall = true, ChatFontLarge = true, ChatBubbleFont = true }
local COMBAT_FONT_OBJECTS = { CombatTextFont = true, CombatTextFontOutline = true }
local QUEST_FONT_OBJECTS = {
    QuestFont = true, QuestFontNormalSmall = true, QuestTitleFont = true,
    QuestTitleFontBlackShadow = true, QuestFont_Large = true, QuestFont_Super_Huge = true,
    QuestFont_Outline_Huge = true, QuestFont_Shadow_Small = true, QuestFontLeft = true,
    QuestFontHighlight = true, QuestFontNormal = true,
}
local QUEST_TEXT_REGIONS = {
    "QuestInfoTitleHeader", "QuestInfoDescriptionHeader", "QuestInfoDescriptionText",
    "QuestInfoObjectivesHeader", "QuestInfoObjectivesText", "QuestInfoRewardText",
    "QuestInfoRewardsFrameQuestInfoItemChooseText", "QuestInfoRewardsFrameQuestInfoItemReceiveText",
    "QuestProgressTitleText", "QuestProgressText", "QuestGreetingText", "GossipGreetingText",
}

local LOAD_TIME_GLOBALS = {
    ui        = { "STANDARD_TEXT_FONT" },
    combat    = { "DAMAGE_TEXT_FONT" },
    nameplate = { "UNIT_NAME_FONT", "NAMEPLATE_FONT" },
}

local originalFonts = {}
local appliedFonts = {}
local originalGlobals = {}
local fontIdAtLoad = {}
local objectsByTarget

function FontApplier.classify(objectName)
    if objectName:find("Tooltip", 1, true) then return "tooltip" end
    if CHAT_FONT_OBJECTS[objectName] then return "chat" end
    if COMBAT_FONT_OBJECTS[objectName] then return "combat" end
    if objectName:find("NamePlate", 1, true) then return "nameplate" end
    if QUEST_FONT_OBJECTS[objectName] then return "quest" end
    return "ui"
end

function FontApplier.collectFontObjects()
    objectsByTarget = { ui = {}, chat = {}, tooltip = {}, combat = {}, nameplate = {}, quest = {} }
    local names = {}
    if GetFonts then
        names = GetFonts() or {}
    else
        for globalName, value in pairs(_G) do
            if type(value) == "table" and type(globalName) == "string" and value.GetObjectType
                and value.SetFont and select(2, pcall(value.GetObjectType, value)) == "Font" then
                names[#names + 1] = globalName
            end
        end
    end
    for _, objectName in ipairs(names) do
        local fontObject = type(objectName) == "string" and _G[objectName]
        if type(fontObject) == "table" and fontObject.GetFont and fontObject.SetFont then
            local bucket = objectsByTarget[FontApplier.classify(objectName)]
            bucket[#bucket + 1] = fontObject
        end
    end
    return objectsByTarget
end

function FontApplier.remember(region)
    local saved = originalFonts[region]
    local applied = appliedFonts[region]
    if saved and applied then

        local path, size = region:GetFont()
        if path and (path ~= applied.path or math.abs((size or 0) - applied.size) > 0.5) then
            saved = nil
        end
    end
    if not saved then
        local path, size, flags = region:GetFont()
        if not path then return nil end
        saved = { path = path, size = size or 12, flags = flags or "" }
        originalFonts[region] = saved
    end
    return saved
end

function FontApplier.resolveFlags(savedFlags)
    local mode = ns.GetOutlineMode and ns:GetOutlineMode() or (ns.db and ns.db.outlineMode) or "inherit"
    if mode == "none" then return "" end
    if mode == "outline" then return "OUTLINE" end
    if mode == "thick" then return "THICKOUTLINE" end
    return savedFlags or ""
end

function FontApplier.applyToObject(fontObject, entry, scale, targetKey)
    local mode = ns.GetOutlineMode and ns:GetOutlineMode() or "inherit"
    if not entry and scale == 1 and mode == "inherit" and not originalFonts[fontObject] then return end
    local saved = FontApplier.remember(fontObject)
    if not saved then return end
    local size = math.floor(saved.size * scale + 0.5)
    local path = entry and entry.path or saved.path
    local flags = FontApplier.resolveFlags(saved.flags)
    local family = ns:UsesFamily(entry) and ns:GetFamilyFont(targetKey, size, flags, entry)
    if family and ns:SetFontObjectKeepLook(fontObject, family) then
        path = nil
    elseif entry and entry.family then
        path = ns:FamilyPrimaryPath(targetKey)
    end

    if path and not pcall(fontObject.SetFont, fontObject, path, size, flags) then
        pcall(fontObject.SetFont, fontObject, saved.path, size, flags)
    end
    local appliedPath, appliedSize = fontObject:GetFont()
    appliedFonts[fontObject] = { path = appliedPath or path, size = appliedSize or size }
end

function FontApplier.setChatFont(chatFrame, path, size, flags)
    if not path then return end
    if chatFrame:SetFont(path, size, flags) == false and ns:IsFontFileUsable(path) then
        chatFrame:SetFont(path, size, flags)
    end
end

function FontApplier.savedChatSize(chatFrame)
    local id = chatFrame and chatFrame.GetID and chatFrame:GetID()
    if type(id) ~= "number" or id < 1 or type(GetChatWindowInfo) ~= "function" then return nil end
    local ok, _, size = pcall(GetChatWindowInfo, id)
    size = ok and tonumber(size) or nil
    return (size and size > 0) and size or nil
end

function FontApplier.keepChatSizes()
    for _, chatFrame in ipairs(FontApplier.chatFrames()) do
        local want = chatFrame and chatFrame.GetFont and FontApplier.savedChatSize(chatFrame)
        if want then
            local path, size, flags = chatFrame:GetFont()
            if path and size and math.abs(size - want) > 0.5 then FontApplier.setChatFont(chatFrame, path, want, flags) end
        end
    end
end

function FontApplier.rememberChatObjects()
    if not objectsByTarget then FontApplier.collectFontObjects() end
    for _, fontObject in ipairs(objectsByTarget.chat or {}) do
        if not originalFonts[fontObject] then pcall(FontApplier.remember, fontObject) end
    end
end

function FontApplier.applyToChatFrame(chatFrame, entry)
    if not (chatFrame and chatFrame.GetFont and chatFrame.SetFont) then return end
    if not entry and not originalFonts[chatFrame] then return end
    local saved = FontApplier.remember(chatFrame)
    if not saved then return end
    local _, currentSize, currentFlags = chatFrame:GetFont()
    currentSize = FontApplier.savedChatSize(chatFrame) or currentSize or saved.size
    currentFlags = FontApplier.resolveFlags(currentFlags or saved.flags)
    if ns:UsesFamily(entry) then
        local family = ns:GetFamilyFont("chat", currentSize, currentFlags, entry)
        if family and ns:SetFontObjectKeepLook(chatFrame, family) then return end
        FontApplier.setChatFont(chatFrame, entry.family and ns:FamilyPrimaryPath("chat") or entry.path, currentSize, currentFlags)
        return
    end
    FontApplier.setChatFont(chatFrame, entry and entry.path or saved.path, currentSize, currentFlags)
end

local chatFontSeen = setmetatable({}, { __mode = "k" })

function FontApplier.noteChatFonts()
    for _, chatFrame in ipairs(FontApplier.chatFrames()) do
        if chatFrame.GetFont then
            local path, size = chatFrame:GetFont()
            chatFontSeen[chatFrame] = path and { path = path, size = size } or nil
        end
    end
end

function FontApplier.chatFontsChanged()
    for _, chatFrame in ipairs(FontApplier.chatFrames()) do
        local seen = chatFontSeen[chatFrame]
        if seen and chatFrame.GetFont then
            local path, size = chatFrame:GetFont()
            if path ~= seen.path or size ~= seen.size then return true end
        end
    end
    return false
end

function FontApplier.chatFrames()
    local frames = {}
    for index = 1, (NUM_CHAT_WINDOWS or 10) do frames[#frames + 1] = _G["ChatFrame" .. index] end
    for _, frameName in ipairs(CHAT_FRAMES or {}) do
        local frame = _G[frameName]
        if frame and not tContains(frames, frame) then frames[#frames + 1] = frame end
    end
    return frames
end

local hookedInputs = setmetatable({}, { __mode = "k" })
local hookedTooltips = setmetatable({}, { __mode = "k" })
local relayingOut = setmetatable({}, { __mode = "k" })

function FontApplier.isPermanentChatInput(editBox)
    if not (editBox and editBox.GetName) then return false end
    local name = editBox:GetName()
    local index = type(name) == "string" and tonumber(name:match("^ChatFrame(%d+)EditBox$"))
    return index ~= nil and index <= (NUM_CHAT_WINDOWS or 10)
end

local inputCallbacksRegistered = false
function FontApplier.watchChatInputs()
    if inputCallbacksRegistered then return end

    if type(EventRegistry) == "table" and type(EventRegistry.RegisterCallback) == "function" then
        local function onEditBox(_, editBox)
            if FontApplier.isPermanentChatInput(editBox) then FontApplier.applyToChatInput(editBox) end
        end
        local okShow = pcall(EventRegistry.RegisterCallback, EventRegistry, "ChatFrame.OnEditBoxShow", onEditBox, "BayzUIFontChangerInputShow")
        local okFocus = pcall(EventRegistry.RegisterCallback, EventRegistry, "ChatFrame.OnEditBoxFocusGained", onEditBox, "BayzUIFontChangerInputFocus")
        inputCallbacksRegistered = okShow or okFocus
    end
end

function FontApplier.applyToChatInput(editBox)
    if not (editBox and editBox.SetJustifyH) then return end
    local cfg = ns:TargetConfig("chat")
    local entry = ns:ResolveFont(cfg.font)
    pcall(FontApplier.applyToChatFrame, editBox, entry)
    pcall(editBox.SetJustifyH, editBox, "LEFT")

    if not inputCallbacksRegistered and editBox.HookScript and not hookedInputs[editBox]
        and FontApplier.isPermanentChatInput(editBox) then
        hookedInputs[editBox] = true
        editBox:HookScript("OnShow", FontApplier.applyToChatInput)
        editBox:HookScript("OnEditFocusGained", FontApplier.applyToChatInput)
    end
end

function FontApplier.refreshChatInputs()
    local seen = {}
    local function apply(editBox)
        if editBox and not seen[editBox] then
            seen[editBox] = true
            FontApplier.applyToChatInput(editBox)
        end
    end
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        apply(frame and frame.editBox)
        apply(_G["ChatFrame" .. index .. "EditBox"])
    end
    for _, frame in ipairs(FontApplier.chatFrames()) do apply(frame.editBox) end
    if ChatEdit_GetActiveWindow then apply(ChatEdit_GetActiveWindow()) end
end

function FontApplier.applyToTooltip(tip)
    if not (ns.db and tip and tip.GetName and tip.NumLines) then return end
    if tip.IsForbidden and tip:IsForbidden() then return end
    local name = tip:GetName()
    if not name then return end
    local entry = ns:TargetFontEntry("tooltip")
    local scale = (tonumber(ns:TargetConfig("tooltip").scale) or 100) / 100
    local function apply(region)
        if not (region and region.GetFont and region.SetFont) then return end
        if not entry and scale == 1 and not originalFonts[region] then return end

        if not originalFonts[region] and region.GetFontObject then
            local object = region:GetFontObject()
            local saved = object and originalFonts[object]
            if saved and object.GetFont then
                local path, size = region:GetFont()
                local objectPath, objectSize = object:GetFont()
                if path == objectPath and size == objectSize then
                    originalFonts[region] = { path = saved.path, size = saved.size, flags = saved.flags }
                end
            end
        end
        FontApplier.applyToObject(region, entry, scale, "tooltip")
    end
    local changed = false
    local function applyAndCheck(region)
        if not (region and region.GetFont) then return end
        local path, size, flags = region:GetFont()
        pcall(apply, region)
        local newPath, newSize, newFlags = region:GetFont()
        if newPath ~= path or newSize ~= size or newFlags ~= flags then changed = true end
    end

    local function isNameLine(region, index, right)
        local text = region and region.GetText and region:GetText()
        if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return false end
        return text:find("^BayzUI %- ") ~= nil and (right or index > 1)
    end
    local function keepNameLine(region)
        local object = region.GetFontObject and region:GetFontObject()
        if not (object and object.GetFont) then return end
        local path, size = region:GetFont()
        local objectPath, objectSize = object:GetFont()
        if path ~= objectPath or size ~= objectSize then
            region:SetFontObject(object)
            changed = true
        end
    end
    for index = 1, tip:NumLines() do
        local left, right = _G[name .. "TextLeft" .. index], _G[name .. "TextRight" .. index]
        if isNameLine(left, index, false) then pcall(keepNameLine, left) else pcall(applyAndCheck, left) end
        if isNameLine(right, index, true) then pcall(keepNameLine, right) else pcall(applyAndCheck, right) end
    end

    local sizer = _G.BayzUITooltipTagSizer
    if sizer and sizer.Refit then pcall(sizer.Refit, tip) end

    if changed and not relayingOut[tip] and tip:IsShown() then
        relayingOut[tip] = true
        pcall(tip.Show, tip)
        relayingOut[tip] = nil
    end
end

FontApplier.TOOLTIP_NAMES = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }

function FontApplier.hookTooltip()
    for _, tipName in ipairs(FontApplier.TOOLTIP_NAMES) do
        local tip = _G[tipName]
        if tip and tip.Show and not hookedTooltips[tip] then
            hookedTooltips[tip] = true

            hooksecurefunc(tip, "Show", FontApplier.applyToTooltip)
        end
    end
end

function FontApplier.refreshShownTooltips()
    for _, tipName in ipairs(FontApplier.TOOLTIP_NAMES) do
        local tip = _G[tipName]
        if tip and tip.IsShown and tip:IsShown() then
            pcall(FontApplier.applyToTooltip, tip)
        end
    end
end

local applyDepth = 0
local pendingWorldTextScale = nil

local function notifyLookRefont()
    local look = rawget(_G, "BayzUILook")
    if type(look) == "table" and type(look.Refont) == "function" then
        pcall(look.Refont)
    end
end

function ns:ApplyTarget(targetKey)
    applyDepth = applyDepth + 1
    local cfg = self:TargetConfig(targetKey)
    local entry = self:TargetFontEntry(targetKey)
    local scale = (tonumber(cfg.scale) or 100) / 100
    if not objectsByTarget then FontApplier.collectFontObjects() end
    for _, fontObject in ipairs(objectsByTarget[targetKey] or {}) do
        pcall(FontApplier.applyToObject, fontObject, entry, scale, targetKey)
    end
    if targetKey == "chat" then
        for _, chatFrame in ipairs(FontApplier.chatFrames()) do
            pcall(FontApplier.applyToChatFrame, chatFrame, entry)
        end
        pcall(FontApplier.keepChatSizes)
        pcall(FontApplier.noteChatFonts)
    end
    if targetKey == "ui" or targetKey == "chat" then FontApplier.refreshChatInputs() end
    if targetKey == "ui" and self.ApplyQuestTextScale then self:ApplyQuestTextScale() end
    if targetKey == "ui" and self:TargetConfig("tooltip").font == "inherit" then self:ApplyTarget("tooltip") end
    if targetKey == "tooltip" then FontApplier.refreshShownTooltips() end
    if targetKey == "combat" then self:ApplyWorldTextScale(cfg.scale) end
    applyDepth = applyDepth - 1
    if applyDepth == 0 then notifyLookRefont() end
end

function FontApplier.worldTextScaleCVar()
    local infoFn = C_CVar and C_CVar.GetCVarInfo
    if type(infoFn) ~= "function" then return nil end
    for _, name in ipairs({ "WorldTextScale_v2", "WorldTextScale" }) do
        local ok, val = pcall(infoFn, name)
        if ok and val ~= nil then return name end
    end
    return nil
end

function ns:ApplyWorldTextScale(pct)
    local v = tonumber(pct) or (self.db and tonumber(self.db.worldTextScale)) or (self:TargetConfig("combat").scale) or 100
    v = math.max(50, math.min(200, v))
    if self.db then self.db.worldTextScale = v end
    if InCombatLockdown and InCombatLockdown() then
        pendingWorldTextScale = v
        return false
    end
    pendingWorldTextScale = nil
    local cvar = FontApplier.worldTextScaleCVar()
    if not cvar then return false end
    local setFn = (C_CVar and C_CVar.SetCVar) or SetCVar
    if type(setFn) ~= "function" then return false end
    return pcall(setFn, cvar, string.format("%.2f", v / 100))
end

local combatWidthHooked = false
function FontApplier.guardCombatTextWidth()
    if combatWidthHooked or not hooksecurefunc then return end
    local ct = _G.CombatText
    if type(ct) == "table" and type(ct.InitializeFontString) == "function" then
        combatWidthHooked = true
        pcall(hooksecurefunc, ct, "InitializeFontString", function(_, fs)
            if not fs or not fs.GetStringWidth or not fs.SetWidth then return end
            local okW, w = pcall(fs.GetStringWidth, fs)
            if okW and type(w) == "number" and not (issecretvalue and issecretvalue(w)) and w > 0 then
                pcall(fs.SetWidth, fs, math.ceil(w) + 12)
            end
        end)
    elseif type(_G.CombatText_AddMessage) == "function" then
        combatWidthHooked = true
        pcall(hooksecurefunc, "CombatText_AddMessage", function()
            local num = tonumber(_G.NUM_COMBAT_TEXT_LINES) or 20
            for i = 1, num do
                local fs = _G["CombatText" .. i]
                if fs and fs.IsShown and fs:IsShown() and fs.GetStringWidth and fs.SetWidth then
                    local okW, w = pcall(fs.GetStringWidth, fs)
                    if okW and type(w) == "number" and not (issecretvalue and issecretvalue(w)) and w > 0 then
                        local okCur, curW = pcall(fs.GetWidth, fs)
                        if okCur and type(curW) == "number" and not (issecretvalue and issecretvalue(curW)) and curW < w + 8 then
                            pcall(fs.SetWidth, fs, math.ceil(w) + 12)
                        end
                    end
                end
            end
        end)
    end
end

local function chosenPath(targetKey)
    local entry = ns:ResolveFont(ns:TargetConfig(targetKey).font)
    return entry and (entry.family and ns:FamilyPrimaryPath(targetKey) or entry.path) or nil
end

function FontApplier.selfHealLoadGlobals()
    if not ns.db then return end
    for targetKey, globalNames in pairs(LOAD_TIME_GLOBALS) do
        local path = chosenPath(targetKey)
        if path and ns:IsFontFileUsable(path) then
            for _, globalName in ipairs(globalNames) do
                if _G[globalName] ~= path then _G[globalName] = path end
            end
        end
    end
end

function ns:ApplyAll()
    FontApplier.rememberChatObjects()
    applyDepth = applyDepth + 1
    for _, targetKey in ipairs(self.TARGET_ORDER) do self:ApplyTarget(targetKey) end
    applyDepth = applyDepth - 1
    if applyDepth == 0 then notifyLookRefont() end
end

function ns:ApplyTypographyPreset(presetKey)
    local preset
    for _, item in ipairs(self.TYPOGRAPHY_PRESETS or {}) do
        if item.key == presetKey then preset = item break end
    end
    if not preset then return false end
    for _, targetKey in ipairs(self.TARGET_ORDER) do
        local spec = preset.targets[targetKey]
        if spec then
            local cfg = self:TargetConfig(targetKey)
            cfg.font = spec.font
            cfg.scale = spec.scale or 100
            self:RememberFontPath(targetKey)
        end
    end
    self:ApplyAll()
    if self.RefreshOptions then self:RefreshOptions() end
    if self.Print and self.L then
        self:Print(string.format(self:L("MSG_TYPO_PRESET"), self:L("PRESET_" .. presetKey)))
    end
    return true
end

function ns:RememberFontPath(targetKey)
    self:TargetConfig(targetKey).path = chosenPath(targetKey)
end

function FontApplier.applyLoadTimeGlobals()
    for targetKey, globalNames in pairs(LOAD_TIME_GLOBALS) do
        local cfg = ns:TargetConfig(targetKey)
        local path = chosenPath(targetKey)
        if not path and cfg.font and cfg.font ~= "default" and type(cfg.path) == "string" then path = cfg.path end

        if path and not ns:IsFontFileUsable(path) then path = nil end
        fontIdAtLoad[targetKey] = path and cfg.font or "default"
        for _, globalName in ipairs(globalNames) do
            if originalGlobals[globalName] == nil then originalGlobals[globalName] = _G[globalName] or false end
            if path then _G[globalName] = path end
        end
    end
end

function ns:HasPendingWorldTextScale()
    return pendingWorldTextScale ~= nil
end

function ns:NeedsRelog(targetKey)
    if targetKey ~= "combat" and targetKey ~= "nameplate" then return false end
    local cfg = self:TargetConfig(targetKey)
    local path = chosenPath(targetKey)
    local current = (path and self:IsFontFileUsable(path)) and cfg.font or "default"
    return fontIdAtLoad[targetKey] ~= nil and fontIdAtLoad[targetKey] ~= current
end

function ns:ApplyQuestTextScale()
    if not objectsByTarget then FontApplier.collectFontObjects() end
    local uiCfg = self:TargetConfig("ui")
    local entry = self:TargetFontEntry("ui")
    local qPct = self.GetQuestScale and self:GetQuestScale() or 100
    local scale = (qPct == 100) and ((tonumber(uiCfg and uiCfg.scale) or 100) / 100) or (qPct / 100)
    for _, fontObject in ipairs(objectsByTarget.quest or {}) do
        pcall(FontApplier.applyToObject, fontObject, entry, scale, "ui")
    end
    for _, regionName in ipairs(QUEST_TEXT_REGIONS) do
        local region = rawget(_G, regionName)
        if type(region) == "table" and region.GetFont and region.SetFont then
            if not (region.IsForbidden and region:IsForbidden()) then
                pcall(FontApplier.applyToObject, region, entry, scale, "ui")
            end
        end
    end
    local gossip = rawget(_G, "GossipFrame")
    local sb = gossip and gossip.GreetingPanel and gossip.GreetingPanel.ScrollBox
    if sb and type(sb.ForEachFrame) == "function" then
        pcall(sb.ForEachFrame, sb, function(row)
            local fs = row and (row.GreetingText or row.Text)
            if fs and fs.GetFont and fs.SetFont and not (fs.IsForbidden and fs:IsForbidden()) then
                pcall(FontApplier.applyToObject, fs, entry, scale, "ui")
            end
        end)
    end
end

function ns:ResetAllTargets()
    for _, targetKey in ipairs(self.TARGET_ORDER) do
        local cfg = self:TargetConfig(targetKey)
        cfg.font, cfg.scale = self.DEFAULTS.targets[targetKey].font, 100
        self:RememberFontPath(targetKey)
    end
    if self.db then self.db.questScale = 100 end
    self:ApplyAll()
    if self.RefreshOptions then self:RefreshOptions() end
    self:Print(self:L("MSG_RESET"))
end

function ns:IsFontFileUsable(path)
    if type(path) ~= "string" or path == "" then return false end
    local probe = FontApplier.probeFont
    if not probe then
        probe = CreateFont("BayzUIFontChangerProbeFont")
        FontApplier.probeFont = probe
    end
    local okCall = pcall(probe.SetFont, probe, path, 12, "")
    return okCall and probe:GetFont() ~= nil
end

local rescanSerial = 0
function FontApplier.scheduleRescan()
    if not FontApplier.loggedIn then return end
    rescanSerial = rescanSerial + 1
    local token = rescanSerial
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0.4, function()
            if token ~= rescanSerial then return end
            FontApplier.collectFontObjects()
            ns:ApplyAll()
        end)
    else
        FontApplier.collectFontObjects()
        ns:ApplyAll()
    end
end

local pendingChatApply = false
function FontApplier.queueChatApply()
    if pendingChatApply or not ns.db then return end
    pendingChatApply = true
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, function()
            pendingChatApply = false
            ns:ApplyTarget("chat")
        end)
    else
        pendingChatApply = false
        ns:ApplyTarget("chat")
    end
end

local chatWatcher = CreateFrame("Frame")
for _, eventName in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER",
        "CHAT_MSG_BN_WHISPER_INFORM", "UPDATE_CHAT_WINDOWS", "PLAYER_ENTERING_WORLD" }) do
    pcall(chatWatcher.RegisterEvent, chatWatcher, eventName)
end
chatWatcher:SetScript("OnEvent", function()
    if FontApplier.loggedIn then FontApplier.queueChatApply() end
end)

local questWatcher = CreateFrame("Frame")
for _, eventName in ipairs({ "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_GREETING", "GOSSIP_SHOW" }) do
    pcall(questWatcher.RegisterEvent, questWatcher, eventName)
end
questWatcher:SetScript("OnEvent", function()
    if FontApplier.loggedIn and ns.GetQuestScale and ns:GetQuestScale() ~= 100 then
        ns:ApplyQuestTextScale()
    end
end)

local chatHooksInstalled = false
function FontApplier.startChatFontWatch()
    if chatHooksInstalled or type(hooksecurefunc) ~= "function" then return end
    chatHooksInstalled = true
    if type(_G.FCF_SetChatWindowFontSize) == "function" then
        pcall(hooksecurefunc, "FCF_SetChatWindowFontSize", function()
            if FontApplier.loggedIn then FontApplier.queueChatApply() end
        end)
    end
    if type(_G.FCF_OpenTemporaryWindow) == "function" then
        pcall(hooksecurefunc, "FCF_OpenTemporaryWindow", function()
            if FontApplier.loggedIn then FontApplier.queueChatApply() end
        end)
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, event, loadedName)
    if event == "ADDON_LOADED" then
        if loadedName == ADDON_NAME then
            ns:InitializeDatabase()
            ns:DetectFolderFonts()
            FontApplier.applyLoadTimeGlobals()
            ns:RegisterSharedFonts()
        elseif ns.db then
            FontApplier.selfHealLoadGlobals()
            FontApplier.guardCombatTextWidth()
            if FontApplier.loggedIn then
                FontApplier.scheduleRescan()
            end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingWorldTextScale ~= nil then
            local pct = pendingWorldTextScale
            pendingWorldTextScale = nil
            ns:ApplyWorldTextScale(pct)
        end
    elseif event == "PLAYER_LOGIN" then
        ns:RegisterSharedFonts()

        for targetKey in pairs(LOAD_TIME_GLOBALS) do
            if chosenPath(targetKey) then ns:RememberFontPath(targetKey) end
        end
        FontApplier.selfHealLoadGlobals()
        FontApplier.guardCombatTextWidth()
        FontApplier.hookTooltip()
        if ns.RegisterBlizzardOptions then ns:RegisterBlizzardOptions() end
        FontApplier.watchChatInputs()
        FontApplier.collectFontObjects()
        ns:ApplyAll()
        FontApplier.loggedIn = true
        FontApplier.startChatFontWatch()
        local driver = _G.NamePlateDriverFrame
        if driver and driver.UpdateNamePlateOptions then
            hooksecurefunc(driver, "UpdateNamePlateOptions", function() ns:ApplyTarget("nameplate") end)
        end
    end
end)

function ns:DefaultFontPath(targetKey)
    if targetKey == "combat" then
        return originalGlobals.DAMAGE_TEXT_FONT or DAMAGE_TEXT_FONT or STANDARD_TEXT_FONT
    end
    local sampleName = ({ ui = "GameFontHighlight", chat = "ChatFontNormal", tooltip = "GameTooltipText", nameplate = "SystemFont_NamePlate" })[targetKey]
    local sample = sampleName and _G[sampleName]
    if sample and sample.GetFont then
        local saved = originalFonts[sample]
        return saved and saved.path or (sample:GetFont())
    end
    return originalGlobals.STANDARD_TEXT_FONT or STANDARD_TEXT_FONT
end
