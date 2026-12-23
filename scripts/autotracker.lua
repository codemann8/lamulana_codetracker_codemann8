-- PC autotracking for the La-Mulana Remake.
--
-- EmoTracker reads the game process. This file turns those reads into items.
-- memory.json in the pack root holds the addresses. Pick the game in the
-- autotracker device list, then start autotracking. The tracker only reads.
--
-- memory.json
--   processes  Executable names. The device list is the union of these.
--              Windows is LaMulanaWin.exe. Steam Linux is LaMulana.bin.x86
--              (SteamDB app 230700). LaMulanaNoSteamMod.bin.x86 is the
--              no-steam Linux binary named in LaMulanaRecomp
--              tools/dwarf_source_recovery.py. Steam macOS launches
--              LaMulana.app. The running process is the binary inside that
--              bundle. This pack accepts that basename as LaMulana, and also
--              accepts LaMulana.app. A .dmg is the disk image, not a process.
--   module     Omitted. Addresses are relative to the process main module.
--              On Windows that module is LaMulanaWin.exe. LMRItemTracker's
--              DeepPointer reads the main module the same way.
--   variables  One object per value:
--     name     The string Lua passes to AddVariableWatch and ReadVariable.
--     address  Offset from the module. "0x...." is hex. A bare number is decimal.
--     offsets  Pointer chain. Start at address, read a pointer, add the next
--              offset, and repeat once per entry. The value is read at the
--              address you land on. That final address is not read as a pointer.
--              Leave offsets off for a static address.
--     type     uint8, int8, uint16, int16, uint32, int32, uint64, int64, float,
--              or double. Omitted means uint8. Use uint8 where a flag is a byte.
--     size     Optional. When set, the value is a byte range of this length.
--              Lua reads it with value.Length and value:Get(index). The index
--              is 1-based. Type is not applied to that range.
--     mask     Optional. Integer results are bitwise AND with this value.
--     module   Optional. Overrides the file module for this one variable.
--     absolute Optional true. address is a raw virtual address.
--     lmr      Ignored by EmoTracker. Copied from LMRItemTracker names.xml so
--              this file can be matched back to the old tracker. Coin-chest
--              bytes added for this script are not in names.xml. Their lmr
--              text is only a label.
--
-- memory.json holds one flag block and one inventory-word block for each
-- known FileVersion. AutoTracker:GetProcessImage() supplies FileVersion.
-- FilePath is the full path and Directory is the folder. The script reads
-- the block pair for that version. An unknown FileVersion, and a Mac or
-- Linux build that reports no FileVersion, does not read items or
-- locations. Directory is still recorded when the image query returns a
-- folder, and the seed files are still read from that folder.
-- The bases are LaMulanaRemake.cs in C:\Programs\LMRItemTracker\EyeOfTruth.Shared.
-- The randomizer's FileUtils.java names script.rcd hashes as 1.0 (1.0.0.1),
-- 1.1 (1.1.1.1), 1.3 (1.2.2.1 and 1.3.3.1), and 1.6 (1.6.6.x). It has no
-- hash for 1.5.5.x. 1.1.1.1 and 1.2.2.1 have no bases in LaMulanaRemake.cs,
-- so this script does not read them. 1.6.6.1 and 1.6.6.2 do not share bases,
-- so the script matches the full FileVersion and not the randomizer's "1.6".
--   1.0.0.1  bytes 0x2D5A70  wordsptr 0x2D5650  flags 0x2D59C0  igt 0x2D5044
--   1.3.3.1  bytes 0x2D7E80  wordsptr 0x2D7858  flags 0x2D7BC8  igt 0x2D724C
--   1.5.5.2  bytes 0x2E1E48  wordsptr 0x2E1820  flags 0x2E1B90  igt 0x2E1214
--   1.6.6.1  bytes 0x2D7D08  wordsptr 0x2D76E4  flags 0x2D7A40  igt 0x2D70D8
--   1.6.6.2  bytes 0x2E1E48  wordsptr 0x2E1820  flags 0x2E1B90  igt 0x2E1214
-- 1.5.5.2 and 1.6.6.2 share the bytes-1552 and words-1552 variables.
-- A byte-NNN value is the byte at index 0xNNN in the flag block.
-- A word-NNN value is the uint16 at index 0xNNN in the word block. That
-- block is the pointer stored at wordsptr, then 255 words. word-000 is
-- signed. The whip is absent when that word is 0xFFFF, which is -1.
-- The separate flags words and the in-game timer are not read. The timer
-- changes every frame. The current-field byte used to switch the map tab
-- is 0x9B6D7E on 1.6.6.1 and 0x9C0EE6 on Steam 1.6.6.2.
--
-- Script API
--   ScriptHost:AddVariableWatch(name, { "var", ... }, function(store, changed) end, period)
--   period is optional and defaults to 250 milliseconds.
--   store:ReadVariable("var") returns a number. A name that has never been
--   read returns 0. A failed read keeps the previous number, and that name
--   is left out of changed.
--   changed is the list of names whose value changed on this poll.
--   Return true when the callback is done. false or no return runs it again
--   on the next poll.
--
-- Item properties
--   Toggle: item.Active is true or false. Find the item with
--   Tracker:FindObjectForCode("knife").
--   Progressive: item.CurrentStage. Stage 0 is the disabled stage EmoTracker
--   inserts ahead of the stages in items/common.json. Whip stages are
--   1 whip, 2 chain whip, 3 flail whip. Shield stages are 1 buckler,
--   2 silver, 3 angel. Keysword stages are 1 keysword, 2 empowered.
--   Boss stages are 1 defeated and 2 ankh wedge. A defeated boss is set to
--   stage 1. Stage 2 is left alone.
--   progressive_toggle (the vessel): Active and CurrentStage are independent.
--   Stage 0 is the vessel. Stage 1 is Medicine of the Mind. Active is false
--   when the player has neither.
--   Consumable: item.AcquiredCount is the number held.
--   A location section's AvailableChestCount follows its flag. The count
--   drops when the flag is set and rises when the flag clears. A death
--   reloads an earlier save, and that is the rise. A location with
--   ModifiedByUser set can still be cleared by memory, but the count is
--   never raised there, so a chest the user marked by hand stays marked.
--   A chest click this script did not apply is also left alone.
--
-- Value rules from LMRItemTracker\Program.cs. The lmr field is that program's
-- item name. Flag numbers are the La-Mulana multiworld item and location
-- tables (jcbantuelle/la-mulana-multiworld).
--   A byte whose lmr name starts with w- is owned when the byte is >= 2.
--   That covers main weapons, the grail, maps, the diary, and treasures.
--   A word whose lmr name starts with inv- is owned when the word is >= 1.
--   Use items that have an inventory word use that word. A puzzle reward can
--   leave the flag byte at 1, which fails the w- test, while the word is 1.
--   Knife, axe, and katana stay on the w- byte. Those bytes are what already
--   matched a real save.
--   Shields are word-010 buckler, word-011 silver, word-012 angel, and
--   word-04b fake. Owned when the word is > 0. The highest real shield wins.
--   The fake silver shield does not count as the silver shield.
--   word-000 whip is owned when the signed value is not -1.
--   byte-07d chain and byte-07e flail use the w- rule and raise the whip stage.
--   Boss bytes byte-0f6 through byte-0fd are defeated when the byte is >= 3.
--   That is the guardian kill flag. It does not move when items are shuffled.
--   Mantra bytes other than amphisbaena are recited when the byte is >= 4.
--   byte-124 mantra-keysword >= 4 raises the keysword to stage 2.
--   byte-aea mantra-amphisbaena is recited when the byte is >= 1.
--   The ankh jewel count is word-013 plus how many of the eight guardians
--   are defeated. A guardian counts when its byte is >= 3. Do not also add
--   the per-boss jewel flags. Those are the same kills.
--   Sacred orbs are the ten w-orb bytes (byte-0c7 through byte-0d0), owned
--   at >= 2. The pack stores the count as (owned + 1) * 32, because the
--   solver uses floor(count / 32) - 1. Zero orbs is 32. Ten orbs is 352.
--   word-06b through word-074 are the current ammo counts. Those counts
--   are not tracked. The ammo toggle is a farmable source, and the player
--   sets it by hand. The inventory words still mark the subweapon itself.
--   byte-338 game-started is 0 on the title screen and while the player is dead.
--   This script does not change items while that byte is 0.
--   flags-1 is the death counter word. Bit 0x1000000 turning on is one death.
--   The pack has no death item for it yet.
--   Holy grail is also word-052 (broken) and word-053 (full), owned when >= 1.
--   The test below uses byte-0a9, which is the w-grail flag.
--   The four sigils are inventory items: word-041 Origin, word-042 Birth,
--   word-043 Life, word-044 Death. Those are the sigils. A seal door is a
--   separate byte. SEALS rows are those doors. need is the lowest value
--   that means the door is broken. The default is 1. A row with flags
--   instead of flag clears only when every listed byte is nonzero.
--   A row with mask clears when that one bit of the flag byte is set.
--   The four Mother Boss doors share flag 0x2de that way.
--   That sets the seal's cleared property. The ankh drawn on the icon
--   stays a hand check, because the broken byte does not say which ankh
--   the door wants. A reload that drops the byte clears it again. A hand
--   mark on a door whose byte is still 0 is left alone.
--   Each CHECKS row is one pack section and the flag that section's
--   vanilla contents write. The rows come from the pack logic nodes
--   (Loc: and Coin:) and from the chest write ops in the unrandomized
--   script.rcd. Update 2 runs when a chest is opened. Update 3 runs
--   when an item is picked up, when a drop is spawned, or when an
--   empty chest is opened. An item chest writes 1 on open and 2 on
--   pickup, on the same flag, so the section clears at 2. Looking in
--   the chest does not mark it. A coin chest writes its own flag at
--   the final value on open and adds the shared coin counter on the
--   drop. That counter cannot say which chest dropped, so a coin chest
--   still clears when it is opened. A death that drops the flag
--   reopens the section. A shuffled seed replaces the chest flag with
--   the placed item's flag, and the clear value comes from that
--   chest's writes.
--   The three language tablets are not chest rows. Ruin writes 0x529
--   and Birth writes 0x531 when that tablet is scanned. The Shrine
--   tablet on the front field writes nothing; the back field writes
--   0x4e2. Those are the tablets' glow flags, and a glow flag can be 1
--   without that tablet having been counted. What stops a tablet from
--   being counted twice is a separate list: the game keeps the text
--   block numbers of the language tablets already counted in a heap
--   block, and the pointer to it is at module+0x2D771C on 1.6.6.1.
--   The list holds 239 for Shrine, 333 for Ruin (Sky Fish), and 353
--   for Birth. On 1.6.6.1 the tablets follow that list. Other versions
--   use the glow flags. Flag 0x2e5 counts each tablet once, and 0x2ea is set on
--   the third. Automatic translations writes the count to 3 and
--   0x2ea to 1, which marks all three. The Ruin medicine statue
--   writes 0x34f when it hands over the medicine.
--   This script asks AutoTracker:GetProcessImage() for the exe path,
--   the directory, and FileVersion. It reads script.rcd, mapNN.msd, and
--   script_code.dat from that directory.
--   Chest id 0x2C, ground object id 0x2F, and the surface
--   skeleton item give id 0xB5 are matched by position. Their flags
--   replace the vanilla ones. A gift command in script_code.dat is
--   matched to the same command in the backup file. The live write
--   replaces that location's flag. A chest that already uses the new
--   flag keeps it, and the gift stays a hand check. The mantra scan
--   locations stay on the vanilla flag unless a chest took it.
--   The flag watch is created from the item-watch callback after the pack
--   has finished loading. That same callback asks GetProcessImage for the
--   exe path.
--   manifest.json sets enable_unsafe_scripting so io.open works.
--   Without the path or the files, locations stay on the vanilla flags.
--   Each memory watch returns true after it handles a snapshot. A false
--   result leaves that watch dirty, and the poller then reads it again
--   on every tick, ahead of new item reads.
--   SHOPS rows are the non-zero flags in that shop's script_code.dat
--   block. Leaving the shop after a purchase increments the flag.
--   Weights and ammo use flag 0, so those slots stay a hand check.
--   The remaining count drops for each flag that is >= 1, and it rises
--   by that same amount when the flag clears. byte-b57 is Xelpud's
--   talisman conversation.
--   A shuffled shop replaces these flags with the placed item's flag.
--
-- Location objects are resolved inside the watch callback. This file loads
-- before initialize(), so a lookup at load time runs before locations exist.
-- The items-only variant does not build the missing-section table. A missing
-- location is skipped.
--
-- full_* items, literacy, and full_handscanner are computed by the solver
-- from the items this script sets. Do not set them here.
--
-- manifest.json needs "platform": "pc". This pack does not set
-- process_name. The executable names are memory.json processes. If
-- auto_tracker_providers is present, the list has to include "pci". This
-- pack leaves that list unset, and PCI is chosen because the platform is
-- pc.

