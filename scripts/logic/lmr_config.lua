-- La-Mulana randomizer logic settings used by scripts/logic/lmr_solver.lua.
-- Edit these to match the randomizer settings of the seed you are tracking.
--
-- NOTE: these options are now in-tracker settings (settings popup, items/settings.json)
-- and are NOT read from here when that checkbox is loaded - the checkbox wins:
--   boss_difficulty (Boss Logic: Easier = MEDIUM / Harder = HARD),
--   randomize_seals (mode icon, seal_shuffle_on, starts off),
--   alternate_mother_ankh, subweapon_only,
--   glitches (Lamp Glitch, Cat Pause, Raindrop, Ice Raindrop, Pot Clip,
--   Object Zip, Screen Mash),
--   require_ice_cape_for_lava (Ice Cape for lava),
--   require_flares_for_extinction (Flare Gun for Extinction),
--   require_software_combo_for_key_fairy (Miracle + Mekuri for Key Fairy),
--   damage_boosts (item / environment / enemy),
--   reduced_boss_count (on = 7 bosses, off = 8).
-- (Defaults below = randomizer defaults.)  Reload the pack after changing them.
--
-- When the autotracker reads a randomized seed, it sets those checkboxes from
-- the seed's settings string (scripts/autotracker.lua applySeedSettings). It
-- also mirrors the same values here, and still writes the keys that have no
-- checkbox: automatic_grail_points, automatic_hardmode, automatic_translations,
-- ushumgallu_assist. boss_count follows reduced_boss_count (7 or 8).
LMR_CONFIG = {
    -- Damage boosts enabled: "Item", "Environment", "Enemy"
    damage_boosts = {},
    starting_weapon = "Whip",            -- randomizer starting weapon item name
    require_software_combo_for_key_fairy = true,
    require_ice_cape_for_lava = true,
    require_flares_for_extinction = true,
    automatic_hardmode = false,
    automatic_grail_points = false,
    automatic_translations = false,
    ushumgallu_assist = true,
    featherless = false,
    reduced_boss_count = false,
    boss_count = 8,                      -- bosses needed to transform the Shrine
    boss_specific_ankh_jewels = false,   -- "Fixed Jewels"
    fools2020 = false,
    fools2021 = false,
    -- Abnormal boss (randomizer "Abnormal Boss"); nil = follow the tracker's
    -- "Difficulty Mode" item (diff_hard = Abnormal Boss).
    abnormal_boss = nil,
    -- Only used when gate shuffle is on: is Endless Corridor L1 open from the start?
    endless_l1_open = true,
    -- Subweapon ammo. false means an ammo subweapon is usable only when
    -- the player has the weapon and has marked that ammo. The ammo toggle
    -- is a farmable source, set by hand. true means owning the weapon
    -- counts as having its ammo.
    assume_ammo = false,
    -- Ankh jewels: "unspent" = jewels counted on the tracker minus guardians
    -- marked defeated; "collected" = any jewel counted is enough.
    jewel_mode = "unspent",
    debug = false,
}
