r"""Builds docs/botany.html, the clickable tree of life for the sound page, from the addon's own data.

The tree comes from PARENT and TAXON in Herbs.lua, the herb lines from ns.HERBS (HerbLines.lua) and the botany lines
from ns.LINES["botany:<taxon>"] (Lines.lua). Click a herb and you hear its first line, then one botany line from a
step up its branch; click a group and you hear one of its lines. To keep the page light, each herb ships its first
line and each group SAMPLES of its lines, sensory ones (look, hold, touch, smell...) first; the MP3s are copied into
docs/audio/botany/.

    uv run --no-project --with lupa python tools/botany_page.py
"""
import html
import json
import re
import shutil
from pathlib import Path

from lupa import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
OUT_AUDIO = ROOT / "docs" / "audio" / "botany"
SAMPLES = 4
# The lines the README quotes for Peacebloom's branch are always on the page, so the two agree.
ALWAYS = {"botany_daisy1_1", "botany_eudicots_2", "botany_angiosperms_9", "botany_landplants_3"}
SENSE = re.compile(r"\b(look|hold|turn|touch|feel|smell|watch|count|cut|split|pull|crack|see|scent|soft|bright|"
                   r"glow|light|colour|white|green|yellow|red|blue)\w*", re.I)
NAME = {"landplants": "Land plants", "mosses": "Mosses", "vascular": "Vascular plants", "seedplants": "Seed plants",
        "angiosperms": "Flowering plants", "monocots": "Monocots", "eudicots": "Eudicots", "grasses": "Grass family",
        "lilies": "Lily family", "amaryllis": "Amaryllis family", "lotus": "Lotus family", "rose": "Rose family",
        "daisy": "Daisy family", "mint": "Mint family", "ginseng": "Ginseng family", "fungi": "Fungi",
        "mushrooms": "Mushrooms", "lichens": "Lichens", "kelp": "Kelp (brown algae, not a plant)"}
ORDER = {"landplants": ["mosses", "vascular"], "vascular": ["seedplants"], "seedplants": ["angiosperms"],
         "angiosperms": ["monocots", "eudicots"], "monocots": ["grasses", "lilies", "amaryllis"],
         "eudicots": ["daisy", "rose", "mint", "ginseng", "lotus"], "fungi": ["mushrooms", "lichens"]}
ROOTS = ["landplants", "fungi", "kelp"]


def lua_table(src, name):
    """{key: value} for a flat Lua table of string values, `local NAME = {...}`."""
    body = re.sub(r"--[^\n]*", "", re.search(r"local " + name + r" = \{(.*?)\n\}", src, re.S).group(1))
    return {a or b: v for a, b, v in re.findall(r'(?:\["([^"]+)"\]|(\w+))\s*=\s*"(\w+)"', body)}


def load_lines():
    """(herb lines, botany lines) as {name: [(key, text), ...]} from the addon's Lua."""
    lua = LuaRuntime()
    run = lua.eval("function(src, ns) load(src)('Shando', ns) return ns end")
    ns = lua.table()
    for f in ("Lines.lua", "HerbLines.lua"):
        run((ROOT / f).read_text(encoding="utf-8"), ns)
    def plain(t):
        return [(t[i][1], t[i][2]) for i in range(1, len(t) + 1)]
    herbs = {str(k): plain(v) for k, v in ns.HERBS.items()}
    botany = {str(k)[7:]: plain(v) for k, v in ns.LINES.items() if str(k).startswith("botany:")}
    return herbs, botany


def pick(lines):
    """SAMPLES lines, the most sensory first, keeping their order otherwise."""
    ranked = sorted(lines, key=lambda kt: (kt[0] not in ALWAYS, -len(SENSE.findall(kt[1]))))
    keep = {k for k, _ in ranked[:SAMPLES]}
    return [kt for kt in lines if kt[0] in keep]