local GAME_STARTED = "byte-338"

-- kind "byte": owned when the variable is >= 2.
-- kind "word": owned when the variable is >= 1.
local TOGGLES = {
    { var = "byte-07f", kind = "byte", code = "knife" },
    { var = "byte-081", kind = "byte", code = "axe" },
    { var = "byte-082", kind = "byte", code = "katana" },
    { var = "byte-0a9", kind = "byte", code = "holygrail" },
    { var = "byte-0da", kind = "byte", code = "shrinemap" },
    { var = "word-008", kind = "word", code = "shuriken" },
    { var = "word-009", kind = "word", code = "rollingshuriken" },
    { var = "word-00a", kind = "word", code = "earthspear" },
    { var = "word-00b", kind = "word", code = "flaregun" },
    { var = "word-00c", kind = "word", code = "bomb" },
    { var = "word-00d", kind = "word", code = "chakram" },
    { var = "word-00e", kind = "word", code = "caltrops" },
    { var = "word-00f", kind = "word", code = "pistol" },
    { var = "word-014", kind = "word", code = "handscanner" },
    { var = "word-015", kind = "word", code = "djedpillar" },
    { var = "word-016", kind = "word", code = "minidoll" },
    { var = "word-017", kind = "word", code = "magatamajewel" },
    { var = "word-018", kind = "word", code = "cogofthesoul" },
    { var = "word-01a", kind = "word", code = "pochettekey" },
    { var = "word-01b", kind = "word", code = "dragonbone" },
    { var = "word-01c", kind = "word", code = "crystalskull" },
    { var = "word-01e", kind = "word", code = "pepper" },
    { var = "word-01f", kind = "word", code = "womanstatue" },
    { var = "word-020", kind = "word", code = "keyofeternity" },
    { var = "word-021", kind = "word", code = "serpentstaff" },
    { var = "word-024", kind = "word", code = "waterproofcase" },
    { var = "word-025", kind = "word", code = "heatproofcase" },
    { var = "word-026", kind = "word", code = "shellhorn" },
    { var = "word-027", kind = "word", code = "glove" },
    { var = "word-029", kind = "word", code = "isispendant" },
    { var = "word-02a", kind = "word", code = "crucifix" },
    { var = "word-02b", kind = "word", code = "helmet" },
    { var = "word-02c", kind = "word", code = "grappleclaw" },
    { var = "word-02d", kind = "word", code = "bronzemirror" },
    { var = "word-02e", kind = "word", code = "eyeoftruth" },
    { var = "word-02f", kind = "word", code = "ring" },
    { var = "word-030", kind = "word", code = "scalesphere" },
    { var = "word-031", kind = "word", code = "gauntlet" },
    { var = "word-032", kind = "word", code = "anchor" },
    { var = "word-033", kind = "word", code = "planemodel" },
    { var = "word-034", kind = "word", code = "philosophersocarina" },
    { var = "word-035", kind = "word", code = "feather" },
    { var = "word-036", kind = "word", code = "bookofthedead" },
    { var = "word-037", kind = "word", code = "fairyclothes" },
    { var = "word-038", kind = "word", code = "scriptures" },
    { var = "word-039", kind = "word", code = "hermesboots" },
    { var = "word-03a", kind = "word", code = "fruitofeden" },
    { var = "word-03b", kind = "word", code = "twinstatue" },
    { var = "word-03c", kind = "word", code = "bracelet" },
    { var = "word-03d", kind = "word", code = "perfume" },
    { var = "word-03e", kind = "word", code = "spaulder" },
    { var = "word-03f", kind = "word", code = "dimensionalkey" },
    { var = "word-040", kind = "word", code = "icecape" },
    { var = "word-041", kind = "word", code = "originsigil" },
    { var = "word-042", kind = "word", code = "birthsigil" },
    { var = "word-043", kind = "word", code = "lifesigil" },
    { var = "word-044", kind = "word", code = "deathsigil" },
    { var = "word-049", kind = "word", code = "mulanatalisman" },
    { var = "word-04a", kind = "word", code = "swimsuit" },
    { var = "word-04c", kind = "word", code = "msx2" },
    { var = "word-055", kind = "word", code = "readerexe" },
    { var = "word-056", kind = "word", code = "xmailerexe" },
    { var = "word-057", kind = "word", code = "yagomapexe" },
    { var = "word-058", kind = "word", code = "yagostrexe" },
    { var = "word-059", kind = "word", code = "bunemonexe" },
    { var = "word-05a", kind = "word", code = "bunplusexe" },
    { var = "word-05b", kind = "word", code = "torudeexe" },
    { var = "word-05c", kind = "word", code = "guildexe" },
    { var = "word-05d", kind = "word", code = "mantraexe" },
    { var = "word-05e", kind = "word", code = "emusicexe" },
    { var = "word-05f", kind = "word", code = "beolamuexe" },
    { var = "word-060", kind = "word", code = "deathvexe" },
    { var = "word-061", kind = "word", code = "randcexe" },
    { var = "word-062", kind = "word", code = "capstarexe" },
    { var = "word-063", kind = "word", code = "moveexe" },
    { var = "word-064", kind = "word", code = "mekuriexe" },
    { var = "word-065", kind = "word", code = "bounceexe" },
    { var = "word-066", kind = "word", code = "miracleexe" },
    { var = "word-067", kind = "word", code = "miraiexe" },
    { var = "word-068", kind = "word", code = "lamulanaexe" },
}

-- Owned when any test passes. kind "byte" is >= 2. kind "word" is >= 1.
-- These items have both a flag byte and an inventory word.
local EITHER = {
    {
        code = "lampoftime",
        tests = {
            { var = "byte-09b", kind = "byte" },
            { var = "word-019", kind = "word" },
            { var = "word-050", kind = "word" },
        },
    },
    {
        code = "talisman",
        tests = {
            { var = "byte-0a4", kind = "byte" },
            { var = "word-022", kind = "word" },
        },
    },
    {
        code = "diary",
        tests = {
            { var = "byte-104", kind = "byte" },
            { var = "word-048", kind = "word" },
        },
    },
    {
        code = "treasures",
        tests = {
            { var = "byte-103", kind = "byte" },
            { var = "word-047", kind = "word" },
        },
    },
}

-- Owned when the byte is >= 2. AcquiredCount is (owned + 1) * 32.
local ORBS = {
    "byte-0c7",
    "byte-0c8",
    "byte-0c9",
    "byte-0ca",
    "byte-0cb",
    "byte-0cc",
    "byte-0cd",
    "byte-0ce",
    "byte-0cf",
    "byte-0d0",
}

-- Defeated when the byte is >= 3. code is the pack item code.
-- Stage 2 on these items is the ankh wedge, which this script does not set.
-- loc is cleared when the guardian is defeated. Tiamat's room section is the
-- item chest, not the kill, so it has no loc.
local BOSSES = {
    { var = "byte-0f6", code = "amphisbaena", loc = "@Amphisbaena's Room/Amphisbaena" },
    { var = "byte-0f7", code = "sakit", loc = "@Sakit's Room/Sakit" },
    { var = "byte-0f8", code = "ellmac", loc = "@Ellmac's Room/Ellmac" },
    { var = "byte-0f9", code = "bahamut", loc = "@Bahamut's Room/Bahamut" },
    { var = "byte-0fa", code = "viy", loc = "@Viy's Room/Viy" },
    { var = "byte-0fb", code = "palenque", loc = "@Palenque's Room/Palenque" },
    { var = "byte-0fc", code = "baphomet", loc = "@Baphomet's Room/Baphomet" },
    { var = "byte-0fd", code = "tiamat" },
}

