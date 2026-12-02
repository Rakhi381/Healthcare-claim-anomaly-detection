# Healthcare-claim-anomaly-detection

Problem:
Insurers lose a large share of payouts to fraud, waste and billing errors (inflated bills, upcoding, duplicate claims, impossible hospital stays, abusive providers). Manual review cannot scale, so we build a Big Data pipeline that scans claims, scores each one for risk, and hands investigators a ranked list.

Method:
Clean: drop duplicate IDs / nulls / non-positive amounts.
Enrich: broadcast-join procedure and diagnosis reference tables.
Features: z-score of amount within procedure, cost ratio vs base cost, procedure-vs-diagnosis severity gap, duplicate rank, provider average cost ratio, excess hospital stay, approval ratio.
Detection: (a) business rules, (b) KMeans distance to centroid (Spark MLlib), (c) Isolation Forest.
Ensemble: flag if any rule fires OR both ML models agree; risk score = weighted rank blend; priority High/Medium/Low.
Evaluate against injected labels: precision, recall, F1, recall per anomaly type.

Results:
|Method | Precision | Recall | F1 |
| Rules | 0.976 | 0.960 | 0.968 | | K-Means distance | 0.332 | 0.320 | 0.326 | | Isolation Forest | 0.868 | 0.834 | 0.851 | | Ensemble (rules OR IF K-Means) | 0.898 | 0.962 | 0.929 |
