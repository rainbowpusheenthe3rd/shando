r"""Write LinesOrc.lua from lines_orc.tsv: the Ancestor's lines, Shan'do's orc counterpart (12 Dec 2026).

lines_orc.tsv holds one line a row: key, kind, text (the same columns as lines.tsv). Each key's voice, once
recorded, is sounds\<key>.mp3, beside Shan'do's own; a line with no recording yet shows its subtitle only.

  uv run --no-project python tools/lines_orc.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def lua(s):
    """A Lua string literal for s."""
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    kinds = {}
    for row in (ROOT / "lines_orc.tsv").read_text(encoding="utf-8").splitlines():
        if row.strip():
            k, kind, text = row.split("\t")
            kinds.setdefault(kind, []).append((k, text))
    out = ["-- Written by tools/lines_orc.py from lines_orc.tsv; edit that, not this.", "local _, ns = ...",
           "ns.LINES_ORC = {"]
    for kind, rows in kinds.items():
        out.append(f"    [{lua(kind)}] = {{")
        out += [f"        {{ {lua(k)}, {lua(t)} }}," for k, t in rows]
        out.append("    },")
    out.append("}")
    (ROOT / "LinesOrc.lua").write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print(f"{sum(len(r) for r in kinds.values())} lines in {len(kinds)} kinds")


if __name__ == "__main__":
    main()
