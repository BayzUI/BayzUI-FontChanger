local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

ns.BUNDLED_FONTS = {
    { id = "worldsans",    file = "BayzUI-WorldSans-Medium.ttf", name = "BayzUI World Sans",      style = "gothic" },
    { id = "sansbold",     file = "BayzUI-SansBold.ttf",         name = "BayzUI Sans Bold",       style = "bold" },
    { id = "roundgothic",  file = "BayzUI-RoundGothic.ttf",      name = "BayzUI Round Gothic",    style = "gothic" },
    { id = "softdodum",    file = "BayzUI-SoftDodum.ttf",        name = "BayzUI Soft Dodum",      style = "gothic" },
    { id = "gothic",       file = "BayzUI-Gothic.ttf",           name = "BayzUI Gothic",          style = "gothic" },
    { id = "myeongjo",     file = "BayzUI-Myeongjo.ttf",         name = "BayzUI Myeongjo",        style = "serif" },
    { id = "neatsans",     file = "BayzUI-NeatSans.ttf",         name = "BayzUI Neat Sans",       style = "gothic" },
    { id = "techsans",     file = "BayzUI-TechSans.ttf",         name = "BayzUI Tech Sans",       style = "gothic" },
    { id = "jua",          file = "BayzUI-Jua.ttf",              name = "BayzUI Jua",             style = "bold" },
    { id = "dohyeon",      file = "BayzUI-DoHyeon.ttf",          name = "BayzUI Do Hyeon",        style = "bold" },
    { id = "blackhansans", file = "BayzUI-BlackHanSans.ttf",     name = "BayzUI Black Han Sans",  style = "bold" },
    { id = "songmyung",    file = "BayzUI-SongMyung.ttf",        name = "BayzUI Song Myung",      style = "serif" },
    { id = "penscript",    file = "BayzUI-PenScript.ttf",        name = "BayzUI Pen Script",      style = "script" },
    { id = "gaegu",        file = "BayzUI-Gaegu.ttf",            name = "BayzUI Gaegu",           style = "script" },
    { id = "pixel",        file = "BayzUI-Pixel.ttf",            name = "BayzUI Pixel",           style = "mono" },
    { id = "paperlogy",    file = "BayzUI-Paperlogy.ttf",        name = "BayzUI Paperlogy",       style = "gothic" },
    { id = "gugi",         file = "BayzUI-Gugi.ttf",             name = "BayzUI Gugi",            style = "bold" },
    { id = "diphylleia",   file = "BayzUI-Diphylleia.ttf",       name = "BayzUI Diphylleia",      style = "serif" },
    { id = "singleday",    file = "BayzUI-SingleDay.ttf",        name = "BayzUI Single Day",      style = "script" },
    { id = "yeonsung",     file = "BayzUI-YeonSung.ttf",         name = "BayzUI Yeon Sung",       style = "script" },
    { id = "poorstory",    file = "BayzUI-PoorStory.ttf",        name = "BayzUI Poor Story",      style = "script" },
    { id = "stylish",      file = "BayzUI-Stylish.ttf",          name = "BayzUI Stylish",         style = "script" },
    { id = "orbit",        file = "BayzUI-Orbit.ttf",            name = "BayzUI Orbit",           style = "gothic" },
    { id = "gowunbatang",  file = "BayzUI-GowunBatang.ttf",      name = "BayzUI Gowun Batang",    style = "serif" },
    { id = "hahmlet",      file = "BayzUI-Hahmlet.ttf",          name = "BayzUI Hahmlet",         style = "serif" },
    { id = "sunflower",    file = "BayzUI-Sunflower.ttf",        name = "BayzUI Sunflower",       style = "bold" },
    { id = "monocode",     file = "BayzUI-MonoCode.ttf",         name = "BayzUI Mono Code",       style = "mono" },
    { id = "dongle",       file = "BayzUI-Dongle.ttf",           name = "BayzUI Dongle",          style = "gothic" },
    { id = "gamjaflower",  file = "BayzUI-GamjaFlower.ttf",      name = "BayzUI Gamja Flower",    style = "script" },
    { id = "himelody",     file = "BayzUI-HiMelody.ttf",         name = "BayzUI Hi Melody",       style = "script" },
    { id = "brushscript",  file = "BayzUI-BrushScript.ttf",      name = "BayzUI Brush Script",    style = "script" },
    { id = "heavyimpact",  file = "BayzUI-HeavyImpact.ttf",      name = "BayzUI Heavy Impact",    style = "bold" },
}

