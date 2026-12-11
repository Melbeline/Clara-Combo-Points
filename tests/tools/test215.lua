-- Mail recipients kept by an earlier version under a first name alone ("bob"): at the login each is moved to the
-- character's whole name when one is known, else let go, the items given to it (their "who") freed, the player's
-- arrangement of the names kept for the others; in every edition (Light has no sync: nothing stamped for one), no
-- error, the rest of the move done (the account's own characters, the GUIDs, the order)
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ClaraMailDB = {
  recipients = { ["bob"] = { name = "Bob", last = 10, cats = {} }, ["lia moon"] = { name = "Lia Moon", last = 20, cats = {} } },
  categories = { { id = "c1", name = "Cuir" } },
  items = { [2589] = { cat = "c1", who = "bob" }, [2592] = { cat = "c1", who = "lia moon" } },
  own = { ["zed"] = true, ["lia moon"] = true },
  guids = { ["Player-1-0000AAAA"] = "zed" },
  order = { "bob", "lia moon" }, orderAt = 1, -- (an arrangement of this version: its time saved)
}
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints")
M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
local errorsBefore = 0
for _ in pairs(M.luaErrors or {}) do errorsBefore = errorsBefore + 1 end
M.Settle()
local errors = 0
for _ in pairs(M.luaErrors or {}) do errors = errors + 1 end
local db = ClaraMailDB
check(errors == errorsBefore, "no error as the names are moved (" .. (errors - errorsBefore) .. ")")
check(db.recipients["bob"] == nil, "\"bob\" (no whole name known): let go")
check(db.items[2589] and db.items[2589].who == nil, "the item given to him: freed")
check(db.recipients["lia moon"] ~= nil and db.items[2592].who == "lia moon", "Lia Moon (a whole name): kept, her item too")
check(db.own["zed"] == nil and db.own["lia moon"] == true, "the account's characters: the first name alone gone")
check(db.guids["Player-1-0000AAAA"] == nil, "a GUID to a first name alone: gone")
check(#db.order == 1 and db.order[1] == "lia moon", "the arrangement: Lia Moon alone (" .. table.concat(db.order, ",") .. ")")
out(string.format("\n%d failure(s)", fails))
return fails
