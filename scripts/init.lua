Tracker:AddItems("items/common.json")
--Tracker:AddItems("items/regions.json")
Tracker:AddItems("items/single_transition.json")
Tracker:AddItems("items/capture.json")
Tracker:AddItems("items/modes.json")
Tracker:AddItems("items/settings.json") -- logic settings (settings popup)
--Tracker:AddItems("items/setting.json")

--User Config
CONFIG = {}

-- Custom Classes
ScriptHost:LoadScript("scripts/sdk/base/class.lua")
ScriptHost:LoadScript("scripts/sdk/base/custom_item.lua")
ScriptHost:LoadScript("scripts/sdk/actionitem.lua")
ScriptHost:LoadScript("scripts/sdk/surrogateitem.lua")
ScriptHost:LoadScript("scripts/modes/gateshuffle.lua")
ScriptHost:LoadScript("scripts/modes/doorshuffle.lua")
ScriptHost:LoadScript("scripts/modes/entranceshuffle.lua")
ScriptHost:LoadScript("scripts/modes/sealshuffle.lua")
ScriptHost:LoadScript("scripts/custom/seallocation.lua")
ScriptHost:LoadScript("scripts/custom/grailtablet.lua")
ScriptHost:LoadScript("scripts/custom/startlocation.lua")
ScriptHost:LoadScript("scripts/custom/layouttoggle.lua")
ScriptHost:LoadScript("scripts/custom/savestorage.lua")

-- Essentials
ScriptHost:LoadScript("scripts/static.lua")
ScriptHost:LoadScript("scripts/global.lua")
ScriptHost:LoadScript("scripts/events.lua")

-- Load Custom Item Instances
loadModes()
loadSealLocations()
loadGrailTablets()
loadStartLocations()
loadLayoutToggle()

-- Layouts
Tracker:AddLayouts("layouts/layout_custom.json")
Tracker:AddLayouts("layouts/shared_base.json")
Tracker:AddLayouts("layouts/settings.json") -- settings popup (shared_settings / shared_v_settings)
--Tracker:AddLayouts("layouts/setting_grid.json")
Tracker:AddLayouts("layouts/capture.json")

-- Maps
Tracker:AddMaps("maps/maps.json")
Tracker:AddLayouts("layouts/maps.json")

-- Randomizer logic (generated data + fixed-point solver used by "$lmr|..." rules)
ScriptHost:LoadScript("scripts/logic/lmr_config.lua")
ScriptHost:LoadScript("scripts/logic/lmr_data.lua")
ScriptHost:LoadScript("scripts/logic/lmr_solver.lua")

-- Locations
Tracker:AddLocations("locations/access/helper.json")
Tracker:AddLocations("locations/access/attack.json")
Tracker:AddLocations("locations/access/bosses.json")

Tracker:AddLocations("locations/regions.json")

Tracker:AddLocations("locations/locations.json")
Tracker:AddLocations("locations/transitions.json")
Tracker:AddLocations("locations/doors.json")
Tracker:AddLocations("locations/entrances.json")
--Tracker:AddLocations("locations/ghost_transitions.json")
--Tracker:AddLocations("locations/ghost_doors.json")
--Tracker:AddLocations("locations/ghost_entrances.json")

Tracker:AddLayouts("layouts/tracker.json")
Tracker:AddLayouts("layouts/broadcast.json")


--[[ Tracker:AddItems("items/common.json")
Tracker:AddItems("items/setting.json")
Tracker:AddItems("items/NPCs.json")
ScriptHost:LoadScript("scripts/mural.lua")
Tracker:AddLayouts("layouts/item_grid.json")

if not (string.find(Tracker.ActiveVariantUID, "standard")) then
	Tracker:AddItems("items/single_transition.json")
	Tracker:AddItems("items/Location.json")
	Tracker:AddItems("items/LRtransition.json")
	Tracker:AddItems("items/UDtransition.json")
	Tracker:AddItems("items/Doors.json")
	Tracker:AddLayouts("layouts/transition_grid.json")
end
Tracker:AddLayouts("layouts/setting_grid.json")
--Tracker:AddItems("items/dungeon_items.json")

if not (string.find(Tracker.ActiveVariantUID, "items_only")) then

	Tracker:AddMaps("maps/maps.json")  
	Tracker:AddLayouts("layouts/map_tabs.json")
	if (string.find(Tracker.ActiveVariantUID, "standard")) then
		ScriptHost:LoadScript("scripts/logic.lua")
		Tracker:AddLocations("locations/locations.json")
		Tracker:FindObjectForCode("SettingNonrandomTransitions").Active=true
	else
		ScriptHost:LoadScript("scripts/logic_entrance.lua")	
		Tracker:AddLayouts("layouts/transition_grid.json")
		--ScriptHost:LoadScript("scripts/transition_mark.lua")
		Tracker:AddLocations("locations/locations_entrances.json")
	end
end
if (string.find(Tracker.ActiveVariantUID, "standard")) then
	Tracker:AddLayouts("layouts/tracker.json")
else
	Tracker:AddLayouts("layouts/transition_tracker.json")
end
Tracker:AddLayouts("layouts/broadcast.json") ]]

-- PC memory autotracking. How to add the rest of the items is in scripts/autotracker.lua.
ScriptHost:LoadScript("scripts/autotracker.lua")

--Initialize variables and object states
initialize()