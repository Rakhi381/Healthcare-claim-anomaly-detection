#!/usr/bin/env python3
"""Hadoop Streaming MAPPER: emit  provider_id <TAB> claim_amount,1,claim_amount^2"""
import sys, csv
for row in csv.reader(sys.stdin):
    if not row or row[0] == "claim_id":      # skip header
        continue
    try:
        provider, amount = row[2], float(row[10])
    except (IndexError, ValueError):
        continue                              # skip malformed records
    print(f"{provider}\t{amount},1,{amount*amount}")
