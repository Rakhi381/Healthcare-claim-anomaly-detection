#!/bin/bash
# Run on a real Hadoop cluster / single-node pseudo-distributed setup
hdfs dfs -mkdir -p /user/$USER/claims/input
hdfs dfs -put -f data/claims.csv /user/$USER/claims/input/
hdfs dfs -rm -r -f /user/$USER/claims/mr_out
hadoop jar $HADOOP_HOME/share/hadoop/tools/lib/hadoop-streaming-*.jar \
  -files mapreduce/mapper.py,mapreduce/reducer.py \
  -mapper "python3 mapper.py" -reducer "python3 reducer.py" \
  -input /user/$USER/claims/input/claims.csv -output /user/$USER/claims/mr_out
hdfs dfs -cat /user/$USER/claims/mr_out/part-* | head
