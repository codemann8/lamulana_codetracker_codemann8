GateMode = SurrogateItem:extend()

function GateMode:init(isAlt)
    self.baseCode = "gate_shuffle"
    self.label = "Gate Transition Shuffle"

    self:initSuffix(isAlt)
    self:initCode()

    self:setCount(3)
    self:setState(0)
end

function GateMode:updateIcon()
    if self:getState() == 0 then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/gate_off" .. self.suffix .. ".png")
    elseif self:getState() == 1 then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/gate_on" .. self.suffix .. ".png")
    else
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/gate_all" .. self.suffix .. ".png")
    end
end

-- Stage 2 ("On w/ 1-ways") provides gate_shuffle_all and gate_shuffle_on.  The base class only
-- knows _off (state 0) and _on (state 1); the small surrogate provides nothing.
function GateMode:providesCode(code)
    if self.suffix == "" and self:getState() == 2 then
        -- stage 2 ("On w/ 1-ways") reports both gate_shuffle_all and gate_shuffle_on
        if code == self.baseCode .. "_all" or code == self.baseCode .. "_on" then
            return 1
        end
    end
    return SurrogateItem.providesCode(self, code)
end

function GateMode:canProvideCode(code)
    if code == self.baseCode .. self.suffix then
        return true
    end
    return SurrogateItem.canProvideCode(self, code)
end
