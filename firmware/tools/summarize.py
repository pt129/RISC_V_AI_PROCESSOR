"""Recompute paired medians from the archived board run."""
import csv
import math
from pathlib import Path
from statistics import median

with (Path(__file__).resolve().parents[1]/'results/matrix_cycles.csv').open() as f:
    rows = list(csv.DictReader(f))
assert len(rows) == 70
print('| K | Tiles | RV32I cycles | Command + poll | Accelerator path cycles | Median speedup |')
print('|--:|--:|--:|--:|--:|--:|')
for k in (1,2,4,8,16,32,64):
    group = [r for r in rows if int(r['K']) == k]
    assert sorted(int(r['trial']) for r in group) == list(range(1,11))
    n = (k+31)//32
    data = []
    for r in group:
        s,p,t = (int(r[x]) for x in ('sw_cycles','cmd_poll','hw_total'))
        assert int(r['seed']) == 13 and int(r['tiles']) == n
        assert s > 0 and 0 < p <= t and math.isclose(s/t, float(r['speedup']))
        data.append((s,p,t,s/t))
    s,p,t,ratio = map(median, zip(*data))
    print(f'| {k} | {n} | {s:,.0f} | {p:,.0f} | {t:,.0f} | {ratio:.2f}× |')
