#!/usr/bin/env python3
"""Hadoop Streaming REDUCER: input is sorted by key. Output per provider:
provider_id, claim_count, total_amount, mean, std"""
import sys, math
def emit(k, n, s, ss):
    mean = s / n; var = max(ss / n - mean * mean, 0)
    print(f"{k}\t{n}\t{s:.2f}\t{mean:.2f}\t{math.sqrt(var):.2f}")
cur, n, s, ss = None, 0, 0.0, 0.0
for line in sys.stdin:
    k, v = line.rstrip("\n").split("\t")
    a, c, a2 = v.split(",")
    if k != cur:
        if cur is not None: emit(cur, n, s, ss)
        cur, n, s, ss = k, 0, 0.0, 0.0
    n += int(c); s += float(a); ss += float(a2)
if cur is not None: emit(cur, n, s, ss)
