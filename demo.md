# Demo: How to run the Data Warehouse pipeline (copy-paste for reviewers)

This demo is a short, copy-pasteable checklist for a technical reviewer or hiring manager to run the project locally.
It assumes an Oracle-compatible environment (SQL*Plus, SQLcl, or DBeaver) is available.

## Quick checklist
1. Unzip the repository and open a SQL client connected to an Oracle test instance (local or Docker).
2. If you don't have the original branch tables, load the provided sample data first.

## 1) Load sample data (optional)
```sql
@sql/sample_data.sql
COMMIT;
```

## 2) Create warehouse schema and run ETL
```sql
@sql/create_and_load.sql
COMMIT;
```

## 3) Simple verification queries (copy-paste)
```sql
SELECT COUNT(*) AS sales_count FROM Sales;
SELECT COUNT(*) AS product_count FROM Product;
SELECT COUNT(*) AS customer_count FROM Customer;
SELECT COUNT(*) AS branch_count FROM Branch;
SELECT COUNT(*) AS time_count FROM Time;

SELECT CustomerID, SUM(TotalTurnover) AS turnover
FROM Turnover
GROUP BY CustomerID
ORDER BY turnover DESC FETCH FIRST 10 ROWS ONLY;

SELECT AgeGroup, COUNT(*) FROM CustomerAgeGroup GROUP BY AgeGroup;
```

## Expected results (example)
- `sales_count` should be > 0 after running `sample_data.sql` and the pipeline (sample is small: ~3 rows).
- `product_count` should match unique products loaded (sample: 4).
- `turnover` view should show numeric `TotalTurnover` values.
- `CustomerAgeGroup` should classify customers into age buckets.

## Notes
- If you have access to the institution's branch schemas (DWT_BRANCH_*), skip `sample_data.sql` and run `create_and_load.sql` directly.
- If errors reference missing columns, inspect branch table names/casing and adjust mappings at the top of `create_and_load.sql`.