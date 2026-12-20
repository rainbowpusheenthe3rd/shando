r"""Line stats (Stats.lua, ns.LineStats): counts per kind in each window, the filter, and the sort.

    uv run --no-project --with lupa python tests/smoke_stats.py
"""
from pathlib import Path

import os
import lupa.lua51 as lua51

ADDON = Path(__file__).resolve().parent.parent
NOW = 1800000000

lua = lua51.LuaRuntime()
lua.execute(f"time = function() return {NOW} end")
ns = lua.eval("{ LINES = { water = { {'water1','a'}, {'water2','b'} }, rest = { {'rest1','c'}, {'rest2','d'}, {'rest3','e'} } },"
              " HERBS = { Peacebloom = { {'peacebloom','p'} } } }")
lua.execute(f"""
ShandoHeard = {{ water1 = {{ 5, 0, 0 }}, water2 = {{ 4, 0, 0 }}, rest1 = {{ 1, 0, 0 }} }}
ShandoHeardLog = {{ "water1 {NOW - 3600}", "rest1 {NOW - 8 * 86400}", "water2 {NOW - 60}", "water1 {NOW - 30}" }}
""")
ns.Count = lua.eval("function(k) return k == 'water1' and 2 or 0 end")
ns.Repeats = lua.eval("function() return { rest1 = 1 } end")
lua.eval("function(src, ns) return assert(loadstring(src))('Shando', ns) end")(
    (ADDON / "Stats.lua").read_text(encoding="utf-8"), ns)


def rows(window, flt=None):
    out = ns.LineStats(window, flt, NOW)[0]
    return [(r.name, r.lines, r.heard, r.plays, r.most, r.least) for r in out.values()]


assert rows(1) == [("water", 2, 2, 9, 5, 4), ("rest", 3, 1, 1, 1, 0), ("herb: Peacebloom", 1, 0, 0, 0, 0)], rows(1)
assert rows(2) == [("water", 2, 2, 3, 2, 1), ("herb: Peacebloom", 1, 0, 0, 0, 0), ("rest", 3, 0, 0, 0, 0)], rows(2)
assert rows(3)[0] == ("water", 2, 1, 2, 2, 0), rows(3)
assert rows(4)[0] == ("rest", 3, 1, 1, 1, 0), rows(4)
assert rows(1, "PEACE") == [("herb: Peacebloom", 1, 0, 0, 0, 0)]
print("ok: windows, filter and sort")

# The real lines and, when it's there, Chalice's real save: the most repeated kinds, lifetime.
real = lua51.LuaRuntime()
real.execute(f"time = function() return os.time() end")
rns = real.eval("{}")
load = real.eval("function(src, ns) return assert(loadstring(src))('Shando', ns) end")
for f in ("Lines.lua", "HerbLines.lua", "Stats.lua"):
    load((ADDON / f).read_text(encoding="utf-8"), rns)
rns.Count = real.eval("function() return 0 end")
rns.Repeats = real.eval("function() return {} end")
# A real character's saved Shando.lua, if you point SHANDO_SAVE at one; skipped otherwise.
save = Path(os.environ["SHANDO_SAVE"]) if os.environ.get("SHANDO_SAVE") else None
if save:
    real.execute(save.read_text(encoding="utf-8"))
    for r in list(rns.LineStats(1, None)[0].values())[:12]:
        print(f"{r.name:28} lines {r.lines:3}  heard {r.heard:3}  plays {r.plays:4}  most {r.most:2}  fewest {r.least:2}")
