-- Vanilla gift commands in script_code.dat.
-- card is the dat block. flag is the 0x0040 write that command uses
-- for the gift in the unrandomized file. A shuffled seed replaces that
-- write with the placed item's flag. Mulbruk and the two Slushfund
-- gifts write a conversation flag here. The item's own flag is set
-- later by picking the item up, so it is not the location clear.

GIFT_SPECS = {
    { code = "@Mekuri Master/Nigoro Maniac", card = 37, flag = 0xf1 },
    { code = "@Xelpud/First Item", card = 364, flag = 0xe3 },
    { code = "@Xelpud/Diary Turn In", card = 371, flag = 0x105 },
    { code = "@Priest Alest/Given Item", card = 249, flag = 0x98 },
    { code = "@Mulbruk/Anubis Item", card = 397, flag = 0x32a },
    { code = "@Sacred Lake of the Sky/Slushfund Item", card = 245, flag = 0x228 },
    { code = "@Sacred Lake of the Sky/Treasure Turn In", card = 247, flag = 0x228 },
}
