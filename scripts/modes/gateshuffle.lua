GateMode = SurrogateItem:extend()

function GateMode:init(isAlt)
    self.baseCode = "gate_shuffle"
    self.label = "Gate Transition Shuffle"

    self:initSuffix(isAlt)
    self:initCode()

    self:setCount(2)
    self:setState(0)
end

function GateMode:updateIcon()
    if self:getState() == 0 then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/gate_off" .. self.suffix .. ".png")
    else
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/gate_on" .. self.suffix .. ".png")
    end
end