ns.RENAMED_FONT_IDS = {
    ["bundled:pretendard"] = "bundled:worldsans",
    ["bundled:pretendard-bold"] = "bundled:sansbold",
    ["bundled:nanumgothic"] = "bundled:gothic",
    ["bundled:nanumgothic-bold"] = "bundled:gothic",
    ["bundled:nanummyeongjo"] = "bundled:myeongjo",
}

local CLIENT_COVERAGE_KEY = {
    koKR = "korean", ruRU = "cyrillic", zhCN = "chinese", zhTW = "chinese",
}

function ns:ClientCoverageKey()
    return CLIENT_COVERAGE_KEY[GetLocale and GetLocale() or ""] or "latin"
end

function ns:FontCoverage(entry, coverageKey)
    local file = entry and entry.file
    local coverage = file and self.FONT_COVERAGE and self.FONT_COVERAGE[file]
    return coverage and coverage[coverageKey]
end

local LOCALE_MASK = {
    latin = "LOCALE_BIT_western", korean = "LOCALE_BIT_koKR", cyrillic = "LOCALE_BIT_ruRU",
    chinese = "LOCALE_BIT_zhCN",
}

local sharedFontLib
local mediaWatched = false
local cachedCatalog, cachedById
local catalogDirty = true
local catalogBuiltWithMedia = false

function ns:InvalidateFontCatalog()
    catalogDirty = true
    cachedCatalog = nil
    cachedById = nil
end

local function watchMediaLib(major, lib)
    if mediaWatched then return end
    mediaWatched = true
    if type(hooksecurefunc) == "function" then
        pcall(hooksecurefunc, lib, "Register", function(_, mediatype)
            if type(mediatype) == "string" and mediatype:lower() == "font" then
                ns:InvalidateFontCatalog()
            end
        end)
    end
    if type(lib.RegisterCallback) == "function" and type(major) == "string" then
        local prefix = major:match("^[^%-]+")
        if prefix and prefix ~= "" then
            pcall(lib.RegisterCallback, ns, prefix .. "_Registered", function(_, mediatype)
                if type(mediatype) == "string" and mediatype:lower() == "font" then
                    ns:InvalidateFontCatalog()
                end
            end)
        end
    end
end

local function sharedFontLibrary()
    if sharedFontLib then return sharedFontLib end
    local stub = _G.LibStub
    if not (type(stub) == "table" and type(stub.IterateLibraries) == "function") then return nil end
    for major, lib in stub:IterateLibraries() do
        if type(lib) == "table" and type(lib.Fetch) == "function" and type(lib.List) == "function"
            and type(lib.Register) == "function" and type(lib.MediaType) == "table" and lib.MediaType.FONT then
            sharedFontLib = lib
            watchMediaLib(major, lib)
            if not catalogBuiltWithMedia then ns:InvalidateFontCatalog() end
            return lib
        end
    end
    return nil
end