-- Vanilla location flags. A chest clears when its flag reaches the
-- pickup value read from the seed file. Rows without that value clear
-- when the byte is >= 1.
-- Item rows are the Loc: node for that section. Coin rows are the
-- chest write from the unrandomized script.rcd.
-- Room of Courage: x=900 is 0x13b (Coin Chest 1, left) and x=1100
-- is 0x138 (Coin Chest 2, right). 0x233 is the Illusion katana chest,
-- on the same screen as the fairy clothes.
local CHECKS = {
    { var = "byte-07d", code = "@Pylon of Power/Weapon" }, -- Chain Whip
    { var = "byte-07e", code = "@Scales of the Heart/Weapon" }, -- Flail Whip
    { var = "byte-07f", code = "@Altar of War/Weapon" }, -- Knife
    { var = "byte-080", code = "@Second Endless Corridor/Weapon" }, -- Key Sword
    { var = "byte-081", code = "@Serdab of Power/Weapon" }, -- Axe
    { var = "byte-082", code = "@East Zodiac/Wall Weapon" }, -- Katana
    { var = "byte-083", code = "@Room of Courage/Prove Courage" }, -- Shuriken
    { var = "byte-084", code = "@Ghost Lord/Weapon" }, -- Rolling Shuriken
    { var = "byte-085", code = "@Fountain of Heat/Weapon" }, -- Earth Spear
    { var = "byte-086", code = "@Serdab of Light/Weapon" }, -- Flare Gun
    { var = "byte-087", code = "@Altar of Power/Weapon" }, -- Bomb
    { var = "byte-088", code = "@Hekatonkheires's Room/Weapon" }, -- Chakram
    { var = "byte-089", code = "@Goddess's Water Jug/Weapon" }, -- Caltrops
    { var = "byte-08c", code = "@White Silver Altar/Weapon" }, -- Silver Shield
    { var = "byte-08d", code = "@Marduk's Room/Weapon" }, -- Angel Shield
    { var = "byte-08e", code = "@Cliff of Radiance/Ankh Chest" }, -- Ankh Jewel (Gate of Guidance)
    { var = "byte-08f", code = "@Dolphin's Room/Ankh Chest" }, -- Ankh Jewel (Mausoleum of the Giants)
    { var = "byte-090", code = "@Horus' Room of Pillars/Meditate Chest" }, -- Ankh Jewel (Temple of the Sun)
    { var = "byte-091", code = "@Oannes's Waterfall/Gyonin Chest" }, -- Ankh Jewel (Spring in the Sky)
    { var = "byte-092", code = "@Monument of Name/Ankh Chest" }, -- Ankh Jewel (Tower of Ruin)
    { var = "byte-094", code = "@Twin Flares/Ankh Chest" }, -- Ankh Jewel (Twin Labyrinths)
    { var = "byte-095", code = "@Mushussu's Room/Ankh Chest" }, -- Ankh Jewel (Dimensional Corridor)
    { var = "byte-097", code = "@Nuwa's Pyramid/Chest" }, -- Djed Pillar
    { var = "byte-098", code = "@Priest Alest/Given Item" }, -- Mini Doll
    { var = "byte-099", code = "@Tiamat's Room/Item" }, -- Magatama Jewel
    { var = "byte-09a", code = "@Cog of Life/Chest" }, -- Cog of the Soul
    { var = "byte-09c", code = "@Skanda's Room/Chest" }, -- Pochette Key
    { var = "byte-09e", code = "@Sakit's Room/Curse Chest" }, -- Crystal Skull
    { var = "byte-09f", code = "@Surrounding Wall of Spikes/Deflect Chest" }, -- Vessel
    { var = "byte-0a1", code = "@Parvati's Room/Chest" }, -- Woman Statue
    { var = "byte-0a2", code = "@Chi You's Room/Item" }, -- Key of Eternity
    { var = "byte-0a3", code = "@Underworld Palace/Anubis Chest" }, -- Serpent Staff
    { var = "byte-0a4", code = "@Great Colonnade: Right-Side Room/Viy Item" }, -- Talisman
    { var = "byte-0a7", code = "@Sound Canyon/Chest" }, -- Shell Horn
    { var = "byte-0a8", code = "@Sacred Lake/Floodgate Chest" }, -- Glove
    { var = "byte-0a9", code = "@Pit of the Holy Grail/Block Chest" }, -- Holy Grail
    { var = "byte-0aa", code = "@Isis's Room/Tablet Chest" }, -- Isis' Pendant
    { var = "byte-0ab", code = "@Heavenly Temple of the Cross/Light Up Heaven" }, -- Crucifix
    { var = "byte-0ad", code = "@Boneyard/Dias Chest" }, -- Grapple Claw
    { var = "byte-0ae", code = "@Altar of Mirrors/Chest" }, -- Bronze Mirror
    { var = "byte-0af", code = "@Verdandi's Tower/Chest" }, -- Eye of Truth
    { var = "byte-0b0", code = "@West Zodiac/Switch Weapon" }, -- Ring
    { var = "byte-0b1", code = "@Waterfall Approach/Chest" }, -- Scalesphere
    { var = "byte-0b2", code = "@Path to the Graveyard/Seal Chest" }, -- Gauntlet
    { var = "byte-0b4", code = "@Skuld's Tower/Vinama Platform Chest" }, -- Plane Model
    { var = "byte-0b5", code = "@Moon Pyramid: Burial Chamber/Sleep Chest" }, -- Philosopher's Ocarina
    { var = "byte-0b6", code = "@Village Altar/Chest" }, -- Feather
    { var = "byte-0b8", code = "@Mausoleum of Fairies/Key Fairy Chest" }, -- Fairy Clothes
    { var = "byte-0bb", code = "@Neptune's Feet/Eden Chest" }, -- Fruit of Eden
    { var = "byte-0bc", code = "@Third Endless Corridor/Speed Chest" }, -- Twin Statue
    { var = "byte-0be", code = "@Shiva's Room/Switch Chest" }, -- Perfume
    { var = "byte-0bf", code = "@Path to Life/Key Fairy Chest" }, -- Spaulder
    { var = "byte-0c0", code = "@Asura's Room/Eternity Chest" }, -- Dimensional Key
    { var = "byte-0c1", code = "@Treasury of Ice/Block Chest" }, -- Ice Cape
    { var = "byte-0c2", code = "@Room of Origin/Nuckelavee Chest" }, -- Origin Sigil
    { var = "byte-0c3", code = "@Bahrun's Waterfall/Seal Chest" }, -- Birth Sigil
    { var = "byte-0c4", code = "@Mural of Light/Seal Chest" }, -- Life Sigil
    { var = "byte-0c5", code = "@East Treasury/Chest" }, -- Death Sigil
    { var = "byte-0c7", code = "@Pillars Gate/Chest" }, -- Sacred Orb (Gate of Guidance)
    { var = "byte-0c8", code = "@Waterfall of the Goddess/Chest In Wall" }, -- Sacred Orb (Surface)
    { var = "byte-0c9", code = "@Star Palace of the Giants/Futo's Foot" }, -- Sacred Orb (Mausoleum of the Giants)
    { var = "byte-0ca", code = "@Great Colonnade: Left-Side Room/Kill Chest" }, -- Sacred Orb (Temple of the Sun)
    { var = "byte-0cb", code = "@Mural of Oannes/Seal Chest" }, -- Sacred Orb (Spring in the Sky)
    { var = "byte-0cc", code = "@Darkness Approach/Switch Chest" }, -- Sacred Orb (Chamber of Extinction)
    { var = "byte-0cd", code = "@West Demon Altar/Chest" }, -- Sacred Orb (Twin Labyrinths)
    { var = "byte-0ce", code = "@Sakit's Room/Four Seals Chest" }, -- Sacred Orb (Shrine of the Mother)
    { var = "byte-0cf", code = "@Fountain of Heat/Dais Chest" }, -- Sacred Orb (Tower of Ruin)
    { var = "byte-0d0", code = "@Anu's Room/Seal Chest" }, -- Sacred Orb (Dimensional Corridor)
    { var = "byte-0d1", code = "@Surface Skeleton/Scan Skeleton" }, -- Map (Surface)
    { var = "byte-0d2", code = "@Heavenly Corridor/Map Chest" }, -- Map (Gate of Guidance)
    { var = "byte-0d3", code = "@Approach of the Giants/Map Chest" }, -- Map (Mausoleum of the Giants)
    { var = "byte-0d4", code = "@Watchtower/Chest" }, -- Map (Temple of the Sun)
    { var = "byte-0d5", code = "@Goddess's Water Jug/Map Chest" }, -- Map (Spring in the Sky)
    { var = "byte-0d6", code = "@Twin's Footstool/Snake Enrage Chest" }, -- Map (Inferno Cavern)
    { var = "byte-0d7", code = "@Darkness Approach/Map Chest" }, -- Map (Chamber of Extinction)
    { var = "byte-0d8", code = "@West Zodiac/Chest In Wall" }, -- Map (Twin Labyrinths)
    { var = "byte-0d9", code = "@First Endless Corridor/Loop Chest" }, -- Map (Endless Corridor)
    { var = "byte-0da", code = "@West Treasury/Map Chest" }, -- Map (Shrine of the Mother)
    { var = "byte-0db", code = "@Fool's Confusion Corridor/Real Chest" }, -- Map (Gate of Illusion)
    { var = "byte-20a", code = "@Fool's Confusion Corridor/Trap Chest" },
    { var = "byte-0dc", code = "@Path to the Graveyard/Map Chest" }, -- Map (Graveyard of the Giants)
    { var = "byte-ad9", code = "@Path to the Graveyard/Trap Chest" },
    { var = "byte-0dd", code = "@Moonlight Grail/Map Chest" }, -- Map (Temple of Moonlight)
    { var = "byte-0de", code = "@Anterior Chamber/Map Chest" }, -- Map (Tower of the Goddess)
    { var = "byte-0df", code = "@Approach of the Philosophers/Map Chest" }, -- Map (Tower of Ruin)
    { var = "byte-0e0", code = "@Brahma's Room/Map Chest" }, -- Map (Chamber of Birth)
    { var = "byte-0e1", code = "@Kishar's Room/Map Chest" }, -- Map (Dimensional Corridor)
    { var = "byte-0e3", code = "@Xelpud/First Item" }, -- xmailer.exe
    { var = "byte-0e5", code = "@Door to Eden/Switch Chest" }, -- yagostr.exe
    { var = "byte-0e7", code = "@Treasury of Ice/Item In Wall" }, -- bunplus.com
    { var = "byte-0ea", code = "@Mural Depicting the Power of Words/Scan Mural" }, -- mantra.exe
    { var = "byte-0eb", code = "@Altar of Knowledge/Scan Mural" }, -- emusic.exe
    { var = "byte-0ec", code = "@Mushnahhu's Room/Scan Mural" }, -- beolamu.exe
    { var = "byte-0f1", code = "@Mekuri Master/Nigoro Maniac" }, -- mekuri.exe
    { var = "byte-0f2", code = "@Palenque's Room/Subweapon Chest" }, -- bounce.exe
    { var = "byte-0f4", code = "@Third Tomb/Dias Chest" }, -- mirai.exe
    { var = "byte-0f5", code = "@Retro Surface/Item In Wall" }, -- lamulana.exe
    { var = "byte-103", code = "@Pillars Gate/Pepper Turn In" }, -- Treasures
    { var = "byte-104", code = "@Ellmac's Room/Pillar Chest" }, -- Diary
    { var = "byte-105", code = "@Xelpud/Diary Turn In" }, -- Mulana Talisman
    { var = "byte-106", code = "@Draucet's Gift/Tablet" }, -- Provocative Bathing Suit
    { var = "byte-14f", code = "@Behind Xelpud Statue/Item In Wall" }, -- deathv.exe
    { var = "byte-a8e", code = "@Sacred Lake of the Sky/Slushfund Item" }, -- Pepper
    { var = "byte-a8f", code = "@Mulbruk/Anubis Item" }, -- Book of the Dead
    { var = "byte-a92", code = "@Sacred Lake of the Sky/Treasure Turn In" }, -- Anchor
    { var = "byte-156", code = "@Bahrun's Waterfall Source/Coin Chest" },
    { var = "byte-14d", code = "@Above Hot Spring/Coin Chest" },
    { var = "byte-155", code = "@Gazing Hill Tunnel/Coin Chest" },
    { var = "byte-13b", code = "@Room of Courage/Coin Chest 1" },
    { var = "byte-138", code = "@Room of Courage/Coin Chest 2" },
    { var = "byte-13c", code = "@Gate of Giant Faces/Trap Door Coin Chest" },
    { var = "byte-166", code = "@Last Shrine/Coin Chest" },
    { var = "byte-18b", code = "@Sun Pyramid: Burial Chamber/Coin Chest" },
    { var = "byte-1a2", code = "@Anunnaki's Stone Basin/Coin Chest" },
    { var = "byte-1ab", code = "@Twin's Footstool/Coin Chest" },
    { var = "byte-adb", code = "@Twin's Footstool/Trap Item" },
    { var = "byte-adc", code = "@Twin's Surrounding Wall/Trap Item" },
    { var = "byte-1ba", code = "@Echidna's Chamber/Coin Chest" },
    { var = "byte-401", code = "@Darkness Approach/Coin Chest" },
    { var = "byte-1ee", code = "@East Demon Altar/Coin Chest" },
    { var = "byte-1ec", code = "@Zu's Room/Coin Chest" },
    { var = "byte-203", code = "@Third Endless Corridor/Coin Chest" },
    { var = "byte-216", code = "@Viy's Room/Katana Chest" },
    { var = "byte-233", code = "@Mausoleum of Fairies/Katana Chest" },
    { var = "byte-22c", code = "@Entrance of Illusion/Coin Chest" },
    { var = "byte-242", code = "@First Tomb/Coin Chest" },
    { var = "byte-25a", code = "@Stairway of Eden/Coin Chest" },
    { var = "byte-2bb", code = "@Approach of Life/Coin Chest" },
    { var = "byte-2aa", code = "@Surrounding Wall of Spikes/Ninja Chest" },
    { var = "byte-2bf", code = "@Anshar's Room/Coin Chest" },
    { var = "byte-3fc", code = "@West Zodiac/Escape Chest" },
    { var = "byte-286", code = "@Path to Power/Coin Chest" },
    { var = "byte-27e", code = "@Urd's Tower/Switch Chest" },
    { var = "byte-2b3", code = "@Hanuman's Room/Coin Chest" },
    { var = "byte-2b1", code = "@Vishnu's Room/Coin Chest" },
    { var = "byte-3c8", code = "@Ganesha's Room/Scan Deity" }, -- BIRTH_GANESHA_SCANNED, 0 to 1 on the mural scan
    { var = "byte-2a6", code = "@Lakshmi's Room/Dance of Life" }, -- SKANDA_STATE, 0 to 1 on the dance
    { var = "byte-b57", code = "@Xelpud/Show Talisman" },
    -- The statue sets this when it gives Medicine of the Mind. A green
    -- or red medicine placed in a chest also sets it on pickup.
    { var = "byte-34f", code = "@Nuwa's Pyramid/Medicine of the Mind" },
}

