function tracker_on_begin_loading_save_file()
    STATUS.TRACKER_READY = false
end

function tracker_on_finish_loading_save_file()
    STATUS.TRACKER_READY = true
    if LMR and LMR.invalidate then
        LMR.invalidate()
    end
end

function tracker_on_accessibility_updated()
    if LMR and LMR.on_accessibility_updated then
        LMR.on_accessibility_updated()
    end
    if GrailTablet and GrailTablet.refreshAll then
        GrailTablet.refreshAll()
    end
    if STATUS.TRACKER_READY then
        STATUS.ACCESS_COUNTER = STATUS.ACCESS_COUNTER + 1
        if CONFIG.PREFERENCE_ENABLE_DEBUG_LOGGING then
            print("Access Update #" .. math.floor(STATUS.ACCESS_COUNTER))
        end
    end
end

function tracker_on_pack_ready()
    STATUS.TRACKER_READY = true
    if CONFIG.PREFERENCE_ENABLE_DEBUG_LOGGING then
        print("Package ready at: " .. os.clock() - STATUS.START_CLOCK)
    end
    -- The toggle is created before layouts/tracker.json loads, so that first
    -- write cannot find the layout references. Apply the saved choice once
    -- the pack is ready. A click after that applies itself.
    if INSTANCE.LAYOUT_TOGGLE ~= nil then
        INSTANCE.LAYOUT_TOGGLE:applyLayout()
    end
end