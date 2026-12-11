#!/usr/bin/env python3
"""Exporte des cas de test (entrees + traits attendus) pour comparer avec le code Monkey C."""
import json, sys
from compose import compose_time, compose_row, Settings, ROW_TOP, ROW_BOT, PALETTES, WHITE

def flat_to_strokes(d):
    out, i = [], 0
    while i < len(d):
        n = d[i]; out.append(d[i + 1:i + 1 + 3 * n]); i += 1 + 3 * n
    return out

cases = []
S = 416
times = ["10:42", "7:30", "16:05", "23:58", "0:00", "12:34", "19:07", "8:46", "21:59", "11:11"]
k = 0
for irr in (0, 1, 2):
    for size in (0, 1, 2):
        for pal in (0, 3):
            for aod in (False, True):
                t = times[k % len(times)]; k += 1
                st = Settings(); st.irregularity = irr; st.size = size; st.palette = pal
                seed = 1000 + 37 * k
                minute_key = 600 + k
                has_rows = (k % 3 != 0)
                out, H = compose_time(S, t, seed, st, aod, minute_key, has_rows)
                cases.append({"kind": "time", "text": t, "codes": [ord(c) for c in t], "seed": seed,
                              "irr": irr, "size": size, "pal": pal, "aod": aod, "minuteKey": minute_key,
                              "hasRows": has_rows, "items": [[c, d] for c, d in out]})
rows = [([(0, "7087"), (4, "16d")], ROW_TOP, 10), ([(1, "1649"), (2, "62")], ROW_BOT, 30),
        ([(13, "--d")], ROW_TOP, 10), ([(0, "12951")], ROW_TOP, 10), ([(2, "--"), (1, "--")], ROW_BOT, 30),
        ([(3, "-5d"), (6, "3d")], ROW_TOP, 10)]
for irr in (0, 1, 2):
    for j, (items, y, slot0) in enumerate(rows):
        st = Settings(); st.irregularity = irr; st.palette = j % 5
        seed = 5000 + 101 * j + irr
        out = compose_row(S, seed, items, y, slot0, st)
        cases.append({"kind": "row", "seed": seed, "irr": irr, "pal": st.palette, "rowY": y, "slot0": slot0,
                      "icons": [ic for ic, _ in items], "texts": [[ord(c) for c in t] for _, t in items],
                      "accent": PALETTES[st.palette][1],
                      "items": [[c, d] for c, d in out]})
json.dump(cases, open(sys.argv[1], "w"))
print(len(cases), "cas exportes")
