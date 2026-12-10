-- The friends button (QuickJoinToastButton, the friends online: ChatPlace.lua): just above the chat's channel button,
-- at the top of the chat's column of buttons, rather than where the game's alert column put it (27 above the column,
-- over the text to speech button's unseen room); each time the game lays its alerts out and as it shows. The game's
-- alerts stacked on it follow it. Text to speech on: its button just above the channel button, the friends button
-- above it. Left to the game's alert column when the channel button is out of the chat's column (Leatrix Plus's Hide
-- chat buttons) or when ClassicUI's chat buttons place it (avec).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local column = ChatFrame1ButtonFrame
local channel = ChatFrameChannelButton
local friends = QuickJoinToastButton
local speech, speechButton = TextToSpeechButtonFrame, TextToSpeechButton
local alerts = ChatAlertFrame
check(ChatFrame1.buttonFrame == column and channel:GetParent() == column, "the game's chat column and its channel button")
channel:ClearAllPoints(); channel:SetPoint("TOP", column, "TOP", 0, 0) -- (the game's)
alerts:ClearAllPoints(); alerts:SetPoint("BOTTOMLEFT", column, "TOPLEFT", 0, 27) -- (the game's, ChatAlertFrameMixin:OnLoad)
local prompt = CreateFrame("Frame", "TestVoicePrompt", UIParent); prompt:Hide() -- (an alert the game stacks above)
-- the game's alert column (AlertContainerMixin:UpdateAnchors): each shown alert above the one before, from its foot
local order = { speech, friends, prompt }
function alerts:UpdateAnchors()
  local rel = self
  for _, f in ipairs(order) do
    if f:IsShown() then
      f:ClearAllPoints()
      if rel == self then f:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 0, 0) else f:SetPoint("BOTTOMLEFT", rel, "TOPLEFT", 0, 0) end
      rel = f
    end
  end
end
speech:Show(); speechButton:Hide() -- (text to speech off: its room unseen)
friends:Show()

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
alerts:UpdateAnchors()

local function At(f, rel, y)
  local p, r, rp, x, yy = f:GetPoint(1)
  return #f._points == 1 and p == "BOTTOM" and r == rel and rp == "TOP" and x == 0 and yy == y
end
local function GameColumn(f)
  local _, r = f:GetPoint(1)
  return r == alerts or r == speech
end
local function Name(f) local _, r = f:GetPoint(1) return tostring(r and r.GetName and r:GetName() or r) end

if ns.ClassicChatPlaces and ns.ClassicChatPlaces() then
  out("== ClassicUI's chat buttons on (avec): their column places it")
  check(GameColumn(friends), "the friends button left to the alert column ClassicUI moves (" .. Name(friends) .. ")")
  ns.ClassicChatPlaces = function() return false end
  channel:SetParent(column); channel:ClearAllPoints(); channel:SetPoint("TOP", column, "TOP", 0, 0)
  alerts:ClearAllPoints(); alerts:SetPoint("BOTTOMLEFT", column, "TOPLEFT", 0, 27)
  out("== ClassicUI's chat buttons off: the game's chat column")
  alerts:UpdateAnchors()
end

check(At(friends, channel, 2), "the friends button just above the chat's channel button (" .. Name(friends) .. ")")
local _, sr = speech:GetPoint(1)
check(sr == alerts, "text to speech off: its unseen room left where the game put it")
local cp, cr, crp = channel:GetPoint(1)
check(#channel._points == 1 and cp == "TOP" and cr == column and crp == "TOP", "the channel button left at the top of the column")
local filter = _G.ClaraChatFilterButton
if filter then
  local _, fr = filter:GetPoint(1)
  check(fr ~= friends, "the chat blacklist button still under the channel button (" .. Name(filter) .. ")")
end

out("== the game lays its alerts out again")
alerts:UpdateAnchors()
check(At(friends, channel, 2), "put back just above the channel button")
prompt:Show(); alerts:UpdateAnchors()
local pp, pr, prp = prompt:GetPoint(1)
check(pr == friends and prp == "TOPLEFT", "an alert the game stacks on it follows it, above it")
prompt:Hide(); alerts:UpdateAnchors()

out("== it hides and shows again")
friends:Hide(); alerts:UpdateAnchors()
friends:Show()
check(At(friends, channel, 2), "as it shows: just above the channel button")
alerts:UpdateAnchors()
check(At(friends, channel, 2), "and once the game lays its alerts out")

out("== text to speech on")
speechButton:Show(); alerts:UpdateAnchors()
check(At(speech, channel, 2), "its button just above the channel button (" .. Name(speech) .. ")")
check(At(friends, speech, 0), "the friends button above it (" .. Name(friends) .. ")")
out("   (the friends button first in the game's column)")
order = { friends, speech, prompt }
alerts:UpdateAnchors()
check(At(friends, channel, 2), "the friends button just above the channel button")
local _, sr2, srp2 = speech:GetPoint(1)
check(sr2 == friends and srp2 == "TOPLEFT", "the text to speech button above it, where the game stacks it")
order = { speech, friends, prompt }
speechButton:Hide(); alerts:UpdateAnchors()
check(At(friends, channel, 2), "text to speech off again: the friends button just above the channel button")

out("== the channel button out of the chat's column (Leatrix Plus's Hide chat buttons)")
channel:SetParent(UIParent); alerts:UpdateAnchors()
check(GameColumn(friends), "the friends button left in the game's alert column (" .. Name(friends) .. ")")
channel:SetParent(column); alerts:UpdateAnchors()
check(At(friends, channel, 2), "back in the column: just above the channel button again")

out("== ClassicUI's chat buttons turned on (avec)")
ns.ClassicChatPlaces = function() return true end
ns.ChatPlace.PlaceFriends()
check(GameColumn(friends), "the friends button given back to the game's alert column at once (" .. Name(friends) .. ")")
alerts:UpdateAnchors()
check(GameColumn(friends), "and left there")
ns.ClassicChatPlaces = function() return false end
ns.ChatPlace.PlaceFriends()
check(At(friends, channel, 2), "turned off: just above the channel button again")

local errors = 0
for _ in pairs(M.luaErrors or {}) do errors = errors + 1 end
check(errors == 0, "no Lua error (" .. errors .. ")")
out(string.format("\n%d failure(s)", fails))
return fails
