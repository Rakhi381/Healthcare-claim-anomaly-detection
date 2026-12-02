-- ============ Unit 5: Querying Big Data with Hive ============
-- Load data into HDFS first:
--   hdfs dfs -mkdir -p /user/$USER/claims/{claims,procedures,diagnoses}
--   hdfs dfs -put data/claims.csv         /user/$USER/claims/claims/
--   hdfs dfs -put data/ref_procedures.csv /user/$USER/claims/procedures/
--   hdfs dfs -put data/ref_diagnoses.csv  /user/$USER/claims/diagnoses/

CREATE DATABASE IF NOT EXISTS claims_db;
USE claims_db;

CREATE EXTERNAL TABLE IF NOT EXISTS claims (
  claim_id STRING, patient_id STRING, provider_id STRING, specialty STRING, city STRING,
  diagnosis_code STRING, procedure_code STRING, claim_date STRING, patient_age INT,
  length_of_stay INT, claim_amount DOUBLE, approved_amount DOUBLE, is_anomaly INT, anomaly_type STRING)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ',' STORED AS TEXTFILE
LOCATION '/user/${env:USER}/claims/claims'
TBLPROPERTIES ('skip.header.line.count'='1');

CREATE EXTERNAL TABLE IF NOT EXISTS procedures (
  procedure_code STRING, procedure_desc STRING, procedure_level INT, base_cost DOUBLE)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ',' STORED AS TEXTFILE
LOCATION '/user/${env:USER}/claims/procedures' TBLPROPERTIES ('skip.header.line.count'='1');

CREATE EXTERNAL TABLE IF NOT EXISTS diagnoses (
  diagnosis_code STRING, diagnosis_desc STRING, diagnosis_level INT)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ',' STORED AS TEXTFILE
LOCATION '/user/${env:USER}/claims/diagnoses' TBLPROPERTIES ('skip.header.line.count'='1');

-- Q1: Basic profile
SELECT COUNT(*) AS total_claims, ROUND(SUM(claim_amount),2) AS total_billed, ROUND(AVG(claim_amount),2) AS avg_claim FROM claims;

-- Q2: Monthly claim trend
SELECT SUBSTR(claim_date,1,7) AS month, COUNT(*) AS claims, ROUND(SUM(claim_amount),0) AS billed
FROM claims GROUP BY SUBSTR(claim_date,1,7) ORDER BY month;

-- Q3: Top 10 providers by average claim amount (candidates for investigation)
SELECT provider_id, COUNT(*) AS n_claims, ROUND(AVG(claim_amount),2) AS avg_amt, ROUND(SUM(claim_amount),0) AS total_amt
FROM claims GROUP BY provider_id HAVING COUNT(*) > 100 ORDER BY avg_amt DESC LIMIT 10;

-- Q4: Claims > 3 std-devs above their procedure's mean (statistical outliers)
CREATE VIEW IF NOT EXISTS v_claim_zscore AS
SELECT c.*, (c.claim_amount - s.mu) / s.sd AS amount_z
FROM claims c JOIN (SELECT procedure_code, AVG(claim_amount) AS mu, STDDEV_POP(claim_amount) AS sd
                    FROM claims GROUP BY procedure_code) s ON c.procedure_code = s.procedure_code;
SELECT claim_id, provider_id, procedure_code, claim_amount, ROUND(amount_z,2) AS z
FROM v_claim_zscore WHERE amount_z > 3 ORDER BY z DESC LIMIT 20;

-- Q5: Duplicate claims (same patient + procedure + date)
SELECT patient_id, procedure_code, claim_date, COUNT(*) AS copies
FROM claims GROUP BY patient_id, procedure_code, claim_date HAVING COUNT(*) > 1 ORDER BY copies DESC LIMIT 20;

-- Q6: Upcoding - low-severity diagnosis billed with high-severity procedure
SELECT c.claim_id, c.provider_id, d.diagnosis_desc, p.procedure_desc, c.claim_amount
FROM claims c JOIN diagnoses d ON c.diagnosis_code = d.diagnosis_code
              JOIN procedures p ON c.procedure_code = p.procedure_code
WHERE p.procedure_level - d.diagnosis_level >= 2 ORDER BY c.claim_amount DESC LIMIT 20;

-- Q7: Impossible hospital stays
SELECT claim_id, provider_id, procedure_code, length_of_stay FROM claims WHERE length_of_stay > 14 ORDER BY length_of_stay DESC LIMIT 20;

-- Q8: Rank providers within each city by total billing (window function)
SELECT * FROM (SELECT city, provider_id, ROUND(SUM(claim_amount),0) AS total_amt,
       RANK() OVER (PARTITION BY city ORDER BY SUM(claim_amount) DESC) AS rnk
       FROM claims GROUP BY city, provider_id) t WHERE rnk <= 3;

-- Q9: Optimisation - partition + ORC copy for faster analytics
CREATE TABLE IF NOT EXISTS claims_orc (
  claim_id STRING, patient_id STRING, provider_id STRING, specialty STRING, diagnosis_code STRING, procedure_code STRING,
  claim_date STRING, patient_age INT, length_of_stay INT, claim_amount DOUBLE, approved_amount DOUBLE, is_anomaly INT, anomaly_type STRING)
PARTITIONED BY (city STRING) STORED AS ORC;
SET hive.exec.dynamic.partition.mode=nonstrict;
INSERT OVERWRITE TABLE claims_orc PARTITION (city)
SELECT claim_id, patient_id, provider_id, specialty, diagnosis_code, procedure_code, claim_date, patient_age,
       length_of_stay, claim_amount, approved_amount, is_anomaly, anomaly_type, city FROM claims;