def main():
    herbs_src = (ROOT / "Herbs.lua").read_text(encoding="utf-8")
    parent, taxon = lua_table(herbs_src, "PARENT"), lua_table(herbs_src, "TAXON")
    herb_lines, botany = load_lines()
    OUT_AUDIO.mkdir(parents=True, exist_ok=True)
    data = {"herbs": {}, "taxa": {}}
    for t in NAME:
        lines = pick(botany[t])
        for k, _ in lines:
            shutil.copyfile(ROOT / "sounds" / f"{k}.mp3", OUT_AUDIO / f"{k}.mp3")
        chain, p = [], t
        while p:
            chain.append(p)
            p = parent.get(p)
        data["taxa"][t] = {"name": NAME[t], "lines": lines, "all": len(botany[t]), "up": chain}
    for h, t in taxon.items():
        own = herb_lines.get(h)
        if not own:
            continue
        k, text = own[0]
        shutil.copyfile(ROOT / "sounds" / "herbs" / f"{k}.mp3", OUT_AUDIO / f"{k}.mp3")
        data["herbs"][h] = {"taxon": t, "line": [k, text]}
    rows = []

    def walk(t, depth):
        hs = sorted(h for h, d in data["herbs"].items() if d["taxon"] == t)
        chips = "".join(f'<button class="herb" data-herb="{html.escape(h)}">{html.escape(h)}</button>' for h in hs)
        rows.append(f'<li style="--d:{depth}"><button class="taxon" data-taxon="{t}">{NAME[t]}</button>'
                    f'<span class="n">{data["taxa"][t]["all"]} lines</span><span class="herbs">{chips}</span></li>')
        for c in ORDER.get(t, []):
            walk(c, depth + 1)
    for r in ROOTS:
        walk(r, 0)
    page = TEMPLATE.replace("%ROWS%", "\n".join(rows)).replace("%DATA%", json.dumps(data, ensure_ascii=False))
    (ROOT / "docs" / "botany.html").write_text(page, encoding="utf-8")
    print(f"docs/botany.html: {len(data['herbs'])} herbs, {len(data['taxa'])} groups, "
          f"{len(list(OUT_AUDIO.glob('*.mp3')))} clips")


