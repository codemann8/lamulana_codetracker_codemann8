-- Checkbox in the Tracker section of the Modes settings popup.
-- On swaps tracker_horizontal and tracker_vertical to the Dashboard
-- arrangement. Off points them back at the default arrangement.
-- The window keeps looking up those two keys. Each one is a layout
-- reference, and this changes the layout it points at.
LayoutToggle = ActionItem:extend()

function LayoutToggle:init()
    ActionItem.init(self, "Dashboard View", "layout_toggle", "images/overlays/box-solid.png")
    self:setProperty("dashboard", false)
end

function LayoutToggle:onLeftClick()
    self:setProperty("dashboard", not self:isDashboard())
end

function LayoutToggle:isDashboard()
    return self:getProperty("dashboard") == true
end

function LayoutToggle:updateIcon()
    if self:isDashboard() then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/overlays/box-solid.png", "overlay|images/overlays/overlay-x.png")
    else
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/overlays/box-solid.png")
    end
end

function LayoutToggle:providesCode(code)
    if code == self.code then
        return 1
    end
    return 0
end

function LayoutToggle:save()
    return { dashboard = self:isDashboard() }
end

function LayoutToggle:load(data)
    if data["dashboard"] ~= nil then
        self:setProperty("dashboard", data["dashboard"])
    end
    return true
end

-- Point one window layout at default or Dashboard. FindLayout is nil until
-- layouts/tracker.json has been loaded, and the first property write happens
-- before that. The JSON reference already starts on the default arrangement.
function LayoutToggle:pointLayout(reference_key, target_key)
    local current = Layout:FindLayout(reference_key)
    local target = Layout:FindLayout(target_key)
    if current == nil or target == nil or current.Root == nil then
        return
    end
    current.Root.Layout = target
end

function LayoutToggle:applyLayout()
    local which = "default"
    if self:isDashboard() then
        which = "dashboard"
    end
    self:pointLayout("tracker_horizontal", "tracker_" .. which .. "_horizontal")
    self:pointLayout("tracker_vertical", "tracker_" .. which .. "_vertical")
end

function LayoutToggle:propertyChanged(key, value)
    if key == "dashboard" then
        self:updateIcon()
        self:applyLayout()
    end
end
