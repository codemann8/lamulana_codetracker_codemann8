StartLocation = CustomItem:extend()

function StartLocation:init(name, areaCode)
    self:createItem(name)
    self.areaCode = areaCode
    self.code = "start_" .. areaCode .. "_item"

    self:updateIcon()
end

function StartLocation:updateIcon()
    if self.areaCode == "random" then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/start_reset.png")
    else
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/start_" .. self.areaCode .. ".png")
    end
end

function StartLocation:onLeftClick()
    local item = Tracker:FindObjectForCode("start_random")
    if self.areaCode == "random" then
        item.CurrentStage = 0
        Layout:FindLayout("ref_start_location_view").Root.Layout = Layout:FindLayout("start_location_view")
    else
        if self.areaCode == "surface" then
            item.CurrentStage = 1
        elseif self.areaCode == "guidance" then
            item.CurrentStage = 2
        elseif self.areaCode == "mausoleum" then
            item.CurrentStage = 3
        elseif self.areaCode == "sun" then
            item.CurrentStage = 4
        elseif self.areaCode == "sky" then
            item.CurrentStage = 5
        elseif self.areaCode == "inferno" then
            item.CurrentStage = 6
        elseif self.areaCode == "extinction" then
            item.CurrentStage = 7
        elseif self.areaCode == "endless" then
            item.CurrentStage = 8
        elseif self.areaCode == "twinfront" then
            item.CurrentStage = 9
        elseif self.areaCode == "illusion" then
            item.CurrentStage = 10
        elseif self.areaCode == "graveyard" then
            item.CurrentStage = 11
        elseif self.areaCode == "moonlight" then
            item.CurrentStage = 12
        elseif self.areaCode == "goddess" then
            item.CurrentStage = 13
        elseif self.areaCode == "birth" then
            item.CurrentStage = 14
        elseif self.areaCode == "dimension" then
            item.CurrentStage = 15
        elseif self.areaCode == "twinback" then
            item.CurrentStage = 16
        elseif self.areaCode == "ruin" then
            item.CurrentStage = 17
        elseif self.areaCode == "time" then
            item.CurrentStage = 18
        end
        Layout:FindLayout("ref_start_location_view").Root.Layout = nil
    end
end

function StartLocation:onRightClick()
    self:onLeftClick()
end

function StartLocation:canProvideCode(code)
    return code == self.code
end

function StartLocation:providesCode(code)
    if code == self.code then
        return 1
    end
    return 0
end

function StartLocation:save()
    return {}
end

function StartLocation:load(data)
    return true
end