TEMPLATE = r"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Shan'do: the tree of life, as she teaches it</title>
<meta name="description" content="Click any herb from World of Warcraft: Forever and hear Shan'do's line for it, then a real botany lesson from its branch of the tree of life.">
<link rel="icon" href="icon.png">
<style>
:root { --bg:#0d0a1c; --bg2:#1c1636; --fg:#dfe3ff; --accent:#b8c8ff; --muted:#8f8fb8; --gold:#eec86e; --line:#60609a; }
:root.light { --bg:#f6f3ea; --bg2:#ebe4d2; --fg:#24203a; --accent:#3d4f9c; --muted:#6c6884; --gold:#a2700c; --line:#b6aecb; }
* { box-sizing:border-box; }
body { margin:0; background:linear-gradient(var(--bg), var(--bg2)) fixed; color:var(--fg); font:16px/1.6 Georgia, serif; }
main { max-width:980px; margin:0 auto; padding:24px 16px 80px; }
h1 { font-weight:500; font-size:2.2rem; color:var(--accent); margin:8px 0 4px; }
.lead { color:var(--muted); font-style:italic; margin:0 0 20px; }
#mode { position:fixed; top:12px; right:12px; background:none; color:var(--fg); border:1px solid var(--line); border-radius:16px; padding:4px 12px; cursor:pointer; font:inherit; }
ul { list-style:none; margin:0; padding:0; }
li { position:relative; padding:6px 0 6px calc(var(--d) * 34px + 22px); border-left:0; }
li::before { content:""; position:absolute; left:calc(var(--d) * 34px + 6px); top:18px; width:9px; height:9px; border-radius:50%; background:var(--accent); }
li.path::before { background:var(--gold); }
.taxon { background:none; border:0; color:var(--fg); font:inherit; font-size:1.2rem; cursor:pointer; padding:0; }
.taxon:hover, .taxon:focus { color:var(--gold); }
li.path .taxon { color:var(--gold); }
.n { color:var(--muted); font-size:.8rem; margin:0 12px 0 8px; }
.herbs { display:inline-flex; flex-wrap:wrap; gap:6px; vertical-align:middle; }
.herb { font:italic .92rem Georgia, serif; color:var(--fg); background:color-mix(in srgb, var(--accent) 12%, transparent); border:1px solid color-mix(in srgb, var(--accent) 30%, transparent); border-radius:14px; padding:2px 10px; cursor:pointer; }
.herb:hover, .herb:focus, .herb.on { border-color:var(--gold); color:var(--gold); }
#say { position:sticky; top:0; z-index:2; min-height:108px; margin:0 0 18px; padding:14px 18px; border-radius:12px; background:color-mix(in srgb, var(--bg2) 92%, transparent); border:1px solid color-mix(in srgb, var(--accent) 25%, transparent); backdrop-filter:blur(4px); }
#say .who { color:var(--gold); font-size:.85rem; letter-spacing:.04em; }
#say .what { font-style:italic; font-size:1.08rem; }
#say .what + .who { margin-top:8px; }
.note { color:var(--muted); font-size:.85rem; margin-top:28px; }
a { color:var(--accent); }
</style></head>
<body><button id="mode" type="button">Light</button>
<main>
<h1>The tree of life, as Shan'do teaches it</h1>
<p class="lead">Click any herb to hear her line for it, then one lesson from further up its branch. Click a group's name to hear one of its own lessons.</p>
<div id="say" aria-live="polite"><div class="who">Choose a herb</div><div class="what">Peacebloom is a good place to start: daisy family, about halfway down.</div></div>
<ul>
%ROWS%
</ul>
<p class="note">Every herb sits in the narrowest real group its look or name supports; the herbs are fictional, so each place is a resemblance, not a claim about Azeroth. In game, a group's lessons open as you gather within it: the herb's own family at once, the next group up at 10 gathers, the wider ones at 30. This page carries four of each group's lessons; the addon has 320. <a href="./">Back to the sound page</a> · <a href="https://github.com/rainbowpusheenthe3rd/shando">Shan'do on GitHub</a></p>
</main>
<script>
const D = %DATA%;
const say = document.getElementById("say");
let audio = null, queue = [];
function show(parts) { say.innerHTML = parts.map(([who, what]) => `<div class="who">${who}</div><div class="what">${what}</div>`).join(""); }
function play(list) {
  if (audio) { audio.pause(); audio.onended = null; }
  queue = list.slice();
  const next = () => {
    const item = queue.shift(); if (!item) return;
    audio = new Audio("audio/botany/" + item.key + ".mp3");
    audio.onended = () => setTimeout(next, 900);
    audio.play();
  };
  next();
}
function any(a) { return a[Math.floor(Math.random() * a.length)]; }
function mark(t) {
  document.querySelectorAll("li").forEach(li => li.classList.remove("path"));
  if (!t) return;
  for (const s of D.taxa[t].up) document.querySelector(`[data-taxon="${s}"]`).parentElement.classList.add("path");
}
document.querySelectorAll(".herb").forEach(b => b.onclick = () => {
  document.querySelectorAll(".herb.on").forEach(x => x.classList.remove("on")); b.classList.add("on");
  const h = D.herbs[b.dataset.herb], up = D.taxa[h.taxon].up;
  const step = any(up), [key, text] = any(D.taxa[step].lines);
  mark(h.taxon);
  show([[b.dataset.herb, h.line[1]], [D.taxa[step].name, text]]);
  play([{ key: h.line[0] }, { key }]);
});
document.querySelectorAll(".taxon").forEach(b => b.onclick = () => {
  const t = b.dataset.taxon, [key, text] = any(D.taxa[t].lines);
  mark(t); show([[D.taxa[t].name, text]]); play([{ key }]);
});
const root = document.documentElement, mode = document.getElementById("mode");
function setMode(light) { root.classList.toggle("light", light); mode.textContent = light ? "Dark" : "Light"; localStorage.setItem("shandoLight", light ? "1" : ""); }
mode.onclick = () => setMode(!root.classList.contains("light"));
setMode(localStorage.getItem("shandoLight") === "1");
</script>
</body></html>
"""

if __name__ == "__main__":
    main()
