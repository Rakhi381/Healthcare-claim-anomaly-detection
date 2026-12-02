"""Cross-platform (Windows/Mac/Linux) simulation of Hadoop Streaming: map -> shuffle/sort -> reduce."""
import subprocess, sys, os
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
os.chdir(root)
mapped = subprocess.run([sys.executable, "mapreduce/mapper.py"], stdin=open("data/claims.csv"), capture_output=True, text=True).stdout
shuffled = "".join(sorted(mapped.splitlines(True), key=lambda l: l.split("\t")[0]))      # the shuffle/sort phase
reduced = subprocess.run([sys.executable, "mapreduce/reducer.py"], input=shuffled, capture_output=True, text=True).stdout
open("output/mr_provider_stats.tsv", "w").write(reduced)
top = sorted(reduced.splitlines(), key=lambda l: -float(l.split("\t")[3]))[:5]
print("Wrote output/mr_provider_stats.tsv\nTop 5 providers by mean claim (provider, count, total, mean, std):"); print("\n".join(top))
