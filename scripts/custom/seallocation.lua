SealLocation = CustomItem:extend()

-- Shared list. A table stored on the class would be copied onto each instance.
SEAL_LOCATIONS = SEAL_LOCATIONS or {}

-- Vanilla letter from loadSealLocations -> the same state numbers left-click uses.
local VANILLA_STATE = { O = 1, B = 2, L = 3, D = 4 }

local ICON_PATHS = {
    [0] = "images/objects/seal-unknown.png",
    [1] = "images/objects/seal-origin.png",
    [2] = "images/objects/seal-birth.png",
    [3] = "images/objects/seal-life.png",
    [4] = "images/objects/seal-death.png",
    unsealed = "images/objects/seal-unsealed.png",
}
local ICONS = {}

local function getIcon(key)
    local icon = ICONS[key]
    if not icon then
        icon = ImageReference:FromPackRelativePath(ICON_PATHS[key])
        ICONS[key] = icon
    end
    return icon
end

-- vanilla is "O", "B", "L", or "D". It is the sigil this door uses when
-- Randomize Seals is off. state stays the player's mark so a mode toggle
-- can put that mark back.
function SealLocation:init(name, sealCode, vanilla)
    self:createItem(name)
    self.code = "seal_" .. sealCode
    self.vanillaState = VANILLA_STATE[vanilla] or 0
    self:setProperty("cleared", 0)
    self:setState(0)

    table.insert(SEAL_LOCATIONS, self)
    self:updateIcon()
end

function SealLocation:setState(state)
    self:setProperty("state", state)
end

function SealLocation:getState()
    return self:getProperty("state")
end

function SealLocation:randomized()
    -- Read the mode item directly. ProviderCountForCode can still be on the
    -- old value while that item's own property change is refreshing the seals.
    local modes = CACHE and CACHE.MODES
    local mode = modes and modes.seal_mode
    if mode and mode.getState then
        return mode:getState() == 1
    end
    return Tracker:ProviderCountForCode("seal_shuffle_on") > 0
end

-- Sigil the logic should read. The stored state is left as the player set it.
function SealLocation:logicState()
    if self:randomized() then
        return self:getState()
    end
    return self.vanillaState
end

function SealLocation:updateIcon()
    local key
    if not self:randomized() then
        key = "hidden"
    elseif self:getProperty("cleared") == 1 then
        key = "unsealed"
    else
        key = self:getState()
    end
    if key == self.iconKey then
        return
    end
    self.iconKey = key
    if key == "hidden" then
        -- No image and no hit area, same as a hidden grail tablet.
        self.ItemInstance.MaskInput = true
        self.ItemInstance.Icon = nil
    else
        self.ItemInstance.MaskInput = false
        self.ItemInstance.Icon = getIcon(key)
    end
end

function SealLocation.refreshAll()
    for _, seal in ipairs(SEAL_LOCATIONS) do
        seal:updateIcon()
    end
end

function SealLocation:onLeftClick()
    if not self:randomized() then
        return
    end
    if self:getProperty("cleared", 0) == 0 then
        local newState = (self:getState() + 1) % 5
        self:setState(newState)
    end
end

function SealLocation:onRightClick()
    if not self:randomized() then
        return
    end
    local newState = (self:getProperty("cleared", 0) + 1) % 2
    self:setProperty("cleared", newState)
end

function SealLocation:canProvideCode(code)
    return code == self.code
end

function SealLocation:sigilCount(state)
    if state == 1 then
        return Tracker:ProviderCountForCode("originsigil")
    elseif state == 2 then
        return Tracker:ProviderCountForCode("birthsigil")
    elseif state == 3 then
        return Tracker:ProviderCountForCode("lifesigil")
    elseif state == 4 then
        return Tracker:ProviderCountForCode("deathsigil")
    elseif Tracker:ProviderCountForCode("originsigil") > 0
            and Tracker:ProviderCountForCode("birthsigil") > 0
            and Tracker:ProviderCountForCode("lifesigil") > 0
            and Tracker:ProviderCountForCode("deathsigil") > 0 then
        return 1
    end
    return 0
end

function SealLocation:providesCode(code)
    if code == self.code then
        if self:getProperty("cleared") > 0 then
            return 1
        end
        return self:sigilCount(self:logicState())
    end
    return 0
end

function SealLocation:advanceToCode(code)
    if not self:randomized() then
        return
    end
    if code == nil or code == self.code then
        self:setState((self:getState() + 1) % 5)
    end
end

function SealLocation:save()
    return {
        state = self:getState() or 0,
        cleared = self:getProperty("cleared") or 0,
    }
end

function SealLocation:load(data)
    if data == nil then
        return true
    end
    local state = data["state"]
    local cleared = data["cleared"]
    if type(state) ~= "number" then
        state = tonumber(state)
    end
    if type(cleared) ~= "number" then
        cleared = tonumber(cleared)
    end
    if state ~= nil then
        self:setState(state)
    end
    if cleared ~= nil then
        self:setProperty("cleared", cleared)
    end
    return true
end

function SealLocation:propertyChanged(key, value)
    if key == "state" or key == "cleared" then
        self:updateIcon()
    end
end
