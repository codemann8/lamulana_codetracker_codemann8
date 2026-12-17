-- Read this install's shuffled map and shop files.
--
-- The directory is the folder that contains the game binary. script.rcd
-- and mapNN.msd are data/mapdata. script_code.dat is data/language/<lang>.
-- The path separator follows the directory. The dat language comes from
-- Documents\NIGORO\La-Mulana\config.ini on Windows,
-- $XDG_DATA_HOME/nigoro/la-mulana/config.ini on Linux, and
-- ~/Library/Application Support/nigoro/la-mulana/config.ini on Mac.
-- Language 0 is English. That is the only index confirmed against a
-- running 1.6.6.1 process. 1, 2, and 3 follow the installed folders
-- jp, ru, and sp. A missing config uses English.
--
-- Chest objects are id 0x2C. The location flag is write index 2,
-- the write performed when the chest is opened. Write index 3 runs
-- when an item is picked up. If that write assigns a higher value of
-- the same flag, the location clears only at that higher value.
-- Opening the chest leaves the lower value. A coin chest's pickup
-- write is the shared counter 0x077, so its own flag is final when
-- the chest opens and the location still clears on open.
-- Ground objects are id 0x2F. The location flag is write index 0.
-- The surface skeleton item give is id 0xB5. Its location flag is
-- write index 0. The four trap locations are a chest or a ground object.
-- Snapshot scans are id 0xC3. The object has no position of its own.
-- Its first two args are the spot, and those are the match coordinates.
-- The location flag is write index 0. The unrandomized scan assigns 1.
-- A shuffled scan assigns 2, and the location clears at that value.
-- x and y in the file are big-endian signed shorts. The game stores
-- pixels as that short times 20. Scan args are not multiplied.
--
-- A shop block is four lists of big-endian shorts. The fourth list is
-- the world flags. Flag 0 and any flag below 0x20 are not location
-- flags. When the live list still equals the vanilla list, Sidro and
-- Mopiran keep the item-flag substitutes in shop_specs.lua.

local LANG_BY_INDEX = {
    [0] = "en",
    [1] = "jp",
    [2] = "ru",
    [3] = "sp",
}

local function pathSep(directory)
    if type(directory) == "string" and string.find(directory, "/", 1, true)
        and not string.find(directory, "\\", 1, true) then
        return "/"
    end
    return "\\"
end

local function childPath(directory, ...)
    local sep = pathSep(directory)
    local path = directory
    for i = 1, select("#", ...) do
        path = path .. sep .. select(i, ...)
    end
    return path
end

local function readAll(path)
    local handle, err = io.open(path, "rb")
    if handle == nil then
        error("could not open " .. path .. ": " .. tostring(err))
    end
    local data = handle:read("*a")
    handle:close()
    if type(data) ~= "string" then
        error("could not read " .. path)
    end
    return data
end

local function need(data, index, count, what)
    if index < 1 or index + count - 1 > #data then
        error(what .. " past end at " .. tostring(index))
    end
end

local function countByte(data, index, what)
    need(data, index, 1, what)
    local value = string.byte(data, index)
    if value >= 128 then
        error(what .. " length is negative at " .. tostring(index))
    end
    return value, index + 1
end

local function countShort(data, index, what)
    need(data, index, 2, what)
    local value = string.byte(data, index) * 256 + string.byte(data, index + 1)
    if value >= 32768 then
        error(what .. " count is negative at " .. tostring(index))
    end
    return value, index + 2
end

local function unsignedShort(data, index)
    need(data, index, 2, "flag")
    local value = string.byte(data, index) * 256 + string.byte(data, index + 1)
    return value, index + 2
end

local function coord(data, index)
    local value
    value, index = unsignedShort(data, index)
    if value >= 32768 then
        value = value - 65536
    end
    return value * 20, index
end

