-- Lua item used only as a save slot. EmoTracker writes item state and location
-- sections. It does not write arbitrary Lua tables. save() returns those tables
-- and load() puts them back. Nested tables come back as Newtonsoft JObjects
-- ({Keys, Values}), which JObjectToLuaTable in global.lua turns into Lua tables.
-- The payload is applied after the rest of the save has loaded. See events.lua.
SaveStorage = CustomItem:extend()

function SaveStorage:init()
    self:createItem("Save Storage")
end

function SaveStorage:save()
    if LMR and LMR.collect_save_state then
        return LMR.collect_save_state()
    end
    return {}
end

function SaveStorage:load(data)
    if data == nil then
        return true
    end
    local function field(key)
        local ok, value = pcall(function()
            return data[key]
        end)
        if not ok or value == nil then
            return nil
        end
        return JObjectToLuaTable(value)
    end
    -- Stash until tracker_on_finish_loading_save_file. Item load runs before
    -- location sections are restored, and the gate click handler must not
    -- treat that restore as new pairs.
    INSTANCE.SAVED_TRACKER = {
        gatePairs = field("gatePairs"),
        gatePending = field("gatePending"),
        gateEndlessTarget = field("gateEndlessTarget"),
        gateEndlessWait = field("gateEndlessWait"),
        gateEndlessManual = field("gateEndlessManual"),
        gatePins = field("gatePins"),
        ruinDoors = field("ruinDoors"),
    }
    return true
end
