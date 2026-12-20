r"""Smoke-test The Way Home (Pilgrimage.lua) against a stubbed game.

Only night elves can begin it; druids get the Moonglade opening, other classes the Teldrassil one, both with tonight's
real moon filled in. Then, place by place: Moonglade's words (druids), Rut'theran's, the temple's (healers and the
rest get different vigils), the White Lady's letter after standing still in the temple, read aloud on Dialog; the
Oracle Tree's and Aldrassil's letters; moving resets the stillness; and standing still in the Shadowglen moonwell
plays the ending once, with Elune's line in her own voice. The moon phrase matches the real moon of 19 Dec 2026
(full at 01:28 UTC on 24 Dec). Every sound and texture it names is on disk.

  uv run --no-project --with lupa python tests/smoke_pilgrimage.py
"""
import re
from pathlib import Path

import lupa.lua51 as lupa

ROOT = Path(__file__).resolve().parents[1]
STUBS = re.search(r'lua\.execute\(r"""(.*?)"""\)', (ROOT / "tests" / "smoke_emerald.py").read_text(encoding="utf-8"),
                  re.S).group(1)
EXTRA = r"""
chat = {}
DEFAULT_CHAT_FRAME.AddMessage = function(_, m) chat[#chat + 1] = m end
UIParent.GetWidth = function() return 1920 end
UIParent.GetHeight = function() return 1080 end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
sub, zone = "", "Teldrassil"
function GetSubZoneText() return sub end
function GetMinimapZoneText() return sub ~= "" and sub or zone end
function GetZoneText() return zone end
race, class = "NightElf", "DRUID"
function UnitRace() return "Race", race end
function UnitClass() return "Class", class end
mx, my = 0.5, 0.5
C_Map = { GetPlayerMapPosition = function() return { GetXY = function() return mx, my end } end }
local made = CreateFrame
function CreateFrame(...)
  local f = made(...)
  f.RegisterEvent = function() end
  local cfs = f.CreateFontString
  f.CreateFontString = function(...) local fs = cfs(...) fs.GetStringWidth = function() return 200 end return fs end
  return f
end
function said(pat) for _, m in ipairs(chat) do if m:find(pat, 1, true) then return true end end return false end
function heard(pat) for _, p in ipairs(played) do if p.path:find(pat, 1, true) then return p end end end
function arrive(z, s) zone, sub = z, s or "" for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "ZONE_CHANGED") end end end
"""

lua = lupa.LuaRuntime()
lua.execute(STUBS)
lua.execute(EXTRA)
ns = lua.eval("{}")
load = lua.eval("function(code, name, ns) return assert(loadstring(code, '@' .. name))('Shando', ns) end")
for name in ("Lines.lua", "Mine.lua", "HerbLines.lua", "Ambience.lua", "Shando.lua", "PilgrimageText.lua",
             "Pilgrimage.lua"):
    load((ROOT / name).read_text(encoding="utf-8"), name, ns)
G = lua.globals()
run = lua.execute

# every file it names is shipped
src = (ROOT / "Pilgrimage.lua").read_text(encoding="utf-8")
for f in ("elune_letter.mp3", "elune_home.mp3", "glow.tga"):
    assert (ROOT / "pilgrimage" / f).exists(), f
assert '"glow"' in src

# the real moon: 19 Dec 2026, 22:00 UTC, was filling towards full on 24 Dec
phrase = ns.MoonPhrase(1797717600)
assert "filling" in phrase and "in 4 nights" in phrase, phrase   # full at 01:28 UTC on 24 Dec (USNO)
assert "full tonight" in ns.MoonPhrase(1798149600), ns.MoonPhrase(1798149600)   # 24 Dec 2026, 22:00 UTC

# not a night elf: a kind word, nothing begun
run("race = 'Human'")
run("SlashCmdList.SHANDO('pilgrimage')")
assert G.ShandoPilgrimage is None and G.said("night elf's pilgrimage")
run("race = 'NightElf'")

# a warrior's opening ends in Teldrassil; a druid's in Moonglade; both with the moon, never the placeholder
run("class = 'WARRIOR' SlashCmdList.SHANDO('pilgrimage')")
assert G.said("come home to Teldrassil") and not G.said("%MOON%")
run("chat = {} class = 'DRUID' SlashCmdList.SHANDO('pilgrimage')")
assert G.ShandoPilgrimage.begun and G.said("come home to Moonglade") and not G.said("%MOON%")
assert G.said("She's") and G.said("The Way Home")

# Moonglade (druids), then Rut'theran's words, each once
run("for i = 1, 3000 do tick() end")            # let the opening finish writing
run("arrive('Moonglade') advance(now + 9)")
assert G.said("Moonglade. The air changes first")
run("for i = 1, 3000 do tick() end")
run("chat = {} arrive('Teldrassil', \"Rut'theran Village\") advance(now + 13)")
assert G.said("Rut'theran. The roots of Teldrassil")
run("chat = {} arrive('Teldrassil', \"Rut'theran Village\") advance(now + 13)")
assert not G.said("Rut'theran. The roots"), "once only"

# the temple: a druid is a healer, so the mana vigil
run("chat = {} arrive('Darnassus', 'Temple of the Moon') advance(now + 13)")
assert G.said("stand in the water with full mana")
# moving resets the stillness; then 20 s still brings the White Lady's letter, read aloud
run("advance(now + 10) speed = 7 advance(now + 1) speed = 0 advance(now + 12)")
assert not G.heard("elune_letter"), "moving reset the vigil"
run("advance(now + 10)")
p = G.heard("elune_letter.mp3")
assert p and p.channel == "Dialog", "her letter, in her voice"
assert G.said("A letter from The White Lady") and G.said("Tester,") and not G.said("%NAME%")

# the Oracle Glade and Aldrassil letters, 40 s after arriving
run("for i = 1, 4000 do tick() end")
run("chat = {} arrive('Teldrassil', 'The Oracle Glade') advance(now + 41)")
assert G.said("A letter from The Oracle Tree")
run("for i = 1, 4000 do tick() end")
run("chat = {} arrive('Teldrassil', 'Shadowglen') advance(now + 13)")
assert G.said("Shadowglen. The light is softer")
run("arrive('Teldrassil', 'Aldrassil') advance(now + 41)")
assert G.said("A letter from Aldrassil")

# the Shadowglen moonwell: stand still and the ending comes once, Elune's line in her voice
run("for i = 1, 4000 do tick() end")
run("arrive('Teldrassil', 'Shadowglen') mx, my = 0.6, 0.33 advance(now + 21)")
assert G.ShandoPilgrimage.done
run("advance(now + 21)")
p = G.heard("elune_home.mp3")
assert p and p.channel == "Dialog" and G.said("Home is not somewhere you return to")
n = sum(1 for p in G.played.values() if "elune_home" in p.path)
run("advance(now + 60)")
assert sum(1 for p in G.played.values() if "elune_home" in p.path) == n, "the ending plays once"
run("SlashCmdList.SHANDO('pilgrimage ending') advance(now + 21)")
assert sum(1 for p in G.played.values() if "elune_home" in p.path) == n + 1, "and replays on request"

# a non-healer's temple asks only for stillness
run("ShandoPilgrimage = nil class = 'ROGUE' SlashCmdList.SHANDO('pilgrimage') for i = 1, 3000 do tick() end")
run("chat = {} arrive('Darnassus', 'Temple of the Moon') advance(now + 13)")
assert G.said("stand in the water, and stay") and not G.said("full mana")
print("smoke_pilgrimage: ok")
