GrailTablet = CustomItem:extend()

-- Registry of every GrailTablet instance. It is a global on purpose: class:extend()
-- deep-copies tables stored on the class, so a field on GrailTablet itself would
-- be copied per instance instead of shared.
GRAIL_TABLETS = GRAIL_TABLETS or {}

-- Image per visual state. "hidden" has no image (Icon = nil).
local ICON_PATHS = {
    uncollected = "images/capture/objects/grailtablet.png",
    saved = "images/capture/objects/grailtablet-save.png",
    collected = "images/capture/objects/grailtablet-dark.png"
}
local ICONS = {}

local function getIcon(state)
    if not ICONS[state] then
        ICONS[state] = ImageReference:FromPackRelativePath(ICON_PATHS[state])
    end
    return ICONS[state]
end

-- Starting Location stage code for an area ("" = the area can never be a start).
local START_CODES = { twin = "start_twinfront", mother = "" }

local function isAccessible(level)
    if level == nil then
        return false
    end
    local s = tostring(level)
    if s == "Normal" or s == "SequenceBreak" or s == "Cleared" then
        return true
    end
    local ok, result = pcall(function()
        return level == AccessibilityLevel.Normal or level == AccessibilityLevel.SequenceBreak
            or level == AccessibilityLevel.Cleared
    end)
    return ok and result == true
end

-- Two-state toggle, one instance per area. "active" 1 = uncollected, 0 = collected.
-- Code is grailtablet_<areaCode>. The shown image depends on 4 states, see computeState().
-- The item name must equal the name of its grail location (locations.json),
-- whose "Grail Tablet" section supplies the access level.
function GrailTablet:init(name, areaCode)
    self:createItem(name)
    self.areaCode = areaCode
    self.code = "grailtablet_" .. areaCode
    self.sectionCode = "@" .. name .. "/Grail Tablet"
    self.startCode = START_CODES[areaCode] or ("start_" .. areaCode)
    self:setProperty("active", 1)

    table.insert(GRAIL_TABLETS, self)
    self:updateIcon()
end

-- The section object is looked up lazily (locations load after the items) and cached.
function GrailTablet:getSection()
    local section = self.section
    if not section then
        section = findObjectForCode(self.sectionCode)
        if section then
            self.section = section
        end
    end
    return section
end

-- hidden:      this area is the current Starting Location (Rando Shop blip shows through)
-- collected:   active == 0
-- saved:       uncollected and its grail location section is accessible
-- uncollected: uncollected and not (yet) accessible
function GrailTablet:computeState()
    if self.startCode ~= "" and Tracker:ProviderCountForCode(self.startCode) > 0 then
        return "hidden"
    end
    if self:getProperty("active") ~= 1 then
        return "collected"
    end
    local section = self:getSection()
    if section and isAccessible(section.AccessibilityLevel) then
        return "saved"
    end
    return "uncollected"
end

-- Only writes the icon when the state changed: setting Icon invalidates accessibility,
-- which calls tracker_on_accessibility_updated again, and that must settle.
function GrailTablet:updateIcon()
    local state = self:computeState()
    if state == self.iconState then
        return
    end
    self.iconState = state
    if state == "hidden" then
        -- MaskInput + no image: the item has no hit area, clicks pass through to the map.
        self.ItemInstance.MaskInput = true
        self.ItemInstance.Icon = nil
    else
        self.ItemInstance.MaskInput = false
        self.ItemInstance.Icon = getIcon(state)
    end
end

function GrailTablet.refreshAll()
    for _, tablet in ipairs(GRAIL_TABLETS) do
        tablet:updateIcon()
    end
end

function GrailTablet:toggle()
    local newState = (self:getProperty("active") + 1) % 2
    self:setProperty("active", newState)
end

function GrailTablet:onLeftClick()
    self:setProperty("active", 1)
end

function GrailTablet:onRightClick()
    self:setProperty("active", 0)
end

function GrailTablet:canProvideCode(code)
    return code == self.code
end

function GrailTablet:providesCode(code)
    if code == self.code then
        return self:getProperty("active")
    end
    return 0
end

function GrailTablet:advanceToCode(code)
    if code == nil or code == self.code then
        self:toggle()
    end
end

function GrailTablet:save()
    return {}
end

function GrailTablet:load(data)
    return true
end

function GrailTablet:propertyChanged(key, value)
    if key == "active" then
        self:updateIcon()
    end
end