local function takeObject(data, index, hasPosition, zone, room, screen, into)
    need(data, index, 4, "object")
    local id = string.byte(data, index) * 256 + string.byte(data, index + 1)
    local counts = string.byte(data, index + 2)
    local args = string.byte(data, index + 3)
    index = index + 4
    local x, y
    if hasPosition then
        x, index = coord(data, index)
        y, index = coord(data, index)
    end
    local tests = counts >> 4
    local writes = counts & 15
    need(data, index, tests * 4 + writes * 4 + args * 2, "object body")
    index = index + tests * 4
    local scan = id == 0xC3
    if hasPosition and (id == 0x2C or id == 0x2F or id == 0xB5) or scan then
        local writeFlags = {}
        for slot = 1, writes do
            local flag, value, op
            flag, index = unsignedShort(data, index)
            need(data, index, 2, "write")
            value = string.byte(data, index)
            op = string.byte(data, index + 1)
            index = index + 2
            writeFlags[slot] = { flag = flag, value = value, op = op }
        end
        local keyX, keyY = x, y
        if scan and args >= 2 then
            keyX, index = unsignedShort(data, index)
            keyY, index = unsignedShort(data, index)
            index = index + (args - 2) * 2
        else
            index = index + args * 2
        end
        if keyX ~= nil and keyY ~= nil then
            local key = string.format("%d,%d,%d,%d,%d,%d", zone, room, screen, keyX, keyY, id)
            if into[key] == nil then
                into[key] = writeFlags
            end
        end
    else
        index = index + writes * 4
        index = index + args * 2
    end
    return index
end

