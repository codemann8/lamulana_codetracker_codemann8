DoorMode = SurrogateItem:extend()

function DoorMode:init(isAlt)
    self.baseCode = "door_shuffle"
    self.label = "Ruin Door Shuffle"

    self:initSuffix(isAlt)
    self:initCode()

    self:setCount(2)
    self:setState(0)
end

function DoorMode:updateIcon()
    if self:getState() == 0 then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/door_off" .. self.suffix .. ".png")
    else
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/door_on" .. self.suffix .. ".png")
    end
end
