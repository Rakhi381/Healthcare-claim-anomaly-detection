"""Runs the Hive queries (Q1-Q8) from claims.hql through Spark SQL (HiveQL-compatible) - no Hive install needed.
Prints each result so you can screenshot them."""
import re, os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from pyspark.sql import SparkSession
s = SparkSession.builder.master("local[*]").config("spark.ui.enabled", "false").getOrCreate(); s.sparkContext.setLogLevel("ERROR")
for f, t in [("claims", "claims"), ("ref_procedures", "procedures"), ("ref_diagnoses", "diagnoses")]:
    s.read.csv(f"data/{f}.csv", header=True, inferSchema=True).createOrReplaceTempView(t)
sql = open("hive/claims.hql").read(); sql = sql[sql.index("-- Q1"):sql.index("-- Q9")]
sql = sql.replace("CREATE VIEW IF NOT EXISTS", "CREATE OR REPLACE TEMP VIEW")
for st in [x.strip() for x in re.sub(r"--.*", "", sql).split(";") if x.strip()]:
    print("\n>>>", " ".join(st.split())[:110]); r = s.sql(st)
    if st.upper().startswith("SELECT"): r.show(10, truncate=False)