local function parseRcd(data, mapdata)
    local into = {}
    local index = 3
    for zone = 0, 25 do
        local nameLen, objCount
        nameLen, index = countByte(data, index, "zone name")
        objCount, index = countShort(data, index, "zone objects")
        need(data, index, nameLen, "zone name")
        index = index + nameLen
        for _ = 1, objCount do
            index = takeObject(data, index, false, zone, -1, -1, into)
        end
        local msd = readAll(childPath(mapdata, string.format("map%02d.msd", zone)))
        local mi = 1
        while true do
            local frames
            frames, mi = countShort(msd, mi, "map animation")
            if frames == 0 then
                break
            end
            need(msd, mi, frames * 2, "map animation")
            mi = mi + frames * 2
        end
        need(msd, mi + 2, 1, "room count")
        local rooms = string.byte(msd, mi + 2)
        if rooms >= 128 then
            error("room count is negative")
        end
        mi = mi + 3
        for room = 0, rooms - 1 do
            local roomObjects
            roomObjects, index = countShort(data, index, "room objects")
            for _ = 1, roomObjects do
                index = takeObject(data, index, false, zone, room, -1, into)
            end
            mi = mi + 1
            local layers
            layers, mi = countByte(msd, mi, "map layers")
            local prime
            prime, mi = countByte(msd, mi, "prime layer")
            local hitW, hitH
            hitW, mi = countShort(msd, mi, "hitbox width")
            hitH, mi = countShort(msd, mi, "hitbox height")
            need(msd, mi, hitW * hitH, "hitbox")
            mi = mi + hitW * hitH
            local primeW, primeH = 0, 0
            for layer = 0, layers - 1 do
                local width, height, sublayers
                width, mi = countShort(msd, mi, "layer width")
                height, mi = countShort(msd, mi, "layer height")
                sublayers, mi = countByte(msd, mi, "sublayers")
                if layer == prime then
                    primeW = width
                    primeH = height
                end
                local cells = sublayers * width * height * 2
                need(msd, mi, cells, "layer tiles")
                mi = mi + cells
            end
            local screens = (primeW // 32) * (primeH // 24)
            for screen = 0, screens - 1 do
                local screenName, screenObjects, noPosition
                screenName, index = countByte(data, index, "screen name")
                screenObjects, index = countShort(data, index, "screen objects")
                noPosition, index = countByte(data, index, "unpositioned objects")
                if noPosition > screenObjects then
                    error("unpositioned objects exceed the screen object count")
                end
                for _ = 1, noPosition do
                    index = takeObject(data, index, false, zone, room, screen, into)
                end
                for _ = 1, screenObjects - noPosition do
                    index = takeObject(data, index, true, zone, room, screen, into)
                end
                need(data, index, screenName + 12, "screen name")
                index = index + screenName + 12
            end
        end
    end
    local leftover = #data - (index - 1)
    if leftover < 0 or leftover > 64 then
        error("script.rcd parse ended at " .. tostring(index - 1) .. " of " .. tostring(#data))
    end
    return into
end

local function sameList(left, right)
    if #left ~= #right then
        return false
    end
    for i = 1, #left do
        if left[i] ~= right[i] then
            return false
        end
    end
    return true
end

local function filterFlags(list)
    local out = {}
    local seen = {}
    for _, flag in ipairs(list) do
        if flag >= 0x20 and flag < 0x1000 and not seen[flag] then
            seen[flag] = true
            out[#out + 1] = flag
        end
    end
    return out
end

local function shopFlagList(block)
    local index = 1
    local lists = {}
    for slot = 1, 4 do
        local count
        _, index = unsignedShort(block, index)
        count, index = unsignedShort(block, index)
        local values = {}
        for i = 1, count do
            local flag
            flag, index = unsignedShort(block, index)
            values[i] = flag
        end
        local term
        term, index = unsignedShort(block, index)
        if term ~= 0x000A then
            error("shop list did not end with 0x000a")
        end
        lists[slot] = values
    end
    return lists[4]
end

local function datBlocks(data)
    local count, index = countShort(data, 1, "dat blocks")
    local blocks = {}
    for n = 0, count - 1 do
        local length
        length, index = countShort(data, index, "dat block")
        need(data, index, length, "dat block")
        if length == 0 then
            blocks[n] = ""
        else
            blocks[n] = string.sub(data, index, index + length - 1)
        end
        index = index + length
    end
    return blocks
end

local function configText(path)
    local handle = io.open(path, "rb")
    if handle == nil then
        return nil
    end
    local text = handle:read("*a")
    handle:close()
    if type(text) ~= "string" or text == "" then
        return nil
    end
    return text
end

local function readLanguage()
    if os == nil or os.getenv == nil or io == nil then
        return "en"
    end
    local candidates = {}
    local profile = os.getenv("USERPROFILE")
    if type(profile) == "string" and profile ~= "" then
        candidates[#candidates + 1] = profile .. "\\Documents\\NIGORO\\La-Mulana\\config.ini"
    end
    local xdg = os.getenv("XDG_DATA_HOME")
    if type(xdg) == "string" and xdg ~= "" then
        candidates[#candidates + 1] = xdg .. "/nigoro/la-mulana/config.ini"
    end
    local home = os.getenv("HOME")
    if type(home) == "string" and home ~= "" then
        candidates[#candidates + 1] = home .. "/.local/share/nigoro/la-mulana/config.ini"
        candidates[#candidates + 1] = home .. "/Library/Application Support/nigoro/la-mulana/config.ini"
    end
    for i = 1, #candidates do
        local text = configText(candidates[i])
        if text ~= nil then
            local value = string.match(text, "Language=(%d+)")
            local lang = LANG_BY_INDEX[tonumber(value)]
            if lang ~= nil then
                return lang
            end
            return "en"
        end
    end
    return "en"
end

local function readShops(blocks)
    local out = {}
    local count = 0
    if type(SHOP_SPECS) ~= "table" then
        return out, count
    end
    for _, spec in ipairs(SHOP_SPECS) do
        local block = blocks[spec.block]
        if type(block) == "string" then
            local ok, live = pcall(function()
                return shopFlagList(block)
            end)
            if ok and type(live) == "table" then
                if sameList(live, spec.vanilla) and type(spec.when_vanilla) == "table" then
                    out[spec.code] = spec.when_vanilla
                else
                    out[spec.code] = filterFlags(live)
                end
                count = count + 1
            end
        end
    end
    return out, count
end

-- flag is the per-location world flag. need is the value that means
-- the check is done. Item chests need the pickup value. A snapshot
-- scan needs the value its own write assigns. Everything else needs
-- 1, which is reached when the location write runs.
local function locationFromWrites(writes, pos)
    if type(writes) ~= "table" then
        return nil, nil
    end
    local open = writes[pos.write + 1]
    if type(open) ~= "table" then
        return nil, nil
    end
    local flag = open.flag
    if type(flag) ~= "number" or flag < 0 or flag >= 0x1000 then
        return nil, nil
    end
    local need = 1
    if pos.id == 0x2C then
        local take = writes[pos.write + 2]
        if type(take) == "table" and take.flag == flag and take.op == 0
            and type(take.value) == "number" and type(open.value) == "number"
            and take.value > open.value then
            need = take.value
        end
    elseif pos.id == 0xC3 and open.op == 0 and type(open.value) == "number" and open.value >= 1 then
        need = open.value
    end
    return flag, need
end

local function matchChests(objects)
    local flags = {}
    local needs = {}
    local matched = 0
    for _, pos in ipairs(CHEST_POSITIONS) do
        local key = string.format(
            "%d,%d,%d,%d,%d,%d",
            pos.zone, pos.room, pos.screen, pos.x, pos.y, pos.id)
        local flag, need = locationFromWrites(objects[key], pos)
        if flag ~= nil then
            flags[pos.code] = flag
            needs[pos.code] = need
            matched = matched + 1
        end
    end
    return flags, needs, matched
end

-- One 0x0040 flag write. pos is the 1-based index of its header byte.
local function mapFlagWrites(block)
    local writes = {}
    local index = 1
    local limit = #block
    while index + 1 <= limit do
        local header = string.byte(block, index) * 256 + string.byte(block, index + 1)
        if header == 0x40 or header == 0x41 then
            if index + 5 <= limit and header == 0x40 then
                local addr = string.byte(block, index + 2) * 256 + string.byte(block, index + 3)
                local value = string.byte(block, index + 4) * 256 + string.byte(block, index + 5)
                writes[#writes + 1] = { pos = index, addr = addr, value = value }
            end
            index = index + 6
        elseif header == 0x42 or header == 0x46 or header == 0x47 or header == 0x4d or header == 0x4f then
            index = index + 4
        elseif header == 0x4a then
            index = index + 8
        elseif header == 0x4e then
            if index + 3 > limit then
                break
            end
            local count = string.byte(block, index + 2) * 256 + string.byte(block, index + 3)
            if count >= 32768 then
                break
            end
            index = index + 4 + count * 2
        else
            index = index + 2
        end
    end
    return writes
end

-- The backup card still has the vanilla flag. The live card's write
-- nearest that byte is the shuffled one. Inserting or removing a
-- command moves it by a few bytes, so a small gap still counts. A
-- coin gift adds one coin command per coin before the write, so the
-- gap is also measured from the end of the card, where it stays put.
local function readGifts(liveBlocks, bakBlocks)
    local flags = {}
    local needs = {}
    if type(GIFT_SPECS) ~= "table" then
        return flags, needs
    end
    for _, spec in ipairs(GIFT_SPECS) do
        local bak = bakBlocks[spec.card]
        local live = liveBlocks[spec.card]
        if type(bak) == "string" and type(live) == "string" and type(spec.flag) == "number" then
            local origin = nil
            for _, write in ipairs(mapFlagWrites(bak)) do
                if write.addr == spec.flag then
                    origin = write.pos
                    break
                end
            end
            if origin ~= nil then
                local best = nil
                local bestDist = 9
                for _, write in ipairs(mapFlagWrites(live)) do
                    local dist = origin - write.pos
                    if dist < 0 then
                        dist = -dist
                    end
                    local tail = (#bak - origin) - (#live - write.pos)
                    if tail < 0 then
                        tail = -tail
                    end
                    if tail < dist then
                        dist = tail
                    end
                    if dist < bestDist then
                        bestDist = dist
                        best = write
                    end
                end
                if best ~= nil and best.addr >= 0 and best.addr < 0x1000 and best.value >= 1 then
                    flags[spec.code] = best.addr
                    needs[spec.code] = best.value
                end
            end
        end
    end
    return flags, needs
end

function readVanillaChestNeeds(directory)
    if type(directory) ~= "string" or directory == "" then
        directory = LAMULANA_GAME_DIRECTORY
    end
    if type(directory) ~= "string" or directory == "" then
        error("game directory was not passed to the seed reader")
    end
    if type(CHEST_POSITIONS) ~= "table" then
        error("chest position table is not loaded")
    end
    local mapdata = childPath(directory, "data_bak", "mapdata")
    local objects = parseRcd(readAll(childPath(mapdata, "script.rcd")), mapdata)
    local _, needs = matchChests(objects)
    return needs
end

-- Randomizer settings string. The randomizer writes
-- "Settings <Settings.generateShortString()>" into the Mobile Super X
-- and X2 item descriptions in script_code.dat (BaseDatUpdater). It is
-- version-seed-booleans-glitches-dboosts-initItems-startingItems-
-- bossDifficulty-minRemoved-maxRemoved-booleans2, each field hex.
-- Text is big-endian shorts: space is 32, other characters are
-- 0x100 + their index in FileUtils.CHAR_TO_SHORT_CONVERSION. Only the
-- characters the string can hold are mapped here. The low 2 bits of
-- the booleans field are the shop randomization type.
local function settingsCharCode(ch)
    if ch == " " then
        return 32
    elseif ch == "-" then
        return 0x107
    elseif ch == "." then
        return 0x108
    end
    local b = string.byte(ch)
    if b >= 48 and b <= 57 then
        return 0x10A + b - 48
    elseif b >= 65 and b <= 90 then
        return 0x116 + b - 65
    elseif b >= 97 and b <= 122 then
        return 0x134 + b - 97
    end
    return nil
end

local function settingsChar(value)
    if value == 0x107 then
        return "-"
    elseif value == 0x108 then
        return "."
    elseif value >= 0x10A and value <= 0x113 then
        return string.char(48 + value - 0x10A)
    elseif value >= 0x116 and value <= 0x12F then
        return string.char(65 + value - 0x116)
    elseif value >= 0x134 and value <= 0x14D then
        return string.char(97 + value - 0x134)
    end
    return nil
end

local function encodeSettingsText(text)
    local out = {}
    for i = 1, #text do
        local value = settingsCharCode(string.sub(text, i, i))
        out[#out + 1] = string.char(math.floor(value / 256), value % 256)
    end
    return table.concat(out)
end

-- Returns nil when the dat has no settings string in the expected
-- 11-field form (vanilla files or a randomizer with another layout).
function readRandomizerSettings(data)
    if type(data) ~= "string" then
        return nil
    end
    local marker = encodeSettingsText("Settings ")
    local start = string.find(data, marker, 1, true)
    if start == nil then
        return nil
    end
    local index = start + #marker
    local chars = {}
    while index + 1 <= #data and #chars < 200 do
        local ch = settingsChar(string.byte(data, index) * 256 + string.byte(data, index + 1))
        if ch == nil then
            break
        end
        chars[#chars + 1] = ch
        index = index + 2
    end
    local text = table.concat(chars)
    local parts = {}
    for part in string.gmatch(text, "[^%-]+") do
        parts[#parts + 1] = part
    end
    if #parts ~= 11 or not string.match(parts[1], "^%d+%.%d+%.%d+$") then
        return nil
    end
    local values = {}
    for i = 2, 11 do
        if #parts[i] > 16 or not string.match(parts[i], "^%x+$") then
            return nil
        end
        values[i] = tonumber(parts[i], 16)
    end
    return {
        text = text,
        version = parts[1],
        seed = values[2],
        booleans = math.floor(values[3] / 4),
        shopType = values[3] % 4,
        glitches = values[4],
        damageBoosts = values[5],
        bossDifficulty = values[8],
        booleans2 = values[11],
    }
end

function readLaMulanaSeed(directory)
    if type(directory) ~= "string" or directory == "" then
        directory = LAMULANA_GAME_DIRECTORY
    end
    if type(directory) ~= "string" or directory == "" then
        error("game directory was not passed to the seed reader")
    end
    if type(CHEST_POSITIONS) ~= "table" then
        error("chest position table is not loaded")
    end
    local language = readLanguage()
    local mapdata = childPath(directory, "data", "mapdata")
    local objects = parseRcd(readAll(childPath(mapdata, "script.rcd")), mapdata)
    local chestFlags, chestNeeds, matched = matchChests(objects)
    local shopFlags = {}
    local shopsRead = 0
    local shopError = nil
    local datPath = childPath(directory, "data", "language", language, "script_code.dat")
    local ok, err = pcall(function()
        local blocks = datBlocks(readAll(datPath))
        shopFlags, shopsRead = readShops(blocks)
    end)
    if not ok then
        shopFlags = {}
        shopsRead = 0
        shopError = err
    end
    local giftFlags = {}
    local giftNeeds = {}
    local giftOk, giftResultFlags, giftResultNeeds = pcall(function()
        local liveBlocks = datBlocks(readAll(datPath))
        local bakPath = childPath(directory, "data_bak", "language", language, "script_code.dat")
        local bakBlocks = datBlocks(readAll(bakPath))
        return readGifts(liveBlocks, bakBlocks)
    end)
    if giftOk and type(giftResultFlags) == "table" then
        giftFlags = giftResultFlags
        if type(giftResultNeeds) == "table" then
            giftNeeds = giftResultNeeds
        end
    end
    local settings = nil
    local settingsOk, settingsResult = pcall(function()
        return readRandomizerSettings(readAll(datPath))
    end)
    if settingsOk and type(settingsResult) == "table" then
        settings = settingsResult
    end
    return {
        chestFlags = chestFlags,
        chestNeeds = chestNeeds,
        shopFlags = shopFlags,
        shopsRead = shopsRead,
        shopError = shopError,
        giftFlags = giftFlags,
        giftNeeds = giftNeeds,
        language = language,
        chestsMatched = matched,
        settings = settings,
    }
end
