# Data Warehouse – Retail Case Study (self-contained)

**Short description:** A concise, self-contained data warehouse case study (design + implementation + ETL) for a retail scenario.
This repository is packaged so a reviewer can quickly understand the scope and run the pipeline locally.

## What's included
- `docs/` — reports and diagrams (PDF, PNG) describing analysis and design decisions.
- `sql/`
  - `create_and_load.sql` — consolidated DDL + ETL script (create star schema and populate it).
  - `source_analysis.sql` — queries used to inspect and reverse-engineer branch schemas.
  - `sample_data.sql` — small synthetic dataset so you can run the pipeline locally without access to original branch DBs.

## Quick notes for reviewers
- For copy-paste runnable commands (step-by-step), please open `demo.md` which contains the exact commands and verification queries.
- The scripts target Oracle SQL / PL-SQL. They are conceptually compatible with DBeaver and SQL*Plus. Minor edits may be needed to run on PostgreSQL/MySQL (data types/casing/date functions).

## Recommended reading order for a technical review
- `sql/create_and_load.sql` (implementation: DDL + ETL)  
- `sql/source_analysis.sql` (investigative queries)