-- Shop slots. count is the section size. vars are the slots with a flag.
-- Flag 0 is weights or ammo, and those slots are not listed. Sidro's
-- buckler and Mopiran's fake shield are the item flags, because the
-- shop block stores 0 for those two slots. Nebur's two inventories
-- share reader.exe and yagomap.exe. Penadvent and the fairy shop share
-- guild.exe. The fairy shop's Shell Horn flag is the Sound Canyon chest.
-- These shops have an all-zero vanilla list. A shuffled seed is what
-- gives the section flags: Gyonin regular (block 132), Kingvalley I
-- (103), Combaker (167), Knimare (220), and Draucet (1008). The Rando Shop
-- is the block the randomizer adds for a non-surface start. It is the first
-- added block, so its number is 1096. A stock file has no such block.
-- Little Brother keeps exit flag 0x1ea on every slot. That byte is
-- how many times you bought from him. counter uses the byte itself.
local SHOPS = {
    { code = "@Modro's Shop/Items", count = 3, vars = { "byte-096" } }, -- Hand Scanner
    { code = "@Nebur's Shop/Items", count = 3, vars = { "byte-0e2", "byte-0e4" } }, -- reader.exe, yagomap.exe
    { code = "@Nebur's Shop/4 Guardian Items", count = 3, vars = { "byte-2e6", "byte-0e2", "byte-0e4" } }, -- Mobile Super X2, reader.exe, yagomap.exe
    { code = "@Sidro's Shop/Items", count = 3, vars = { "byte-a8c", "byte-0a5", "byte-08a" } }, -- Buckler, Waterproof Case, Pistol
    { code = "@Penadvent of Ghost Shop/Items", count = 3, vars = { "byte-0e9" } }, -- guild.exe
    { code = "@Mover Athleland's Shop/Items", count = 3, vars = { "byte-0f0" } }, -- move.exe
    { code = "@Greedy Charlie's Shop/Items", count = 3, vars = { "byte-0ba" } }, -- Hermes' Boots
    { code = "@Giant Mopiran's Shop/Items", count = 3, vars = { "byte-a90" } }, -- Fake Silver Shield
    { code = "@Shalom III's Shop/Items", count = 3, vars = { "byte-0e6" } }, -- bunemon.exe
    { code = "@Usas VI's Shop/Items", count = 3, vars = { "byte-0a6" } }, -- Heatproof Case
    { code = "@Kingvalley I's Shop/Items", count = 3, vars = {} }, -- weights and ammo until the seed replaces them
    { code = "@Kingvalley II's Shop/Items", count = 3, vars = { "byte-0b9" } }, -- Scriptures
    { code = "@Gyonin's Shop/Items", count = 3, vars = {} }, -- weights and ammo until the seed replaces them
    { code = "@Gyonin's Shop/Secret Items", count = 3, vars = { "byte-0a7", "byte-0e9", "byte-0ee" } }, -- Shell Horn, guild.exe, randc.exe
    { code = "@Energetic Belmont's Shop/Items", count = 3, vars = { "byte-0f3" } }, -- miracle.exe
    { code = "@Nemesistwo's Shop/Items", count = 3, vars = { "byte-0ef" } }, -- capstar.exe
    { code = "@Efspi's Shop/Items", count = 3, vars = { "byte-0e8" } }, -- torude.exe
    { code = "@Combaker's Shop/Items", count = 3, vars = {} }, -- weights and ammo until the seed replaces them
    { code = "@Mud Man Qubert's Shop/Items", count = 3, vars = { "byte-093" } }, -- Ankh Jewel (Birth)
    { code = "@Little Brother's Shop/Items", count = 3, vars = {}, counter = 0x1ea }, -- one per purchase
    { code = "@Big Brother's Shop/Items", count = 3, vars = { "byte-09d" } }, -- Dragon Bone
    { code = "@Sturdy Snake's Shop/Items", count = 3, vars = { "byte-0bd" } }, -- Bracelet
    { code = "@Metagear's Shop/Items", count = 3, vars = { "byte-09b" } }, -- Lamp of Time
    { code = "@Knimare's Shop/Items", count = 3, vars = {} }, -- weights and ammo until the seed replaces them
    { code = "@Draucet's Shop/Items", count = 3, vars = {} }, -- weights and ammo until the seed replaces them
    { code = "@Rando Shop/Items", count = 3, vars = {} }, -- weights and ammo until the seed replaces them
}

-- Seal doors. flag is the world-flag index, the byte at FLAG_BASE + flag.
-- need is the lowest value that means broken. Omitted means 1.
-- flags is a list, and every byte in it has to be nonzero.
-- Mulbruk (0x18e) and the fish shop (0x197) are already 1 before the
-- seal is hit. The seal write assigns 2.
-- Extinction's chest door assigns 1 to 0x1c8. The perma-light byte
-- 0x1c2 is shared. The Birth door (screen 15-03-00, Seal L7) assigns
-- 1 when the byte is 0. The Extinction perma-light (Seal L3) assigns
-- 2 only when the byte is already 1, so 1, 2, and 3 all mean the
-- Birth door is broken. The Extinction chest icon still waits until
-- both bytes are nonzero. The Birth icon is seal_birth.
-- The quad icons are the four seals in Sakit's room. The Crystal Skull
-- door is the spike icon. Mother Boss 1-4 are the True Shrine ankh
-- seals on screen 18-03-00. Randomize Seals changes arg 0, the sigil
-- the door shows. It does not move the flag write. Vanilla script.rcd
-- and SealRandomizer.getSealNode agree on which door writes which bit
-- of flag 0x2de: Origin O8 sets 0x1, Birth B7 sets 0x2, Life L8 sets
-- 0x4, and Death D6 sets 0x8. Each write also adds 1 to count 0x2b6.
-- mask is that one bit. The door is broken when the bit is set.
local SEALS = {
    { code = "seal_surface_waterfall", flag = 0x14a },
    { code = "seal_surface_hotspring", flag = 0x14d },
    { code = "seal_guidance", flag = 0x12d },
    { code = "seal_sun_mulbruk", flag = 0x18e, need = 2 },
    { code = "seal_sun_exit", flag = 0x187 },
    { code = "seal_sun_shop", flag = 0x18d },
    { code = "seal_sky_chest", flag = 0x190 },
    { code = "seal_sky_shop", flag = 0x197, need = 2 },
    { code = "seal_sky_bahamut", flag = 0x19b },
    { code = "seal_inferno", flag = 0x1af },
    { code = "seal_extinction", flags = { 0x1c8, 0x1c2 } },
    { code = "seal_endless", flag = 0x200 },
    { code = "seal_illusion", flag = 0x230 },
    { code = "seal_graveyard", flag = 0x248 },
    { code = "seal_moonlight", flag = 0x269 },
    { code = "seal_ruin", flag = 0x298 },
    { code = "seal_dimension", flag = 0x2bd },
    { code = "seal_mother_quad1", flag = 0x383 },
    { code = "seal_mother_quad2", flag = 0x385 },
    { code = "seal_mother_quad3", flag = 0x38f },
    { code = "seal_mother_quad4", flag = 0x390 },
    { code = "seal_mother_spike", flag = 0x211 },
    { code = "seal_mother_boss1", flag = 0x2de, mask = 0x1 }, -- Origin, Seal O8
    { code = "seal_mother_boss2", flag = 0x2de, mask = 0x2 }, -- Birth, Seal B7
    { code = "seal_mother_boss3", flag = 0x2de, mask = 0x4 }, -- Life, Seal L8
    { code = "seal_mother_boss4", flag = 0x2de, mask = 0x8 }, -- Death, Seal D6
    { code = "seal_birth", flag = 0x1c2 }, -- Birth door sets 1; 2 and 3 come later
}

-- Grail tablets: GrailTablet items (active 1 = uncollected, 0 = collected).
-- flag is the tablet's grail flag byte, set when that tablet is read. The
-- numbers are FlagConstants.TABLET_GRAIL_*. Guidance 0x064 was confirmed by
-- a memdiff. Surface 0x54e is the randomizer's flag for a non-Surface start.
-- A Surface start did not set it when the Surface tablet was read.
-- Reduced Boss Count writes 1 to every TABLET_GRAIL_* byte except Surface,
-- Shrine front (0x06c), and the True Shrine (0x075) in the starting save,
-- so the Holy Grail counts as empowered. Those bytes no longer mean the
-- tablet was read. The tablet writes LocationCoordinateMapper.getGrailFlag
-- instead. reducedFlag is that byte: a broken-tablet glow flag the
-- randomizer reused. Shrine front, the True Shrine, and Surface keep flag.
-- Mother uses 0x06c until all eight guardians are defeated, then 0x075.
-- See applyGrailTablets.
local GRAIL_TABLETS = {
    { code = "grailtablet_surface", flag = 0x54e },
    { code = "grailtablet_guidance", flag = 0x064, reducedFlag = 0x455 },
    { code = "grailtablet_mausoleum", flag = 0x065, reducedFlag = 0x45c },
    { code = "grailtablet_sun", flag = 0x066, reducedFlag = 0x45e },
    { code = "grailtablet_sky", flag = 0x067, reducedFlag = 0x464 },
    { code = "grailtablet_inferno", flag = 0x068, reducedFlag = 0x46b },
    { code = "grailtablet_extinction", flag = 0x069, reducedFlag = 0x476 },
    { code = "grailtablet_twin", flag = 0x06a, reducedFlag = 0x54f },
    { code = "grailtablet_endless", flag = 0x06b, reducedFlag = 0x491 },
    { code = "grailtablet_mother", flag = 0x06c, trueShrineFlag = 0x075 },
    { code = "grailtablet_illusion", flag = 0x06d, reducedFlag = 0x4a9 },
    { code = "grailtablet_graveyard", flag = 0x06e, reducedFlag = 0x4b7 },
    { code = "grailtablet_moonlight", flag = 0x06f, reducedFlag = 0x4b9 },
    { code = "grailtablet_goddess", flag = 0x070, reducedFlag = 0x4bd },
    { code = "grailtablet_ruin", flag = 0x071, reducedFlag = 0x550 },
    { code = "grailtablet_birth", flag = 0x072, reducedFlag = 0x4c1 },
    { code = "grailtablet_twinback", flag = 0x073, reducedFlag = 0x490 },
    { code = "grailtablet_dimension", flag = 0x074, reducedFlag = 0x4c4 }
}

-- Positions and vanilla shop lists. A missing file leaves the flags
-- below in place. The live read is inside the memory watch, not here,
-- so a failure cannot skip the item watch registration.
ScriptHost:LoadScript("scripts/chest_positions.lua")
ScriptHost:LoadScript("scripts/shop_specs.lua")
ScriptHost:LoadScript("scripts/gift_specs.lua")
ScriptHost:LoadScript("scripts/seed_read.lua")

local function flagNumber(var)
    return tonumber(string.sub(var, 6), 16)
end

for _, row in ipairs(CHECKS) do
    row.vanilla = flagNumber(row.var)
    row.flag = row.vanilla
    row.need = 1
end

