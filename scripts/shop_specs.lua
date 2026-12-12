-- Vanilla shop flag lists from the unrandomized English script_code.dat.
-- block is the dat block. vanilla is that block's fourth short list,
-- including zeros. when_vanilla replaces it only when the live list
-- is still equal to vanilla. Sidro's buckler and Mopiran's fake
-- shield are flag 0 in the dat, so the pack watches the item flag.

SHOP_SPECS = {
    { code = "@Modro's Shop/Items", block = 36, vanilla = { 0x096, 0x000, 0x000 } },
    { code = "@Nebur's Shop/Items", block = 34, vanilla = { 0x000, 0x0e2, 0x0e4 } },
    { code = "@Nebur's Shop/4 Guardian Items", block = 490, vanilla = { 0x2e6, 0x0e2, 0x0e4 } },
    { code = "@Sidro's Shop/Items", block = 35, vanilla = { 0x000, 0x0a5, 0x08a }, when_vanilla = { 0xa8c, 0x0a5, 0x08a } },
    { code = "@Penadvent of Ghost Shop/Items", block = 39, vanilla = { 0x000, 0x0e9, 0x000 } },
    { code = "@Mover Athleland's Shop/Items", block = 244, vanilla = { 0x0f0, 0x000, 0x000 } },
    { code = "@Greedy Charlie's Shop/Items", block = 74, vanilla = { 0x0ba, 0x000, 0x000 } },
    { code = "@Giant Mopiran's Shop/Items", block = 272, vanilla = { 0x000, 0x000, 0x000 }, when_vanilla = { 0xa90 } },
    { code = "@Shalom III's Shop/Items", block = 100, vanilla = { 0x000, 0x000, 0x0e6 } },
    { code = "@Usas VI's Shop/Items", block = 102, vanilla = { 0x0a6, 0x000, 0x000 } },
    { code = "@Kingvalley I's Shop/Items", block = 103, vanilla = { 0x000, 0x000, 0x000 } },
    { code = "@Kingvalley II's Shop/Items", block = 290, vanilla = { 0x0b9, 0x000, 0x000 } },
    { code = "@Gyonin's Shop/Items", block = 132, vanilla = { 0x000, 0x000, 0x000 } },
    { code = "@Gyonin's Shop/Secret Items", block = 133, vanilla = { 0x0a7, 0x0e9, 0x0ee } },
    { code = "@Energetic Belmont's Shop/Items", block = 303, vanilla = { 0x0f3, 0x000, 0x000 } },
    { code = "@Nemesistwo's Shop/Items", block = 470, vanilla = { 0x0ef, 0x000, 0x000 } },
    { code = "@Efspi's Shop/Items", block = 321, vanilla = { 0x0e8, 0x000, 0x000 } },
    { code = "@Combaker's Shop/Items", block = 167, vanilla = { 0x000, 0x000, 0x000 } },
    { code = "@Mud Man Qubert's Shop/Items", block = 337, vanilla = { 0x000, 0x093, 0x000 } },
    -- The flag list is not the purchase record. The exit list stays
    -- 0x1ea, and autotracker.lua counts that byte.
    { code = "@Little Brother's Shop/Items", block = 185, vanilla = { 0x0ac, 0x009, 0x009 } },
    { code = "@Big Brother's Shop/Items", block = 205, vanilla = { 0x09d, 0x000, 0x000 } },
    { code = "@Sturdy Snake's Shop/Items", block = 204, vanilla = { 0x0bd, 0x000, 0x000 } },
    { code = "@Metagear's Shop/Items", block = 187, vanilla = { 0x09b, 0x000, 0x000 } },
    { code = "@Knimare's Shop/Items", block = 220, vanilla = { 0x000, 0x000, 0x000 } },
    { code = "@Draucet's Shop/Items", block = 1008, vanilla = { 0x000, 0x000, 0x000 } },
    -- The randomizer's added start shop is the first block after the stock 1096, so it is
    -- block 1096. Its flag list is all zero until a seed places an item there.
    { code = "@Rando Shop/Items", block = 1096, vanilla = { 0x000, 0x000, 0x000 } },
}
