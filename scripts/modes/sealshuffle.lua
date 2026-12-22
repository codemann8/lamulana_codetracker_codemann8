-- Randomize Seals. Same two-state mode icon as the door and entrance toggles.
-- Starts off, matching the randomizer default. State 1 provides
-- seal_shuffle_on, the code the logic solver reads.
SealMode = SurrogateItem:extend()

function SealMode:init(isAlt)
    self.baseCode = "seal_shuffle"
    self.label = "Randomize Seals"

    self:initSuffix(isAlt)
    self:initCode()

    self:setCount(2)
    self:setState(0)
end

function SealMode:updateIcon()
    if self:getState() == 0 then
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/seal_off" .. self.suffix .. ".png")
    else
        self.ItemInstance.Icon = ImageReference:FromPackRelativePath("images/modes/seal_on" .. self.suffix .. ".png")
    end
end
