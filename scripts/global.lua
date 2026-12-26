STATUS = {}
STATUS.START_CLOCK = os.clock()
STATUS.START_DATE = os.date("*t")
STATUS.TRACKER_READY = false
STATUS.ACCESS_COUNTER = 0

CACHE = {}
CACHE.FIELD = 0
INSTANCE = {}
INSTANCE.LOCATION_CACHE = {}
INSTANCE.MISSING_SECTIONS = {}

function loadModes()
    CACHE.MODES = {
        ['gate_mode'] = GateMode(false):linkSurrogate(GateMode(true)),
        ['door_mode'] = DoorMode(false):linkSurrogate(DoorMode(true)),
        ['entrance_mode'] = EntranceMode(false):linkSurrogate(EntranceMode(true)),
        ['seal_mode'] = SealMode(false):linkSurrogate(SealMode(true))
    }
end

function loadLayoutToggle()
    INSTANCE.LAYOUT_TOGGLE = LayoutToggle()
end

function loadStartLocations()
    StartLocation("Reset Starting Location", "random")
    StartLocation("Start At Surface", "surface")
    StartLocation("Start At Gate of Guidance", "guidance")
    StartLocation("Start At Mausoleum of Giants", "mausoleum")
    StartLocation("Start At Temple of the Sun", "sun")
    StartLocation("Start At Spring in the Sky", "sky")
    StartLocation("Start At Inferno Cavern", "inferno")
    StartLocation("Start At Chamber of Extinction", "extinction")
    StartLocation("Start At Endless Corridor", "endless")
    StartLocation("Start At Twin Labyrinths (Front)", "twinfront")
    StartLocation("Start At Gate of Illusion", "illusion")
    StartLocation("Start At Graveyard of the Giants", "graveyard")
    StartLocation("Start At Temple of the Moonlight", "moonlight")
    StartLocation("Start At Tower of Goddess", "goddess")
    StartLocation("Start At Tower of Ruin", "ruin")
    StartLocation("Start At Gate of Time", "time")
    StartLocation("Start At Chamber of Birth", "birth")
    StartLocation("Start At Dimensional Corridor", "dimension")
    StartLocation("Start At Twin Labyrinths (Back)", "twinback")
end

function loadSealLocations()
    -- Third argument is the vanilla sigil: O origin, B birth, L life, D death.
    -- Same letters as LMR_DATA.seal_slots. Used while Randomize Seals is off.
    SealLocation("Surface Waterfall Seal", "surface_waterfall", "O")
    SealLocation("Surface Above Hot Spring Seal", "surface_hotspring", "L")
    SealLocation("Light the Heavens Seal", "guidance", "L")
    SealLocation("Mulbruk Seal", "sun_mulbruk", "O")
    SealLocation("Unlock East Exit Seal", "sun_exit", "O")
    SealLocation("Unlock Discount Shop Seal", "sun_shop", "D")
    SealLocation("Sky Chest Seal", "sky_chest", "B")
    SealLocation("Fishman Shop Seal", "sky_shop", "O")
    SealLocation("Bahamut Seal", "sky_bahamut", "O")
    SealLocation("Inferno Seal", "inferno", "B")
    SealLocation("Extinction Seal", "extinction", "B")
    SealLocation("Endless Corridor Shop Seal", "endless", "O")
    SealLocation("Illusion Seal", "illusion", "B")
    SealLocation("Graveyard Seal", "graveyard", "L")
    SealLocation("Moonlight Seal", "moonlight", "B")
    SealLocation("Tower of Ruin Seal", "ruin", "D")
    SealLocation("Dimensional Corridor Seal", "dimension", "D")
    SealLocation("Mother Quad Seal 1", "mother_quad1", "O")
    SealLocation("Mother Quad Seal 2", "mother_quad2", "B")
    SealLocation("Mother Quad Seal 3", "mother_quad3", "L")
    SealLocation("Mother Quad Seal 4", "mother_quad4", "D")
    SealLocation("Mother Spike Chest Seal", "mother_spike", "L")
    -- Same corner order as the Sakit quad: O B / L D.
    SealLocation("Mother Boss 1", "mother_boss1", "O")
    SealLocation("Mother Boss 2", "mother_boss2", "B")
    SealLocation("Mother Boss 3", "mother_boss3", "L")
    SealLocation("Mother Boss 4", "mother_boss4", "D")
    SealLocation("Extinction Lightswitch", "birth", "L")
end

function loadGrailTablets()
    GrailTablet("Surface Grail Tablet", "surface")
    GrailTablet("Gate of Guidance Grail Tablet", "guidance")
    GrailTablet("Mausoleum of the Giants Grail Tablet", "mausoleum")
    GrailTablet("Temple of the Sun Grail Tablet", "sun")
    GrailTablet("Spring in the Sky Grail Tablet", "sky")
    GrailTablet("Inferno Cavern Grail Tablet", "inferno")
    GrailTablet("Chamber of Extinction Grail Tablet", "extinction")
    GrailTablet("Twin Labyrinths (Front) Grail Tablet", "twin")
    GrailTablet("Twin Labyrinths (Back) Grail Tablet", "twinback")
    GrailTablet("Endless Corridor Grail Tablet", "endless")
    GrailTablet("Gate of Illusion Grail Tablet", "illusion")
    GrailTablet("Graveyard of the Giants Grail Tablet", "graveyard")
    GrailTablet("Temple of the Moonlight Grail Tablet", "moonlight")
    GrailTablet("Tower of the Goddess Grail Tablet", "goddess")
    GrailTablet("Tower of Ruin Grail Tablet", "ruin")
    GrailTablet("Chamber of Birth Grail Tablet", "birth")
    GrailTablet("Dimensional Corridor Grail Tablet", "dimension")
    GrailTablet("Shrine of the Mother Grail Tablet", "mother")

    -- The Starting Location can change without any accessibility change
    pcall(function()
        ScriptHost:AddWatchForCode("grailtablet_start_watch", "start_random", function() GrailTablet.refreshAll() end)
    end)
