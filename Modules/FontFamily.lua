local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

ns.FAMILY_ALPHABETS = { "roman", "korean", "simplifiedchinese", "traditionalchinese", "russian" }

local CLIENT_ALPHABET = {
    koKR = "korean", zhCN = "simplifiedchinese", zhTW = "traditionalchinese", ruRU = "russian",
}

local familyCache = {}
local familyPool = {}
local familySerial = 0

local function updateFamilyMembers(family, members)
    if type(family) ~= "table" or type(family.GetFontObjectForAlphabet) ~= "function" then
        return false
    end
    for _, member in ipairs(members) do
        local okObj, obj = pcall(family.GetFontObjectForAlphabet, family, member.alphabet)
        if not (okObj and obj and type(obj.SetFont) == "function") then
            return false
        end
        if not pcall(obj.SetFont, obj, member.file, member.height, member.flags or "") then
            return false
        end
    end
    return true
end

local SESSION_TOKEN = string.format("%x%x", math.floor((GetTime and GetTime() or 0) * 1000) % 0xFFFFFF, math.random(0, 0xFFFF))

function ns:FamilySupported()
    return type(CreateFontFamily) == "function"
end

function ns:FamilyEntry()
    if not self:FamilySupported() then return nil end
    return { id = "family", name = self:L("FAMILY_NAME"), family = true, source = "family" }
end

function ns:FamilyMemberPath(alphabet, targetKey)
    local fontId = self.db.family[alphabet]
    local entry = fontId and fontId ~= "default" and fontId ~= "family" and self:ResolveFont(fontId)
    return entry and entry.path or self:DefaultFontPath(targetKey)
end

function ns:FamilyPrimaryPath(targetKey)
    local multilingual = self:ResolveFont("bundled:worldsans")
    if multilingual then return multilingual.path end
    local locale = GetLocale and GetLocale() or ""
    return self:FamilyMemberPath(CLIENT_ALPHABET[locale] or "roman", targetKey)
end

function ns:ApplyMultilingualPreset()
    local family = self:FamilySupported()

    for _, alphabet in ipairs(self.FAMILY_ALPHABETS) do
        local entry = self:ResolveFont(self.db.family[alphabet])
        local isChinese = alphabet == "simplifiedchinese" or alphabet == "traditionalchinese"
        if isChinese or not (entry and entry.source == "bundled") then
            self.db.family[alphabet] = "bundled:worldsans"
        end
    end
    self:RefreshFamilies()
    self:TargetConfig("ui").font = family and "family" or "bundled:worldsans"
    self:TargetConfig("chat").font = family and "family" or "bundled:worldsans"

    self:TargetConfig("nameplate").font = "bundled:worldsans"
    for _, targetKey in ipairs({ "ui", "chat", "nameplate" }) do self:RememberFontPath(targetKey) end
    self:ApplyAll()
    if self.RefreshOptions then self:RefreshOptions() end
    self:Print(self:L("MSG_PRESET"))
end

function ns:UsesFamily(entry)
    return entry ~= nil and (entry.family or entry.autoMix) and self:FamilySupported() or false
end

local LOOK = {
    { get = "GetJustifyH", set = "SetJustifyH" },
    { get = "GetJustifyV", set = "SetJustifyV" },
    { get = "GetTextColor", set = "SetTextColor" },
    { get = "GetShadowColor", set = "SetShadowColor" },
    { get = "GetShadowOffset", set = "SetShadowOffset" },
    { get = "GetSpacing", set = "SetSpacing" },
}

function ns:SetFontObjectKeepLook(region, fontObject)
    local saved = {}
    for index, field in ipairs(LOOK) do
        if region[field.get] then
            local values = { pcall(region[field.get], region) }
            if values[1] and values[2] ~= nil then saved[index] = { select(2, unpack(values)) } end
        end
    end
    if not pcall(region.SetFontObject, region, fontObject) then return false end
    for index, field in ipairs(LOOK) do
        if saved[index] and region[field.set] then pcall(region[field.set], region, unpack(saved[index])) end
    end
    return true
end

local CHINESE_ALPHABETS = { simplifiedchinese = true, traditionalchinese = true }

function ns:GetFamilyFont(targetKey, size, flags, entry)
    if not self:FamilySupported() then return nil end
    size = math.floor((tonumber(size) or 12) + 0.5)
    flags = flags or ""
    local single = entry and not entry.family
    local cacheKey = (single and entry.id or "mix") .. "|" .. targetKey .. "|" .. size .. "|" .. flags
    if familyCache[cacheKey] then return familyCache[cacheKey] end
    local hanEntry = single and entry.autoMix and self:ResolveFont("bundled:worldsans")
    local members = {}
    for _, alphabet in ipairs(self.FAMILY_ALPHABETS) do
        local file
        if single then
            file = (CHINESE_ALPHABETS[alphabet] and hanEntry and hanEntry.path) or entry.path
        else
            file = self:FamilyMemberPath(alphabet, targetKey)
        end
        members[#members + 1] = { alphabet = alphabet, file = file, height = size, flags = flags }
    end
    local pooled = familyPool[cacheKey]
    if pooled and updateFamilyMembers(pooled, members) then
        familyCache[cacheKey] = pooled
        return pooled
    end
    familySerial = familySerial + 1
    local familyName = "BayzUIFontChangerFamily_" .. SESSION_TOKEN .. "_" .. familySerial
    local ok, family = pcall(CreateFontFamily, familyName, members)
    if ok and family then
        familyPool[cacheKey] = family
        familyCache[cacheKey] = family
        return family
    end
end

function ns:RefreshFamilies()
    for cacheKey in pairs(familyCache) do
        if cacheKey:find("^mix|") then familyCache[cacheKey] = nil end
    end
    for _, targetKey in ipairs(self.TARGET_ORDER) do
        if self:TargetConfig(targetKey).font == "family" then self:ApplyTarget(targetKey) end
    end
end
