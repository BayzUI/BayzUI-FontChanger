local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

ns.BUNDLED_FONTS = {
    { id = "worldsans",   file = "BayzUI-WorldSans-Medium.ttf", name = "BayzUI World Sans" },
    { id = "sansbold",    file = "BayzUI-SansBold.ttf",         name = "BayzUI Sans Bold" },
    { id = "roundgothic", file = "BayzUI-RoundGothic.ttf",      name = "BayzUI Round Gothic" },
    { id = "softdodum",   file = "BayzUI-SoftDodum.ttf",        name = "BayzUI Soft Dodum" },
    { id = "gothic",      file = "BayzUI-Gothic.ttf",           name = "BayzUI Gothic" },
    { id = "myeongjo",    file = "BayzUI-Myeongjo.ttf",         name = "BayzUI Myeongjo" },
    { id = "neatsans",    file = "BayzUI-NeatSans.ttf",         name = "BayzUI Neat Sans" },
    { id = "techsans",    file = "BayzUI-TechSans.ttf",         name = "BayzUI Tech Sans" },
    { id = "jua",         file = "BayzUI-Jua.ttf",              name = "BayzUI Jua" },
    { id = "dohyeon",     file = "BayzUI-DoHyeon.ttf",          name = "BayzUI Do Hyeon" },
    { id = "blackhansans", file = "BayzUI-BlackHanSans.ttf",    name = "BayzUI Black Han Sans" },
    { id = "songmyung",   file = "BayzUI-SongMyung.ttf",        name = "BayzUI Song Myung" },
    { id = "penscript",   file = "BayzUI-PenScript.ttf",        name = "BayzUI Pen Script" },
    { id = "gaegu",       file = "BayzUI-Gaegu.ttf",            name = "BayzUI Gaegu" },
    { id = "pixel",       file = "BayzUI-Pixel.ttf",            name = "BayzUI Pixel" },
    { id = "paperlogy",   file = "BayzUI-Paperlogy.ttf",        name = "BayzUI Paperlogy" },
    { id = "gugi",        file = "BayzUI-Gugi.ttf",             name = "BayzUI Gugi" },
    { id = "diphylleia",  file = "BayzUI-Diphylleia.ttf",       name = "BayzUI Diphylleia" },
    { id = "singleday",   file = "BayzUI-SingleDay.ttf",        name = "BayzUI Single Day" },
    { id = "yeonsung",    file = "BayzUI-YeonSung.ttf",         name = "BayzUI Yeon Sung" },
    { id = "poorstory",   file = "BayzUI-PoorStory.ttf",        name = "BayzUI Poor Story" },
    { id = "stylish",     file = "BayzUI-Stylish.ttf",          name = "BayzUI Stylish" },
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
local function sharedFontLibrary()
    if sharedFontLib then return sharedFontLib end
    local stub = _G.LibStub
    if not (type(stub) == "table" and type(stub.IterateLibraries) == "function") then return nil end
    for _, lib in stub:IterateLibraries() do
        if type(lib) == "table" and type(lib.Fetch) == "function" and type(lib.List) == "function"
            and type(lib.Register) == "function" and type(lib.MediaType) == "table" and lib.MediaType.FONT then
            sharedFontLib = lib
            return lib
        end
    end
    return nil
end

function ns:FontCatalog()
    local list = {}
    for _, font in ipairs(self.BUNDLED_FONTS) do
        local hasHan = (self:FontCoverage(font, "chinese") or 0) > 0.99

        list[#list + 1] = { id = "bundled:" .. font.id, name = font.name, file = font.file, path = self.FONT_PATH .. font.file,
            source = "bundled", multilingual = hasHan, autoMix = not hasHan }
    end
    for _, custom in ipairs(self:CustomFontFiles()) do
        list[#list + 1] = { id = "custom:" .. custom.file, name = (custom.file:gsub("%.[OoTt][Tt][Ff]$", "")), path = self:CustomFontPath(custom.file), source = "custom", auto = custom.auto }
    end
    local media = sharedFontLibrary()
    if media and media.List then
        local seen = {}
        for _, entry in ipairs(list) do seen[(entry.path or ""):lower()] = true end
        for _, mediaName in ipairs(media:List("font") or {}) do
            local path = media:Fetch("font", mediaName, true)
            if type(path) == "string" and not seen[path:lower()] then
                seen[path:lower()] = true
                list[#list + 1] = { id = "shared:" .. mediaName, name = mediaName, path = path, source = "shared" }
            end
        end
    end
    return list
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
    for _, entry in ipairs(self:FontCatalog()) do
        if entry.id == fontId then return entry end
    end
end

function ns:FontLacksClientScript(entry)
    local coverage = self:FontCoverage(entry, self:ClientCoverageKey())
    return coverage ~= nil and coverage < 0.99
end