for _, row in ipairs(SHOPS) do
    row.vanillaFlags = {}
    row.flags = {}
    for _, var in ipairs(row.vars) do
        local flag = flagNumber(var)
        row.vanillaFlags[#row.vanillaFlags + 1] = flag
        row.flags[#row.flags + 1] = flag
    end
end

local announced = false
local reportedWatchFault = false
local reportedFlagFault = false

-- Set when an item value actually changes. Active and CurrentStage update
-- the icon and do not request an accessibility pass. Without one, the
-- route solver never runs, so the icon can light up while the map keeps
-- the old routes. AcquiredCount and chest clears do request a pass.
-- One table, shared by the item watch and the flag watch. A forked Lua
-- state gives each closure its own copy of a string or boolean. The game
-- folder has to be the same value in both, or seedState stays "pending"
-- and no map location is cleared.
local track = { routesStale = false }

local function setToggle(code, owned)
    local item = Tracker:FindObjectForCode(code)
    if item ~= nil and item.Active ~= owned then
        item.Active = owned
        track.routesStale = true
    end
end

local function setCount(code, count, maxCount)
    local item = Tracker:FindObjectForCode(code)
    if item == nil then
        return
    end
    if count < 0 then
        count = 0
    end
    if count > maxCount then
        count = maxCount
    end
    if item.AcquiredCount ~= count then
        item.AcquiredCount = count
        track.routesStale = true
    end
end

local function setStage(item, stage)
    if item ~= nil and item.CurrentStage ~= stage then
        item.CurrentStage = stage
        track.routesStale = true
    end
end

local function setBoss(code, defeated)
    local item = Tracker:FindObjectForCode(code)
    if item == nil then
        return
    end
    if defeated then
        if item.CurrentStage < 1 then
            setStage(item, 1)
        end
    else
        setStage(item, 0)
    end
end

local function clearSection(code)
    local section = findObjectForCode(code)
    if section ~= nil then
        section.AvailableChestCount = 0
    end
end

local function writeChestCount(section, count)
    if section.AvailableChestCount ~= count then
        section.AvailableChestCount = count
    end
end

-- How many clears this script has applied from memory, per section code.
-- A count lower than that is a hand check. Right-clicking the map sets
-- Location.ModifiedByUser, and undo does not clear it again. On such a
-- location memory may still clear chests, but never gives one back.
local sectionClears = {}

-- Last broken value applied for a seal door, 0 or 1. nil until the
-- first live read. A hand mark made while the byte is still 0 stays.
local sealApplied = {}

-- openedNotTaken is true when the chest has been looked into and the
-- item is still in it. The first time that section is seen, a clear
-- left by the old open rule is removed. A clear whose flag is still 0
-- is left alone. A right-click lock only stops chests from being given
-- back: a chest the user marked by hand stays marked, while a chest that
-- memory says is collected is still cleared, even if the user marked the
-- location by mistake and then undid it.
local function syncClears(code, memoryClears, openedNotTaken)
    local section = findObjectForCode(code)
    if section == nil or section.AvailableChestCount == nil then
        return
    end
    local userModified = section.Owner ~= nil and section.Owner.ModifiedByUser == true

    local chestCount = section.ChestCount or 0
    if memoryClears < 0 then
        memoryClears = 0
    end
    if memoryClears > chestCount then
        memoryClears = chestCount
    end

    local accounted = sectionClears[code]
    if accounted == nil then
        local available = section.AvailableChestCount
        local alreadyCleared = chestCount - available
        if alreadyCleared < 0 then
            alreadyCleared = 0
        end
        if memoryClears > alreadyCleared then
            local applied = memoryClears - alreadyCleared
            if applied > available then
                applied = available
            end
            writeChestCount(section, available - applied)
            accounted = alreadyCleared + applied
        elseif openedNotTaken and alreadyCleared > memoryClears and not userModified then
            local give = alreadyCleared - memoryClears
            writeChestCount(section, available + give)
            accounted = memoryClears
        else
            -- The tracker already shows every clear the save has. Own
            -- those, so a later drop can put them back. Anything cleared
            -- beyond the save stays cleared.
            accounted = memoryClears
        end
        sectionClears[code] = accounted
        return
    end

    local delta = memoryClears - accounted
    if delta > 0 then
        local available = section.AvailableChestCount
        local applied = delta
        if applied > available then
            applied = available
        end
        -- A clear we could not apply was already a hand check.
        writeChestCount(section, available - applied)
        sectionClears[code] = accounted + applied
    elseif delta < 0 and not userModified then
        local available = section.AvailableChestCount
        local give = -delta
        local room = chestCount - available
        if room < 0 then
            room = 0
        end
        if give > room then
            give = room
        end
        writeChestCount(section, available + give)
        sectionClears[code] = memoryClears
    elseif delta < 0 then
        -- Marked by hand at some point. Do not give chests back, but
        -- follow the save so a later pickup clears again.
        sectionClears[code] = memoryClears
    else
        local target = chestCount - memoryClears
        if section.AvailableChestCount > target then
            writeChestCount(section, target)
        end
    end
end

local function testPasses(store, test)
    local value = store:ReadVariable(test.var)
    if test.kind == "byte" then
        return value >= 2
    end
    return value >= 1
end

local function applyWhip(store)
    local item = Tracker:FindObjectForCode("whip")
    if item == nil then
        return
    end
    local stage = 0
    if store:ReadVariable("word-000") ~= -1 then
        stage = 1
        if store:ReadVariable("byte-07d") >= 2 then
            stage = 2
        end
        if store:ReadVariable("byte-07e") >= 2 then
            stage = 3
        end
    end
    setStage(item, stage)
end

local function applyShield(store)
    local item = Tracker:FindObjectForCode("shield")
    if item == nil then
        return
    end
    local stage = 0
    if store:ReadVariable("word-010") > 0 then
        stage = 1
    end
    if store:ReadVariable("word-011") > 0 then
        stage = 2
    end
    if store:ReadVariable("word-012") > 0 then
        stage = 3
    end
    setStage(item, stage)
end

local function applyKeysword(store)
    local item = Tracker:FindObjectForCode("keysword")
    if item == nil then
        return
    end
    local stage = 0
    if store:ReadVariable("byte-080") >= 2 then
        stage = 1
        if store:ReadVariable("byte-124") >= 4 then
            stage = 2
        end
    end
    setStage(item, stage)
end

local function applyVessel(store)
    local item = Tracker:FindObjectForCode("vessel")
    if item == nil then
        return
    end
    local medicine = store:ReadVariable("byte-108") >= 2
        or store:ReadVariable("byte-109") >= 2
        or store:ReadVariable("byte-10a") >= 2
    local owned = medicine or store:ReadVariable("byte-09f") >= 2
    local stage = medicine and 1 or 0
    if item.Active ~= owned then
        item.Active = owned
        track.routesStale = true
    end
    setStage(item, stage)
end

local function applyOrbs(store)
    local owned = 0
    for _, var in ipairs(ORBS) do
        if store:ReadVariable(var) >= 2 then
            owned = owned + 1
        end
    end
    setCount("sacredorb", (owned + 1) * 32, 352)
end

local function apply(store)
    applyWhip(store)
    applyShield(store)
    applyKeysword(store)
    applyVessel(store)
    applyOrbs(store)

    for _, row in ipairs(TOGGLES) do
        local value = store:ReadVariable(row.var)
        local owned = false
        if row.kind == "byte" then
            owned = value >= 2
        else
            owned = value >= 1
        end
        setToggle(row.code, owned)
    end

    for _, row in ipairs(EITHER) do
        local owned = false
        for _, test in ipairs(row.tests) do
            if testPasses(store, test) then
                owned = true
                break
            end
        end
        setToggle(row.code, owned)
    end

    local bossKills = 0
    for _, row in ipairs(BOSSES) do
        local defeated = store:ReadVariable(row.var) >= 3
        local userOwned = false
        if row.loc ~= nil then
            local section = findObjectForCode(row.loc)
            if section ~= nil and section.Owner ~= nil and section.Owner.ModifiedByUser then
                userOwned = true
            end
        end
        if not userOwned then
            setBoss(row.code, defeated)
        end
        -- A defeated boss clears its location even if the user marked it.
        if defeated and row.loc ~= nil then
            clearSection(row.loc)
        end
        if defeated then
            bossKills = bossKills + 1
        end
    end
    setCount("ankhjewel", store:ReadVariable("word-013") + bossKills, 9)
end

-- One flag block and one inventory-word block per memory layout. The
-- callback reads the pair that matches FileVersion. The other pairs stay
-- in the watch so this callback still runs before the process image has
-- been queried. Rebuilding the watch from inside its own callback would
-- dispose the function that is running.
local watch = {
    "bytes-1001",
    "words-1001",
    "bytes-1331",
    "words-1331",
    "bytes-1661",
    "words-1661",
    "bytes-1552",
    "words-1552",
    "tablets-1661",
}

-- A sized memory.json value is an object with Get. A missing read is the
-- number 0. Get's index is 1-based, so flag 0 is Get(1).
local function rangeByte(range, offset)
    if type(offset) ~= "number" or type(range) == "number" or range == nil then
        return nil
    end
    local ok, value = pcall(function()
        return range:Get(offset + 1)
    end)
    if not ok or type(value) ~= "number" then
        return nil
    end
    return value
end

local function readNamed(raw, name)
    local layout = track.layout
    if layout == nil or type(name) ~= "string" then
        return 0
    end
    local kind, hex = string.match(name, "^(%a+)%-(%x+)$")
    local index = tonumber(hex, 16)
    if kind == nil or index == nil then
        return 0
    end
    if kind == "byte" then
        local value = rangeByte(raw:ReadVariable(layout.bytesName), index)
        if value == nil then
            return 0
        end
        return value
    end
    if kind == "word" then
        local range = raw:ReadVariable(layout.wordsName)
        local lo = rangeByte(range, index * 2)
        local hi = rangeByte(range, index * 2 + 1)
        if lo == nil or hi == nil then
            return 0
        end
        local value = lo + hi * 256
        -- word-000 is the only signed word. 0xFFFF means the whip is absent.
        if index == 0 and value >= 32768 then
            return value - 65536
        end
        return value
    end
    return 0
end

-- Copies the language-tablet list into track.tabletList, a list of 32
-- block numbers. Only a version whose layout names the list reads it.
-- A read that fails (the pointer is null before a save is loaded, or the
-- range is not readable) leaves the last list in place. track.tabletList
-- stays nil until the first good read, and applyTablets then uses the
-- glow flags.
local function noteTabletList(raw)
    local layout = track.layout
    if layout == nil or layout.tabletsName == nil then
        track.tabletList = nil
        return
    end
    local range = raw:ReadVariable(layout.tabletsName)
    if type(range) == "number" or range == nil then
        return
    end
    local ids = {}
    for slot = 0, 31 do
        local at = slot * 4
        local b0 = rangeByte(range, at)
        local b1 = rangeByte(range, at + 1)
        local b2 = rangeByte(range, at + 2)
        local b3 = rangeByte(range, at + 3)
        if b0 == nil or b1 == nil or b2 == nil or b3 == nil then
            return
        end
        ids[slot + 1] = b0 + b1 * 256 + b2 * 65536 + b3 * 16777216
    end
    track.tabletList = ids
end

local function blobsReady(raw)
    local layout = track.layout
    if layout == nil then
        return false
    end
    if rangeByte(raw:ReadVariable(layout.bytesName), 0) == nil then
        return false
    end
    if rangeByte(raw:ReadVariable(layout.wordsName), 0) == nil then
        return false
    end
    return true
end

-- Assigned after the location helpers exist. The item watch calls it so a
-- chest clear still lands when the seed reload on the memory watch returns
-- before it applies locations.
local applyLiveLocations

-- The location watch has to be created from this callback. A watch created
-- while the pack is loading belongs to the state that gets copied, and that
-- copy's callback does not run. This callback does run: the live line below
-- is reaching the terminal.
local registerLocationWatch
local noteProcessImage

-- The accessibility hook sets this flag only after a pass. A pass that
-- is already going, or a toggle that never asks for a pass, keeps the
-- old routes. Solve after the writes when an item changed, then ask
-- for the pass that colors the map. Chest-only updates already ask.
local reportedLogicFault = false
local function updateRoutes()
    if LMR ~= nil then
        LMR.check_fingerprint = true
    end
    if not track.routesStale then
        return
    end
    track.routesStale = false
    if LMR ~= nil and LMR.ensure ~= nil then
        local ok, err = pcall(LMR.ensure)
        if not ok and not reportedLogicFault then
            reportedLogicFault = true
            print("La-Mulana autotracker: the route update failed. " .. tostring(err))
        end
    end
    local root = Tracker.RootLocation
    local state = root and root.OwnerState
    local locs = state and state.Locations
    if locs == nil or locs.RefreshAccessibility == nil then
        return
    end
    local ok, err = pcall(function()
        locs:RefreshAccessibility(false)
    end)
    if not ok and not reportedLogicFault then
        reportedLogicFault = true
        print("La-Mulana autotracker: the route update failed. " .. tostring(err))
    end
end

ScriptHost:AddVariableWatch("lamulana", watch, function(store, changed)
    local retryVersion = false
    local ok, err = pcall(function()
        if track.layout == nil and noteProcessImage ~= nil then
            noteProcessImage()
        end
        if not track.locationWatchArmed and registerLocationWatch ~= nil then
            registerLocationWatch()
        end
        noteTabletList(store)
        if track.layout == nil then
            -- Seed files do not need a memory layout. A Mac or Linux build
            -- has a directory and no Windows FileVersion.
            if track.seedState == "pending" and track.gameDirectory ~= nil and applyLiveLocations ~= nil then
                applyLiveLocations(false)
            end
            -- The image query can miss for a moment after the process
            -- connects. A false return polls again. An unsupported
            -- version has already been reported and does not spin.
            if track.rejectedVersion == nil and not track.reportedMissingVersion then
                track.versionTries = (track.versionTries or 0) + 1
                if track.versionTries <= 100 then
                    retryVersion = true
                elseif not track.reportedGiveUp then
                    track.reportedGiveUp = true
                    print(missingVersionLine())
                end
            end
            return
        end
        -- The inventory pointer is null on the title screen. Leave items
        -- alone until both blocks can be read. A failed word read must
        -- not look like an empty whip: word 0 is owned at every value
        -- other than -1.
        if not blobsReady(store) then
            return
        end
        local items = {
            ReadVariable = function(_, name)
                return readNamed(store, name)
            end,
        }
        -- Dead or title. Leave items and chest checks alone. The seed
        -- files can still be read, because the folder does not depend
        -- on the save being live.
        if items:ReadVariable(GAME_STARTED) == 0 then
            announced = false
            if applyLiveLocations ~= nil then
                applyLiveLocations(false)
            end
            return
        end
        if not announced then
            print("La-Mulana autotracker: game memory is live. FileVersion is " .. tostring(track.fileVersion) .. ".")
            announced = true
        end
        apply(items)
        if applyLiveLocations ~= nil then
            applyLiveLocations(true)
        end
    end)
    if not ok and not reportedWatchFault then
        reportedWatchFault = true
        print("La-Mulana autotracker: an item update failed. " .. tostring(err))
    end
    if retryVersion then
        return false
    end
    updateRoutes()
    return true
end)

-- Flag bytes, 0x1000 of them. FLAG_BASE is set from FileVersion before
-- the watch is registered. The exe path and FileVersion come from
-- AutoTracker:GetProcessImage(). This watch does not include the in-game
-- timer. That counter changes every frame, and a watch that included it
-- woke the location pass on those changes. A failed read of any page in a
-- wider span also failed the flag read.
-- Location clears come from the flag watch. The item watch is the backup.
-- Shared state lives on track. EmoTracker copies the pack into the live Lua state one closure at a
-- time, and a plain local that one function assigns and another reads is no longer shared there.
-- track.flagBase is the flag block offset, set from FileVersion by rememberVersion.
local FLAG_BYTES = 0x1000
local GAME_STARTED_FLAG = 0x338

-- bytes is the flag array. words is the static slot that holds the
-- inventory pointer. bytesName and wordsName are the memory.json ranges.
-- 1.5.5.2 and 1.6.6.2 use the same pair. field is the current-area
-- byte. 1.6.6.1 is 0x9B6D7E. Steam 1.6.6.2 is 0x9C0EE6.
local LAYOUTS = {
    ["1.0.0.1"] = {
        bytes = 0x2D5A70,
        words = 0x2D5650,
        bytesName = "bytes-1001",
        wordsName = "words-1001",
    },
    ["1.3.3.1"] = {
        bytes = 0x2D7E80,
        words = 0x2D7858,
        bytesName = "bytes-1331",
        wordsName = "words-1331",
    },
    ["1.5.5.2"] = {
        bytes = 0x2E1E48,
        words = 0x2E1820,
        bytesName = "bytes-1552",
        wordsName = "words-1552",
        field = 0x9C0EE6,
    },
    ["1.6.6.1"] = {
        bytes = 0x2D7D08,
        words = 0x2D76E4,
        bytesName = "bytes-1661",
        wordsName = "words-1661",
        field = 0x9B6D7E,
        -- memory.json range: the pointer at module+0x2D771C, then the
        -- 32 block numbers (uint32) of the language tablets counted.
        tabletsName = "tablets-1661",
    },
    ["1.6.6.2"] = {
        bytes = 0x2E1E48,
        words = 0x2E1820,
        bytesName = "bytes-1552",
        wordsName = "words-1552",
        field = 0x9C0EE6,
    },
}

track.gameDirectory = nil
track.fileVersion = nil
track.latestSegment = nil
track.seedState = "pending"
track.flagSignature = nil
track.needSeedLoad = true
track.loadFailures = 0
track.sessionLive = false
track.waitStart = nil
track.snapLocations = false

local function copyList(source)
    local out = {}
    if source == nil then
        return out
    end
    for i, value in ipairs(source) do
        out[i] = value
    end
    return out
end

local function nowSeconds()
    if os == nil or os.time == nil then
        return nil
    end
    local ok, value = pcall(os.time)
    if ok and type(value) == "number" then
        return value
    end
    return nil
end

local function currentSignature()
    local parts = {}
    for _, row in ipairs(CHECKS) do
        parts[#parts + 1] = row.code .. "=" .. tostring(row.flag or -1) .. ":" .. tostring(row.need or 1)
    end
    for _, row in ipairs(SHOPS) do
        local flags = {}
        for _, flag in ipairs(row.flags) do
            flags[#flags + 1] = tostring(flag)
        end
        parts[#parts + 1] = row.code .. "=" .. table.concat(flags, ",")
    end
    return table.concat(parts, ";")
end

-- A new flag map reopens script-applied clears from the previous seed.
-- The first map does not, so hand checks made before tracking stay put.
local function noteSignature()
    local sig = currentSignature()
    if track.flagSignature ~= nil and sig ~= track.flagSignature then
        for key in pairs(sectionClears) do sectionClears[key] = nil end
        track.snapLocations = true
    end
    track.flagSignature = sig
end

-- nil until the backup map has been tried. false means it could not be read.
local vanillaNeeds

local function fallbackVanilla(reason)
    if vanillaNeeds == nil and io ~= nil and type(readVanillaChestNeeds) == "function" then
        local directory = LAMULANA_GAME_DIRECTORY
        if type(directory) ~= "string" or directory == "" then
            directory = track.gameDirectory
        end
        if type(directory) == "string" and directory ~= "" then
            local ok, needs = pcall(function()
                return readVanillaChestNeeds(directory)
            end)
            if ok and type(needs) == "table" then
                vanillaNeeds = needs
            else
                vanillaNeeds = false
            end
        end
    end
    for _, row in ipairs(CHECKS) do
        row.flag = row.vanilla
        local need = 1
        if type(vanillaNeeds) == "table" then
            local baked = vanillaNeeds[row.code]
            if type(baked) == "number" and baked >= 1 then
                need = baked
            end
        end
        row.need = need
    end
    for _, row in ipairs(SHOPS) do
        row.flags = copyList(row.vanillaFlags)
    end
    local sigBefore = track.flagSignature
    noteSignature()
    local changedState = track.seedState ~= "vanilla"
    track.reducedBoss = false
    track.seedState = "vanilla"
    if changedState or sigBefore ~= track.flagSignature then
        print("La-Mulana autotracker: using vanilla location flags. " .. reason)
    end
end

-- Seed settings from the randomizer settings string (seed_read.lua
-- readRandomizerSettings). Bit positions follow the randomizer's
-- Settings.generateShortString. Applied once per settings string, so a
-- setting changed by hand afterwards is left alone until the seed
-- changes or the pack is loaded again. The applied string is kept on
-- track, because the Lua state cloner gives each closure its own copy
-- of a string upvalue.
local SEED_GLITCH_CODES = { -- DataFromFile.SUPPORTED_GLITCHES order
    "setting_glitch_lamp",
    "setting_glitch_cat_pause",
    "setting_glitch_raindrop",
    "setting_glitch_ice_raindrop",
    "setting_glitch_pot_clip",
    "setting_glitch_object_zip",
    "setting_glitch_screen_mash",
}
local SEED_DAMAGE_BOOSTS = { "Item", "Environment", "Enemy" } -- DataFromFile.POSSIBLE_DBOOSTS

local function seedBit(value, index)
    return math.floor(value / 2 ^ index) % 2 == 1
end

local function applySeedSettings(settings)
    if type(settings) ~= "table" or type(settings.text) ~= "string" then
        return
    end
    -- Reduced Boss Count is booleans2 bit 8 (Settings.generateShortString).
    -- Refresh it even when the rest of the string was already applied, so a
    -- vanilla fallback in between does not leave the grail tablets on the
    -- replacement flags.
    if type(settings.booleans2) == "number" then
        track.reducedBoss = seedBit(settings.booleans2, 8)
    end
    if track.seedSettingsText == settings.text then
        return
    end
    track.seedSettingsText = settings.text
    local changed = {}
    -- Two-stage setting items: stage 0 provides "<code>_off", stage 1 "<code>".
    local function setSetting(code, on)
        local item = Tracker:FindObjectForCode(code .. "_off")
        if item == nil then
            return
        end
        local stage = on and 1 or 0
        if item.CurrentStage ~= stage then
            setStage(item, stage)
            changed[#changed + 1] = code .. (on and "=on" or "=off")
        end
    end
    local b1 = settings.booleans
    local b2 = settings.booleans2
    -- Mode icons. A hand change sticks until the settings string changes,
    -- same as the popup checkboxes. Gate stage 2 is one-way transitions.
    local function setMode(code, stage)
        local item = Tracker:FindObjectForCode(code)
        if item == nil or item.ItemState == nil or item.ItemState.setStateExternal == nil then
            return
        end
        if item.ItemState:getState() ~= stage then
            item.ItemState:setStateExternal(stage)
            changed[#changed + 1] = code .. "=" .. tostring(stage)
        end
    end
    local gateStage = 0
    if seedBit(b1, 24) then
        gateStage = seedBit(b1, 26) and 2 or 1
    end
    setMode("gate_shuffle", gateStage)
    setMode("door_shuffle", seedBit(b1, 20) and 1 or 0)
    setMode("entrance_shuffle", seedBit(b2, 10) and 1 or 0)
    setMode("seal_shuffle", seedBit(b2, 9) and 1 or 0)
    setSetting("setting_alternate_mother", seedBit(b1, 28))
    -- Subweapon-only logic is also forced when no main weapon is left
    -- (Main.isSubweaponOnly), which only Remove Main Weapons (bit 23)
    -- can cause. Leave the setting alone in that case.
    if seedBit(b1, 22) then
        setSetting("setting_subweapon_only", true)
    elseif not seedBit(b1, 23) then
        setSetting("setting_subweapon_only", false)
    end
    -- BossDifficulty ordinal: 0 EASY (no logic file, left alone), 1 MEDIUM, 2 HARD.
    if settings.bossDifficulty == 1 or settings.bossDifficulty == 2 then
        local item = Tracker:FindObjectForCode("setting_boss_easier")
        local stage = settings.bossDifficulty == 2 and 1 or 0
        if item ~= nil and item.CurrentStage ~= stage then
            setStage(item, stage)
            changed[#changed + 1] = "setting_boss_" .. (stage == 1 and "harder" or "easier")
        end
    end
    for i, code in ipairs(SEED_GLITCH_CODES) do
        setSetting(code, seedBit(settings.glitches, i - 1))
    end
    -- Same bit order as DataFromFile.POSSIBLE_DBOOSTS: Item, Environment, Enemy.
    local boostOn = {}
    for i, name in ipairs(SEED_DAMAGE_BOOSTS) do
        boostOn[name] = seedBit(settings.damageBoosts, i - 1)
    end
    setSetting("setting_ice_cape_lava", seedBit(b1, 7))
    setSetting("setting_flare_extinction", seedBit(b1, 6))
    setSetting("setting_fairy_combo", seedBit(b1, 8))
    setSetting("setting_boost_item", boostOn.Item == true)
    setSetting("setting_boost_environment", boostOn.Environment == true)
    setSetting("setting_boost_enemy", boostOn.Enemy == true)
    local reducedBoss = seedBit(b2, 8)
    setSetting("setting_reduced_boss", reducedBoss)
    -- Mirror the checkboxes, and keep the settings that have no checkbox.
    -- The solver reads the checkbox when it is loaded.
    if type(LMR_CONFIG) == "table" then
        local boosts = {}
        for _, name in ipairs(SEED_DAMAGE_BOOSTS) do
            if boostOn[name] then
                boosts[#boosts + 1] = name
            end
        end
        LMR_CONFIG.damage_boosts = boosts
        LMR_CONFIG.automatic_grail_points = seedBit(b1, 0)
        LMR_CONFIG.require_flares_for_extinction = seedBit(b1, 6)
        LMR_CONFIG.require_ice_cape_for_lava = seedBit(b1, 7)
        LMR_CONFIG.require_software_combo_for_key_fairy = seedBit(b1, 8)
        LMR_CONFIG.automatic_hardmode = seedBit(b1, 10)
        LMR_CONFIG.automatic_translations = seedBit(b1, 13)
        LMR_CONFIG.ushumgallu_assist = seedBit(b1, 19)
        LMR_CONFIG.reduced_boss_count = reducedBoss
        LMR_CONFIG.boss_count = reducedBoss and 7 or 8
    end
    if type(LMR) == "table" and type(LMR.invalidate) == "function" then
        LMR.invalidate()
    end
    track.routesStale = true
    local summary = "no tracker setting changed"
    if #changed > 0 then
        summary = "set " .. table.concat(changed, ", ")
    end
    print("La-Mulana autotracker: read randomizer settings " .. settings.text .. ". " .. summary .. ".")
end

local function applySeedResult(result)
    local taken = {}
    local changed = 0
    local needs = type(result.chestNeeds) == "table" and result.chestNeeds or {}
    for _, row in ipairs(CHECKS) do
        local flag = result.chestFlags[row.code]
        if type(flag) == "number" and flag >= 0 and flag < 0x1000 then
            row.flag = flag
            local need = needs[row.code]
            if type(need) ~= "number" or need < 1 then
                need = 1
            end
            row.need = need
            if flag ~= row.vanilla then
                taken[flag] = true
                changed = changed + 1
            end
        else
            row.flag = row.vanilla
            row.need = 1
        end
    end
    for _, row in ipairs(CHECKS) do
        if result.chestFlags[row.code] == nil and row.flag ~= nil and taken[row.flag] then
            row.flag = nil
        end
    end
    local giftsApplied = 0
    local giftFlags = type(result.giftFlags) == "table" and result.giftFlags or {}
    local giftNeeds = type(result.giftNeeds) == "table" and result.giftNeeds or {}
    for _, row in ipairs(CHECKS) do
        local flag = giftFlags[row.code]
        if type(flag) == "number" and flag >= 0 and flag < 0x1000 and not taken[flag] then
            local need = giftNeeds[row.code]
            if type(need) ~= "number" or need < 1 then
                need = 1
            end
            if flag ~= row.flag or need ~= row.need then
                giftsApplied = giftsApplied + 1
            end
            row.flag = flag
            row.need = need
        end
    end
    local shopsApplied = 0
    for _, row in ipairs(SHOPS) do
        local flags = result.shopFlags[row.code]
        if flags == nil then
            row.flags = copyList(row.vanillaFlags)
        else
            local kept = {}
            local seen = {}
            for _, flag in ipairs(flags) do
                if type(flag) == "number" and flag >= 0x20 and flag < 0x1000
                    and not taken[flag] and not seen[flag] then
                    seen[flag] = true
                    kept[#kept + 1] = flag
                end
            end
            row.flags = kept
            shopsApplied = shopsApplied + 1
        end
    end
    local settingsApplied, settingsErr = pcall(function()
        applySeedSettings(result.settings)
    end)
    if not settingsApplied then
        print("La-Mulana autotracker: seed settings were not applied. " .. tostring(settingsErr))
    end
    local sigBefore = track.flagSignature
    noteSignature()
    track.seedState = "ready"
    if sigBefore ~= track.flagSignature then
        local total = 0
        if type(CHEST_POSITIONS) == "table" then
            total = #CHEST_POSITIONS
        end
        print(string.format(
            "La-Mulana autotracker: seed files loaded (%s). %d locations use this seed's flags. %d/%d objects matched. %d shops read. %d NPC gifts use this seed's flags. FileVersion is %s.",
            tostring(result.language),
            changed,
            tonumber(result.chestsMatched) or 0,
            total,
            shopsApplied,
            giftsApplied,
            (type(track.fileVersion) == "string" and track.fileVersion) or "unknown"))
        if result.shopError ~= nil then
            print("La-Mulana autotracker: shop file was not used. " .. tostring(result.shopError))
        end
    end
end

local function tryLoad(reason)
    if io == nil then
        if track.seedState ~= "vanilla" then
            fallbackVanilla("unsafe scripting is off, so the seed files cannot be read")
        end
        return true
    end
    if type(readLaMulanaSeed) ~= "function" or type(CHEST_POSITIONS) ~= "table" then
        if track.seedState ~= "vanilla" then
            fallbackVanilla("the seed reader did not load")
        end
        return true
    end
    -- pcall(readLaMulanaSeed, directory) entered the reader with a nil
    -- parameter. Call it from a closure so the path is not a pcall argument.
    local directory = LAMULANA_GAME_DIRECTORY
    if type(directory) ~= "string" or directory == "" then
        directory = track.gameDirectory
    end
    local ok, result = pcall(function()
        return readLaMulanaSeed(directory)
    end)
    if ok then
        local applied, applyErr = pcall(function()
            applySeedResult(result)
        end)
        if not applied then
            ok = false
            result = applyErr
        end
    end
    if not ok then
        track.loadFailures = track.loadFailures + 1
        if track.loadFailures == 1 or track.loadFailures >= 5 then
            print("La-Mulana autotracker: could not read this seed (" .. reason .. "). " .. tostring(result))
        end
        if track.loadFailures >= 5 then
            if track.seedState ~= "ready" then
                fallbackVanilla("the seed files could not be read")
            end
            return true
        end
        return false
    end
    track.loadFailures = 0
    return true
end

local function readFlag(segment, flag)
    if type(flag) ~= "number" or flag < 0 or flag >= FLAG_BYTES then
        return 0
    end
    return segment:ReadUInt8(track.flagBase + flag)
end

-- Put the section on the save's count. Used when the flag map changes
-- after tracking has already started. On a right-click locked location
-- the count is only lowered, never raised.
local function snapClears(code, memoryClears)
    local section = findObjectForCode(code)
    if section == nil or section.AvailableChestCount == nil then
        return
    end
    local userModified = section.Owner ~= nil and section.Owner.ModifiedByUser == true
    local chestCount = section.ChestCount or 0
    if memoryClears < 0 then
        memoryClears = 0
    end
    if memoryClears > chestCount then
        memoryClears = chestCount
    end
    local target = chestCount - memoryClears
    if not userModified or target < section.AvailableChestCount then
        writeChestCount(section, target)
    end
    sectionClears[code] = memoryClears
end

local reportedLocationFault = false

-- broken is the door state for this row. The ankh icon is not changed.
-- A right-click that unmarks a door this script already marked is put
-- back. A mark made before the byte leaves 0 is left alone.
local function syncSeal(code, broken)
    local item = Tracker:FindObjectForCode(code)
    if item == nil or item.ItemState == nil or item.ItemState.setProperty == nil then
        return
    end
    local state = item.ItemState
    local cleared = state:getProperty("cleared")
    if cleared ~= 0 and cleared ~= 1 then
        cleared = 0
    end
    local memory = 0
    if broken then
        memory = 1
    end
    local function write(value)
        if cleared == value then
            return
        end
        if state:setProperty("cleared", value) then
            track.routesStale = true
        end
        cleared = value
    end
    local accounted = sealApplied[code]
    if accounted == nil then
        if memory == 1 then
            write(1)
        end
        sealApplied[code] = memory
        return
    end
    if memory ~= accounted then
        write(memory)
        sealApplied[code] = memory
        return
    end
    if memory == 1 then
        write(1)
    end
end

-- A flags row is broken only when every byte is nonzero. A mask row
-- is broken when that one bit of the flag byte is set. mask is a
-- power of two. A flag row is broken when the byte has reached need.
-- Omitted need means 1.
local function sealIsBroken(segment, row)
    if row.flags ~= nil then
        for _, flag in ipairs(row.flags) do
            if readFlag(segment, flag) == 0 then
                return false
            end
        end
        return true
    end
    local value = readFlag(segment, row.flag)
    if type(row.mask) == "number" and row.mask > 0 then
        return math.floor(value / row.mask) % 2 == 1
    end
    local need = row.need or 1
    if type(need) ~= "number" or need < 1 then
        need = 1
    end
    return value >= need
end

local tabletApplied = {}

-- collected is the tablet state in memory. Same rules as syncSeal: a change in
-- memory is written, a collected tablet stays marked, and a manual mark made
-- while the flag is 0 is left alone. A reload that drops the flag unmarks it.
-- force clears a mark on the first read when memory says the tablet is still
-- unread. Reduced Boss Count needs that: the old flags were already 1, so the
-- previous session marked tablets the player had not read.
local function syncTablet(code, collected, force)
    local item = Tracker:FindObjectForCode(code)
    if item == nil or item.ItemState == nil or item.ItemState.setProperty == nil then
        return
    end
    local state = item.ItemState
    local active = state:getProperty("active")
    if active ~= 0 and active ~= 1 then
        active = 1
    end
    local memory = 0
    if collected then
        memory = 1
    end
    local function write(value)
        if active == value then
            return
        end
        state:setProperty("active", value)
        active = value
    end
    local accounted = tabletApplied[code]
    if accounted == nil then
        if memory == 1 then
            write(0)
        elseif force then
            write(1)
        end
        tabletApplied[code] = memory
        return
    end
    if memory ~= accounted then
        write(1 - memory)
        tabletApplied[code] = memory
        return
    end
    if memory == 1 then
        write(0)
    end
end

local GUARDIAN_FLAGS = { 0x0f6, 0x0f7, 0x0f8, 0x0f9, 0x0fa, 0x0fb, 0x0fc, 0x0fd }

-- A guardian is defeated when its byte is >= 3, same as BOSSES.
local function allGuardiansDefeated(segment)
    for _, flag in ipairs(GUARDIAN_FLAGS) do
        if readFlag(segment, flag) < 3 then
            return false
        end
    end
    return true
end

-- Mother has two grail points. Before all eight guardians are defeated the
-- tablet follows the Shrine front flag. After that the Shrine front point no
-- longer counts: the tablet is read from the True Shrine flag, so it goes back
-- to uncollected until that one is set.
-- Reduced Boss Count reads reducedFlag. The normal flag is already 1 in that
-- save and does not change when the tablet is read.
-- A ready seed follows the settings checkbox, so a hand change is used on
-- the next pass. Vanilla and a seed that has not loaded yet do not.
local function reducedBossActive()
    if track.seedState ~= "ready" then
        return false
    end
    local item = Tracker:FindObjectForCode("setting_reduced_boss_off")
    if item ~= nil then
        return item.CurrentStage == 1
    end
    return track.reducedBoss == true
end

local function applyGrailTablets(segment)
    local reduced = reducedBossActive()
    local defeated = nil
    for _, row in ipairs(GRAIL_TABLETS) do
        local flag = row.flag
        if reduced and type(row.reducedFlag) == "number" then
            flag = row.reducedFlag
        end
        if row.trueShrineFlag ~= nil then
            if defeated == nil then
                defeated = allGuardiansDefeated(segment)
            end
            if defeated then
                flag = row.trueShrineFlag
            end
        end
        syncTablet(row.code, readFlag(segment, flag) >= 1, reduced)
    end
end

-- Language tablets. See the note at the top of this file. A count of
-- 3, or the learned flag, means every tablet is done. That is either
-- the third scan or the automatic-translations skip.
--
-- On 1.6.6.1 each tablet is marked when its block number is in the
-- list the game keeps of counted language tablets: 333 Sky Fish (Ruin),
-- 353 Birth, 239 Shrine. The item watch copies that list into
-- track.tabletList, and it also runs this pass, so a tablet is marked
-- when the list changes even if no flag byte changes.
--
-- Without that list (another version, or no good read yet) the glow
-- flags are used. A count that the Ruin and Birth flags do not account
-- for is then taken as the Shrine tablet, which does not write a flag
-- when it is scanned on the front field.
local function applyTablets(segment, useSnap)
    local function scanned(flag)
        if readFlag(segment, flag) >= 1 then
            return 1
        end
        return 0
    end
    local count = readFlag(segment, 0x2e5)
    local learned = scanned(0x2ea)
    local all = false
    if learned == 1 or count >= 3 then
        all = true
    end
    local ruin, birth, shrine
    local layout = track.layout
    local list = track.tabletList
    if layout ~= nil and layout.tabletsName ~= nil and type(list) == "table" then
        ruin, birth, shrine = false, false, false
        for _, id in ipairs(list) do
            if id == 333 then
                ruin = true
            elseif id == 353 then
                birth = true
            elseif id == 239 then
                shrine = true
            end
        end
    else
        local ruinGlow = scanned(0x529)
        local birthGlow = scanned(0x531)
        local shrineFlag = scanned(0x4e2)
        local unexplained = count - ruinGlow - birthGlow - shrineFlag
        if unexplained < 0 then
            unexplained = 0
        end
        ruin = ruinGlow == 1
        birth = birthGlow == 1
        shrine = shrineFlag == 1 or unexplained > 0
    end
    local rows = {
        { code = "@Sky Fish Knowledge/Tablet", on = all or ruin },
        { code = "@Birth Knowledge/Tablet", on = all or birth },
        { code = "@Shrine Knowledge/Tablet", on = all or shrine },
    }
    for _, row in ipairs(rows) do
        local clears = 0
        if row.on then
            clears = 1
        end
        if useSnap then
            snapClears(row.code, clears)
        else
            syncClears(row.code, clears)
        end
    end
end

local function applyLocations(segment)
    local useSnap = track.snapLocations
    track.snapLocations = false
    local function one(fn)
        local ok, err = pcall(fn)
        if not ok and not reportedLocationFault then
            reportedLocationFault = true
            print("La-Mulana autotracker: a location update failed. " .. tostring(err))
        end
    end
    for _, row in ipairs(CHECKS) do
        one(function()
            local value = readFlag(segment, row.flag)
            local need = row.need or 1
            if type(need) ~= "number" or need < 1 then
                need = 1
            end
            local clears = 0
            if value >= need then
                clears = 1
            end
            if useSnap then
                snapClears(row.code, clears)
            else
                syncClears(row.code, clears, need > 1 and value > 0 and value < need)
            end
        end)
    end
    one(function()
        applyTablets(segment, useSnap)
    end)
    one(function()
        applyGrailTablets(segment)
    end)
    for _, row in ipairs(SHOPS) do
        one(function()
            local bought = 0
            if type(row.counter) == "number" then
                bought = readFlag(segment, row.counter)
            else
                for _, flag in ipairs(row.flags) do
                    if readFlag(segment, flag) >= 1 then
                        bought = bought + 1
                    end
                end
            end
            if useSnap then
                snapClears(row.code, bought)
            else
                syncClears(row.code, bought)
            end
        end)
    end
    for _, row in ipairs(SEALS) do
        one(function()
            syncSeal(row.code, sealIsBroken(segment, row))
        end)
    end
end

applyLiveLocations = function(allowApply)
    -- allowApply is false on the title screen and while the player is
    -- dead. The seed files are still read. Chest checks wait until the
    -- flag snapshot itself says the save is live.
    if track.gameDirectory == nil then
        noteProcessImage()
    end
    if track.seedState == "pending" and track.needSeedLoad then
        local directory = track.gameDirectory
        if type(directory) ~= "string" or directory == "" then
            directory = LAMULANA_GAME_DIRECTORY
        end
        if type(directory) == "string" and directory ~= "" then
            local done = tryLoad("item watch")
            if done then
                track.needSeedLoad = false
                track.waitStart = nil
            end
        end
    end
    if not allowApply or track.latestSegment == nil or track.seedState == "pending" then
        return
    end
    if track.latestSegment:ReadUInt8(track.flagBase + GAME_STARTED_FLAG) == 0 then
        return
    end
    applyLocations(track.latestSegment)
end

-- Basenames SNI reports. lamulana.exe is the classic game and is not here.
-- LaMulana is the binary inside LaMulana.app, not a .dmg.
local GAME_EXES = {
    ["lamulanawin.exe"] = true,
    ["lamulana.bin.x86"] = true,
    ["lamulananosteammod.bin.x86"] = true,
    ["lamulana.app"] = true,
    ["lamulana"] = true,
}

local function baseName(path)
    local name = path
    for i = #path, 1, -1 do
        local ch = string.sub(path, i, i)
        if ch == "\\" or ch == "/" then
            return string.lower(string.sub(path, i + 1))
        end
    end
    return string.lower(name)
end

local function isGameExe(path)
    if type(path) ~= "string" or path == "" then
        return false
    end
    return GAME_EXES[baseName(path)] == true
end

local function pathSep(directory)
    if type(directory) == "string" and string.find(directory, "/", 1, true)
        and not string.find(directory, "\\", 1, true) then
        return "/"
    end
    return "\\"
end

local function scriptExists(dir)
    if io == nil or type(dir) ~= "string" or dir == "" then
        return false
    end
    local sep = pathSep(dir)
    local script = dir .. sep .. "data" .. sep .. "mapdata" .. sep .. "script.rcd"
    local handle = io.open(script, "rb")
    if handle == nil then
        return false
    end
    handle:close()
    return true
end

local function directoryOf(path)
    if type(path) ~= "string" then
        return nil
    end
    local slash = 0
    for i = 1, #path do
        local ch = string.sub(path, i, i)
        if ch == "\\" or ch == "/" then
            slash = i
        end
    end
    if slash <= 1 then
        return nil
    end
    return string.sub(path, 1, slash - 1)
end

-- The folder next to the binary is the Windows and Steam Linux install.
-- GOG Linux keeps the game in a game subdirectory of the wrapper. A Mac
-- .app reports Contents/MacOS, so the data folder may be beside the bundle
-- or in Contents/Resources. The first folder that has script.rcd wins.
local function installDirectory(path, reported)
    local candidates = {}
    local function add(dir)
        if type(dir) ~= "string" or dir == "" then
            return
        end
        for i = 1, #candidates do
            if candidates[i] == dir then
                return
            end
        end
        candidates[#candidates + 1] = dir
    end
    add(reported)
    if type(reported) == "string" and reported ~= "" then
        add(reported .. pathSep(reported) .. "game")
    end
    if type(path) == "string" then
        local lower = string.lower(path)
        local at = string.find(lower, ".app/contents/", 1, true)
        local sep = "/"
        if at == nil then
            at = string.find(lower, ".app\\contents\\", 1, true)
            sep = "\\"
        end
        if at ~= nil then
            local bundle = string.sub(path, 1, at + 3)
            add(directoryOf(bundle))
            add(bundle .. sep .. "Contents" .. sep .. "Resources")
        end
    end
    for i = 1, #candidates do
        if scriptExists(candidates[i]) then
            return candidates[i]
        end
    end
    return reported
end

-- Global. The item watch is registered before this assignment, and a
-- local declared here would not be visible inside that callback.
missingVersionLine = function()
    if track.imageBase ~= nil and track.imageBase ~= "lamulanawin.exe" then
        return "La-Mulana autotracker: FileVersion was not reported. The Mac and Linux builds do not have a Windows version resource, and memory addresses are only known for Windows 1.0.0.1, 1.3.3.1, 1.5.5.2, 1.6.6.1, and 1.6.6.2. Items and locations are not read."
    end
    return "La-Mulana autotracker: FileVersion was not reported. Items and locations are not read. Known versions are 1.0.0.1, 1.3.3.1, 1.5.5.2, 1.6.6.1, and 1.6.6.2. Run tools/collect_debug/collect_debug.bat and send the debug_output.zip next to it."
end

local function rememberDirectory(dir)
    if type(dir) ~= "string" or dir == "" or dir == track.gameDirectory then
        return
    end
    track.gameDirectory = dir
    LAMULANA_GAME_DIRECTORY = dir
    track.loadFailures = 0
    track.needSeedLoad = true
    print("La-Mulana autotracker: game directory is " .. dir)
end

local function rememberVersion(version)
    local versionText = nil
    if type(version) == "string" then
        versionText = string.match(version, "^%s*(.-)%s*$")
        if versionText == "" then
            versionText = nil
        end
    end
    if versionText == nil then
        if track.reportedMissingVersion then
            return
        end
        track.reportedMissingVersion = true
        track.fileVersion = nil
        LAMULANA_FILE_VERSION = nil
        print(missingVersionLine())
        return
    end
    if versionText == track.fileVersion and track.layout ~= nil then
        return
    end
    if versionText == track.rejectedVersion then
        return
    end
    local layout = LAYOUTS[versionText]
    if layout == nil then
        track.fileVersion = versionText
        LAMULANA_FILE_VERSION = versionText
        track.rejectedVersion = versionText
        print("La-Mulana autotracker: FileVersion is " .. versionText .. ". Memory addresses are known for 1.0.0.1, 1.3.3.1, 1.5.5.2, 1.6.6.1, and 1.6.6.2. Items and locations are not read for this version. Run tools/collect_debug/collect_debug.bat and send the debug_output.zip next to it.")
        return
    end
    -- The flag watch's start address cannot move. A later process with
    -- a different base keeps the watches already registered.
    if track.flagWatchArmed and track.flagBase ~= layout.bytes then
        if not track.reportedLayoutLock then
            track.reportedLayoutLock = true
            print("La-Mulana autotracker: FileVersion is now " .. versionText .. ". The memory watches were already registered for " .. tostring(track.fileVersion) .. ". Reload the pack to read this version.")
        end
        return
    end
    track.reportedMissingVersion = false
    track.rejectedVersion = nil
    track.fileVersion = versionText
    LAMULANA_FILE_VERSION = versionText
    track.layout = layout
    track.flagBase = layout.bytes
    if track.reportedLayout == versionText then
        return
    end
    track.reportedLayout = versionText
    local line = "La-Mulana autotracker: FileVersion is " .. versionText .. ". Item and location addresses use that version."
    if layout.field == nil then
        line = line .. " The map tab is not switched from the current field on this version."
    end
    print(line)
end

noteProcessImage = function()
    if AutoTracker == nil then
        return false
    end
    -- Closure, not pcall(AutoTracker.GetProcessImage, AutoTracker). A
    -- string passed as a pcall argument has arrived nil.
    local ok, info = pcall(function()
        return AutoTracker:GetProcessImage()
    end)
    if not ok or info == nil or not isGameExe(info.FilePath) then
        return false
    end
    track.imageBase = baseName(info.FilePath)
    local dir = info.Directory
    if type(dir) ~= "string" or dir == "" then
        dir = directoryOf(info.FilePath)
    end
    if track.gameDirectory == nil then
        dir = installDirectory(info.FilePath, dir)
    end
    rememberVersion(info.FileVersion)
    rememberDirectory(dir)
    return type(dir) == "string" and dir ~= ""
end

local function onFlagMemory(segment)
    local ok, err = pcall(function()
        track.latestSegment = segment
        if track.gameDirectory == nil then
            noteProcessImage()
        end
        local started = segment:ReadUInt8(track.flagBase + GAME_STARTED_FLAG)
        -- Dead or title. Leave location checks alone until the save is
        -- live. The folder comes from GetProcessImage.
        if started == 0 then
            track.sessionLive = false
            if track.needSeedLoad and track.gameDirectory ~= nil and track.seedState == "pending" then
                local done = tryLoad("title")
                if done then
                    track.needSeedLoad = false
                    track.waitStart = nil
                end
            end
            return
        end

        local becameLive = not track.sessionLive
        track.sessionLive = true
        if becameLive then
            track.needSeedLoad = true
        end
        if track.needSeedLoad then
            if track.gameDirectory == nil then
                if track.waitStart == nil then
                    track.waitStart = nowSeconds()
                end
                local now = nowSeconds()
                if now ~= nil and track.waitStart ~= nil and (now - track.waitStart) >= 8 then
                    fallbackVanilla("the process did not report an exe path. Run tools/collect_debug/collect_debug.bat and send the debug_output.zip next to it")
                    track.needSeedLoad = false
                end
            else
                local done = tryLoad(becameLive and "game start" or "startup")
                if done then
                    track.needSeedLoad = false
                    track.waitStart = nil
                end
            end
        end
        -- Still waiting on the seed files. The next flag change, and the
        -- item watch, try again. Returning false here used to leave this
        -- watch dirty, so the poller read it every tick and stopped
        -- reaching later collects.
        if track.seedState == "pending" then
            return
        end
        applyLocations(segment)
    end)
    if not ok and not reportedFlagFault then
        reportedFlagFault = true
        print("La-Mulana autotracker: a location update failed. " .. tostring(err))
    end
    updateRoutes()
    return true
end

local function onFieldMemory(segment)
    local ok, err = pcall(function()
        local address = track.layout and track.layout.field
        if address == nil then
            return
        end
        local field = segment:ReadUInt8(address)
        -- Game over, title and loading leave a value that is not an area.
        -- Skip it so the tab keeps the last map and the cache stays valid.
        if field ~= CACHE.FIELD and DATA.FIELD_MAPS[field] ~= nil then
            CACHE.FIELD = field
            updateField()
            print("La-Mulana autotracker: the current field is " .. tostring(field))
        end
    end)
    if not ok then
        print("La-Mulana autotracker: the field could not be read. " .. tostring(err))
    end
    return true
end

print("La-Mulana autotracker: the memory layout is chosen from AutoTracker:GetProcessImage() FileVersion. Windows, Linux, and Mac builds are accepted. Memory addresses are known for the Windows versions only.")

registerLocationWatch = function()
    if track.locationWatchArmed then
        return
    end
    local watchOk, watchErr = pcall(function()
        noteProcessImage()
        if track.layout == nil or track.flagBase == nil then
            return
        end
        if not track.flagWatchArmed then
            ScriptHost:AddMemoryWatch("lamulana-flags", track.flagBase, FLAG_BYTES, onFlagMemory, 250)
            track.flagWatchArmed = true
        end
        local field = track.layout.field
        if field ~= nil and not track.fieldWatchArmed then
            ScriptHost:AddMemoryWatch("lamulana-field", field, 1, onFieldMemory, 1000)
            track.fieldWatchArmed = true
        end
    end)
    track.locationWatchArmed = track.flagWatchArmed
    if watchOk and track.locationWatchArmed then
        print("La-Mulana autotracker: location watch is registered.")
    elseif not watchOk and not track.locationWatchFault then
        track.locationWatchFault = true
        print("La-Mulana autotracker: location watch was not registered. " .. tostring(watchErr))
    end
end