end

function initialize()
    if Tracker.ActiveVariantUID == "standard" then
        initMissingSections()
        CACHE.CaptureBadges = {}
    end
    SaveStorage()
    updateLayout()
end

function initMissingSections()
    --It is possible to define locations in separate pieces that use an identical Location Header name,
    --and they all do correctly show up on their respective maps, but the problem is only the first
    --Location Header is able to be retrieved by Tracker:FindObjectForCode(), so this bit of code
    --loops thru all the Map Locations and stores the locations that FindObjectForCode() cannot.
    --Beware, the locations that end up here probably cannot be referenced in logic access rules.
    local maps = Layout:FindLayout("search_maps").Root.Maps:GetEnumerator()
    maps:MoveNext()
    while (maps.Current ~= nil) do
        local locations = maps.Current.Locations:GetEnumerator()
        locations:MoveNext()
        while (locations.Current ~= nil) do
            if maps.Current.Name == "world" then
                INSTANCE.LOCATION_CACHE[locations.Current.Location.Name] = locations.Current.Location
            end
            local sections = locations.Current.Location.Sections:GetEnumerator()
            sections:MoveNext()
            while (sections.Current ~= nil) do
                if not Tracker:FindObjectForCode("@" .. locations.Current.Location.Name .. "/" .. sections.Current.Name) then
                    INSTANCE.MISSING_SECTIONS["@" .. locations.Current.Location.Name .. "/" .. sections.Current.Name] = sections.Current
                end
                sections:MoveNext()
            end
            locations:MoveNext()
        end
        maps:MoveNext()
    end
end

function updateLayout(setting)
    if Tracker.ActiveVariantUID == "standard" then
        if CONFIG.PREFERENCE_ENABLE_DEBUG_LOGGING then
            print("Updating layout")
        end

        Tracker.DisplayAllLocations = true
        Tracker.AlwaysAllowClearing = true
    end
end

function updateField()
    local map_layout = DATA.FIELD_MAPS[CACHE.FIELD]
    if map_layout == nil then
        -- Not an area (game over, title, loading). Keep the current map.
        return false
    end
    local current = Layout:FindLayout("map_current")
    local target = Layout:FindLayout(map_layout)
    if current == nil or target == nil then
        return false
    end
    current.Root.Layout = target
    return true
end

function findObjectForCode(code)
    if code:find("^@") then
        local loc = Tracker:FindObjectForCode(code)
        if not loc then
            loc = INSTANCE.MISSING_SECTIONS[code]
        end
        return loc
    end
    return Tracker:FindObjectForCode(code)
end

-- A JValue, or a Lua primitive. Numbers stay numbers. "True"/"False" stay
-- booleans. Anything else, including an empty string, stays a string.
local function jTokenScalar(token)
    if token == nil then
        return nil
    end
    local kind = type(token)
    if kind == "number" or kind == "string" or kind == "boolean" then
        return token
    end
    local text = token:ToString()
    if text == "True" then
        return true
    end
    if text == "False" then
        return false
    end
    if text:match("^%-?%d+%.?%d*$") then
        return tonumber(text)
    end
    return text
end

-- Nested Lua tables are written as {"Keys":[...],"Values":[...]}. Load hands
-- that object back instead of a Lua table. A primitive is returned unchanged.
function JObjectToLuaTable(obj)
    if obj == nil then
        return nil
    end
    local kind = type(obj)
    if kind == "number" or kind == "string" or kind == "boolean" or kind == "table" then
        return obj
    end
    local ok, typeName = pcall(function()
        return obj:GetType():ToString()
    end)
    if not ok then
        return nil
    end
    if typeName == "Newtonsoft.Json.Linq.JValue" then
        return jTokenScalar(obj)
    end
    if typeName ~= "Newtonsoft.Json.Linq.JObject" then
        return nil
    end
    local ret = {}
    local keys = obj:GetValue("Keys")
    local vals = obj:GetValue("Values")
    if keys == nil or vals == nil then
        return ret
    end
    local curKey = keys.First
    local curVal = vals.First
    if curKey == nil or curVal == nil then
        return ret
    end
    while true do
        local key = jTokenScalar(curKey)
        local valType = curVal:GetType():ToString()
        if valType == "Newtonsoft.Json.Linq.JValue" then
            ret[key] = jTokenScalar(curVal)
        else
            ret[key] = JObjectToLuaTable(curVal)
        end
        if curVal == vals.Last then
            break
        end
        curKey = curKey.Next
        curVal = curVal.Next
    end
    return ret
end
