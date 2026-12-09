# TbilisiExpressDB

A relational database and analytics project for a food & grocery delivery service in Tbilisi, built with **MS SQL Server (SSMS)** and **Python**.

## Database Schema
7 normalized tables (`Customers`, `Merchants`, `Products`, `Couriers`, `Orders`, `OrderItems`, and `ProductPriceAudit`) with foreign keys, `CHECK` constraints, and default rules.

![ER Diagram](er_diagram.png)

## What's Inside
* **`1_schema.sql`** — Table definitions, constraints, and relationships.
* **`2_seed_DB.py`** — Python script (`pyodbc` + `Faker`) that populates the database with 2,000 customers, 80 merchants, 35,000 orders, and ~70,000 order items.
* **`3_procedures_triggers_indexing.sql`** —
  * `sp_PlaceOrder`: Stored procedure that checks stock, updates inventory, and creates an order inside a transaction (rolls back if stock is too low).
  * `trg_AuditProductPriceChange`: Trigger that logs old and new prices to `ProductPriceAudit` whenever a product price changes.
  * Index benchmarks comparing `STATISTICS IO` reads before and after adding nonclustered indexes on `Orders` and `OrderItems`.
* **`4_analytical_views.sql`** — Three reporting views (`vw_MonthlyRevenueGrowth`, `vw_TopProductsByCategory`, and `vw_DistrictPerformance`) using CTEs, `LAG()`, and `DENSE_RANK()`.

## How to Run
1. Run `1_schema.sql` in SSMS to create `TbilisiExpressDB`.
2. Update the `SERVER` name in `2_seed_DB.py` and run `python 2_seed_DB.py` (`pip install pyodbc faker`).
3. Run `3_procedures_triggers_indexing.sql` and `4_analytical_views.sql` in SSMS.
