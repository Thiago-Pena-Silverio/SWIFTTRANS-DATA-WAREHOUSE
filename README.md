# SWIFTTRANS-DATA-WAREHOUSE

A MySQL warehouse for comparing delivery punctuality across a fictional Irish transport network.

> Academic project by Thiago Pena Silverio. The scripts and documentation are in English.

---

**Name of the repository:** SwiftTrans Data Warehouse

🎓 **Context**

Which routes have the lowest on-time delivery rate, and how many trips support each comparison? In the original dataset, Dublin–Cork recorded 276 on-time deliveries out of 468 eligible trips (58.97%). Limerick–Galway recorded 84 out of 100 (84%). The analysis counts completed deliveries with both scheduled and actual arrival times.

📁 **Folders**

- [SQL](SQL/) contains six numbered scripts for ingestion, transformation, modelling, analysis and quality checks.
- [Diagrams](Diagrams/) contains the [star schema](Diagrams/Star_Schema.svg) and its editable draw.io file.
- [Documentation](Documentation/) contains the [report](Documentation/Project_Report.pdf), [data dictionary](Documentation/data_dictionary.md) and [query results](Documentation/evidence_summary.md).

🛠️ **Tech Stack**

MySQL 8, MySQL Workbench, SQL and draw.io.

🎖️ **Features**

The Bronze layer retains 2,420 source rows. Silver keeps the latest record for each delivery and audits 20 older versions. Gold links 2,400 deliveries to date, route, driver, vehicle and customer dimensions. Of those deliveries, 2,161 qualify for the punctuality calculation.

---

🖥️ **How to Run**

Open the report and query results above to explore the findings. To rebuild the warehouse, use MySQL 8 with local file loading enabled on both client and server. Supply the original five CSVs separately: `deliveries.csv`, `routes.csv`, `drivers.csv`, `vehicles.csv` and `customers.csv`. Edit the paths in `02_load_bronze.sql` to match their location.

Run scripts 01 through 06 in numerical order against a fresh project schema. Scripts 02–04 insert records, so repeating them on populated tables can duplicate data or fail. Scripts 05 and 06 can be rerun to explore the results.
