-- The sync's heavy work (Modules/Sync/Sync.lua): a hello's comparison of every entry done a few milliseconds a frame
-- (S.SLICE), in turn, not all at once; its result the same. And the game's own compression (C_EncodingUtil) used when
-- it gives LibDeflate's format (checked once on a sample), LibDeflate's otherwise: either side reads the other's.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
GetNormalizedRealmName = function() return "Forever" end
-- (the game's compression: here LibDeflate's own, counted)
local native = 0
C_EncodingUtil = { CompressString = function(s) native = native + 1 return LibStub("LibDeflate"):CompressDeflate(s) end,
  DecompressString = function(s) return LibStub("LibDeflate"):DecompressDeflate(s) end }
local chars = {}
for i = 1, 400 do chars[("Alt%03d Moon-Forever"):format(i)] = { n = "Alt" .. i, s = "Moon", r = "Forever", c = "MAGE", l = 20, m = i, a = "acc1", at = 300 + i } end
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } }, chars = chars }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = {} }
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
for _ = 1, 200 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local Sy = ns.Sync
if not (Sy and Sy.Job) then out("(no sync in this version)"); out(""); out("0 failure(s)"); return 0 end

out("== a job past its time: on in the frames after, its result the same")
local whole = Sy.Digests()
local clock = 0
debugprofilestop = function() clock = clock + 0.1 return clock end -- (each look at the clock: 0.1 ms)
local got
Sy.Job(function() got = Sy.Digests() end)
check(got == nil and Sy.Jobs() == 1, "not done at once: it waits for the next frame (" .. Sy.Jobs() .. ")")
local frames = 0
while Sy.Jobs() > 0 and frames < 500 do M.Frame(0.02); frames = frames + 1 end
check(got ~= nil and frames > 1, "done over " .. frames .. " frames")
local same = got ~= nil
for kind, digest in pairs(whole) do
  for b = 1, #digest do if not (got and got[kind] and got[kind][b] == digest[b]) then same = false end end
end
check(same, "the same comparison as all at once")
out("== in turn: the second after the first")
local order = {}
Sy.Job(function() Sy.Digests(); order[#order + 1] = 1 end)
Sy.Job(function() order[#order + 1] = 2 end)
while Sy.Jobs() > 0 and frames < 2000 do M.Frame(0.02); frames = frames + 1 end
check(order[1] == 1 and order[2] == 2, "one after the other")
out("== a short one: done at once")
debugprofilestop = function() return 0 end
local now
Sy.Job(function() now = true end)
check(now == true and Sy.Jobs() == 0, "done at once")
out("== an error in a job: told, the next ones go on")
local told
local oldHandler = geterrorhandler
geterrorhandler = function() return function(e) told = e end end
Sy.Job(function() error("boom") end)
Sy.Job(function() now = "after" end)
geterrorhandler = oldHandler
check(told and tostring(told):find("boom", 1, true) and now == "after", "told, then the next: " .. tostring(told))

out("== the game's compression: its format checked, then used")
check(Sy.NativeZip() == true, "its format the same as LibDeflate's: used")
local before = native
Sy.CanZip = function() return true end
Sy.Send({ t = "B", k = "g", e = { { "x", 1, { big = ("stock "):rep(200) } } } }, "Ana Nord")
check(native > before, "a message compressed by the game's own (" .. (native - before) .. " time(s))")
out("")
out(fails .. " failure(s)")
return fails
