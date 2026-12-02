#!/bin/bash
# Simulates Hadoop Streaming locally: map -> sort (shuffle) -> reduce
cd "$(dirname "$0")/.."
cat data/claims.csv | python3 mapreduce/mapper.py | sort -k1,1 | python3 mapreduce/reducer.py > output/mr_provider_stats.tsv
echo "Wrote output/mr_provider_stats.tsv"; sort -t$'\t' -k4,4nr output/mr_provider_stats.tsv | head -5
