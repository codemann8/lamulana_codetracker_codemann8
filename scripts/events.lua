function tracker_on_begin_loading_save_file()
    STATUS.TRACKER_READY = false
    -- Location sections restore during the load and each one notifies the
    -- gate handler. Hold that handler off so it does not pair pins in the
    -- order the file happens to restore them.
    if LMR and LMR.gate_shuffle then
        local gs = LMR.gate_shuffle
        gs.busy = true
        -- Drop the links from the session being replaced. apply_save_state
        -- writes the loaded ones back after the file is in.
        gs.pairs = {}
        gs.pending = nil
        gs.endless_l1_target = nil
        gs.endless_wait = false
        gs.endless_manual = false
        gs.seen = {}
        gs.cleared = {}
        gs.badged = {}
        gs.synced = false
    end
end

function tracker_on_finish_loading_save_file()
    STATUS.TRACKER_READY = true
    if LMR and LMR.apply_save_state and INSTANCE and INSTANCE.SAVED_TRACKER then
        local saved = INSTANCE.SAVED_TRACKER
        INSTANCE.SAVED_TRACKER = nil
        local ok, err = pcall(LMR.apply_save_state, saved)
        if not ok then
            print("Save storage: " .. tostring(err))
        end
    end
    if LMR and LMR.gate_shuffle then
        LMR.gate_shuffle.busy = false
    end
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