function ns:FontCatalog()
    local media = sharedFontLibrary()
    if not catalogDirty and cachedCatalog and (not media or catalogBuiltWithMedia) then
        return cachedCatalog
    end
    local list = {}
    local byId = {}
    for _, font in ipairs(self.BUNDLED_FONTS) do
        local hasHan = (self:FontCoverage(font, "chinese") or 0) > 0.99
        local entry = { id = "bundled:" .. font.id, name = font.name, file = font.file, path = self.FONT_PATH .. font.file,
            source = "bundled", style = font.style, multilingual = hasHan, autoMix = not hasHan }
        list[#list + 1] = entry
        byId[entry.id] = entry
    end
    for _, custom in ipairs(self:CustomFontFiles()) do
        local entry = { id = "custom:" .. custom.file, name = (custom.file:gsub("%.[OoTt][Tt][Ff]$", "")), path = self:CustomFontPath(custom.file), source = "custom", auto = custom.auto }
        list[#list + 1] = entry
        byId[entry.id] = entry
    end
    if media and media.List then
        local seen = {}
        for _, entry in ipairs(list) do seen[(entry.path or ""):lower()] = true end
        for _, mediaName in ipairs(media:List("font") or {}) do
            local path = media:Fetch("font", mediaName, true)
            if type(path) == "string" and not seen[path:lower()] then
                seen[path:lower()] = true
                local entry = { id = "shared:" .. mediaName, name = mediaName, path = path, source = "shared" }
                list[#list + 1] = entry
                byId[entry.id] = entry
            end
        end
    end
    cachedCatalog = list
    cachedById = byId
    catalogBuiltWithMedia = media ~= nil
    catalogDirty = false
    return cachedCatalog
end

function ns:RegisterSharedFonts()
    local media = sharedFontLibrary()
    if not (media and media.Register) or self.sharedFontsRegistered then return end
    self.sharedFontsRegistered = true
    for _, font in ipairs(self.BUNDLED_FONTS) do
        local mask = 0
        for coverageKey, bitName in pairs(LOCALE_MASK) do
            if (self:FontCoverage(font, coverageKey) or 0) > 0.99 and media[bitName] then mask = mask + media[bitName] end
        end
        if mask > 0 and (self:FontCoverage(font, "chinese") or 0) > 0.99 and media.LOCALE_BIT_zhTW then mask = mask + media.LOCALE_BIT_zhTW end
        pcall(media.Register, media, "font", font.name, self.FONT_PATH .. font.file, mask > 0 and mask or nil)
    end
    self:InvalidateFontCatalog()
end

ns.AUTO_FONT_COUNT = 30
local detectedFiles

function ns:DetectFolderFonts()
    detectedFiles = {}
    local seen = {}
    local function add(file)
        if type(file) ~= "string" or file == "" or seen[file:lower()] then return end
        seen[file:lower()] = true
        if self:IsFontFileUsable(self:CustomFontPath(file)) then
            detectedFiles[#detectedFiles + 1] = { file = file, auto = true }
        end
    end
    for index = 1, self.AUTO_FONT_COUNT do
        add("font" .. index .. ".ttf")
        add("font" .. index .. ".otf")
    end
    for _, file in ipairs(type(_G.BayzUI_MyFonts) == "table" and _G.BayzUI_MyFonts or {}) do add(file) end
    self:InvalidateFontCatalog()
    return detectedFiles
end

function ns:CustomFontFiles()
    local files, seen = {}, {}
    for _, found in ipairs(detectedFiles or {}) do
        seen[found.file:lower()] = true
        files[#files + 1] = found
    end
    for _, custom in ipairs((self.db and self.db.customFonts) or {}) do
        if not seen[custom.file:lower()] then
            seen[custom.file:lower()] = true
            files[#files + 1] = { file = custom.file }
        end
    end
    return files
end

function ns:CustomFontPath(file)
    if file:find("\\", 1, true) or file:find("/", 1, true) then
        return (file:gsub("/", "\\"))
    end
    return self.CUSTOM_FONT_DIR .. file
end

function ns:ResolveFont(fontId)
    if not fontId or fontId == "default" then return nil end
    if fontId == "family" then return self:FamilyEntry() end
    if catalogDirty or not cachedById then self:FontCatalog() end
    return cachedById and cachedById[fontId] or nil
end

function ns:FontLacksClientScript(entry)
    local coverage = self:FontCoverage(entry, self:ClientCoverageKey())
    return coverage ~= nil and coverage < 0.99
end
