SealLocation = CustomItem:extend()

function SealLocation:init(name, sealCode)
    self:createItem(name)
    self.code = "seal_" .. sealCode
    self:setProperty("cleared", 0)
    self:setState(0)

    self:updateIcon()
end

function SealLocation:setState(state)
    self:setProperty("state", state)
end

function SealLocation:getState()
    return self:getProperty("state")
end

function SealLocation:updateIcon()
    if self:getProperty("cleared") == 1 then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/objects/seal-unsealed.png")
    else
        if self:getState() == 0 then
            self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/objects/seal-unknown.png")
        elseif self:getState() == 1 then
            self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/objects/seal-origin.png")
        elseif self:getState() == 2 then
            self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/objects/seal-birth.png")
        elseif self:getState() == 3 then
            self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/objects/seal-life.png")
        elseif self:getState() == 4 then
            self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/objects/seal-death.png")
        end
    end
end

function SealLocation:onLeftClick()
    if self:getProperty("cleared", 0) == 0 then
        local newState = (self:getState() + 1) % 5
        self:setState(newState)
    end
end

function SealLocation:onRightClick()
    local newState = (self:getProperty("cleared", 0) + 1) % 2
    self:setProperty("cleared", newState)
end

function SealLocation:canProvideCode(code)
    return code == self.code
end

function SealLocation:providesCode(code)
    if code == self.code then
        if self:getProperty("cleared") > 0 then
            return 1
        else
            if self:getState() == 1 then
                return Tracker:ProviderCountForCode("originsigil")
            elseif self:getState() == 2 then
                return Tracker:ProviderCountForCode("birthsigil")
            elseif self:getState() == 3 then
                return Tracker:ProviderCountForCode("lifesigil")
            elseif self:getState() == 4 then
                return Tracker:ProviderCountForCode("deathsigil")
            else
                if Tracker:ProviderCountForCode("originsigil") > 0
                        and Tracker:ProviderCountForCode("birthsigil") > 0
                        and Tracker:ProviderCountForCode("lifesigil") > 0
                        and Tracker:ProviderCountForCode("deathsigil") > 0 then
                    return 1
                end
            end
        end
    end
    return 0
end

function SealLocation:advanceToCode(code)
    if code == nil or code == self.code then
        self:setState((self:getState() + 1) % 5)
    end
end

function SealLocation:save()
    return {}
end

function SealLocation:load(data)
    return true
end

function SealLocation:propertyChanged(key, value)
    if key == "state" or key == "cleared" then
        self:updateIcon()
    end
end
