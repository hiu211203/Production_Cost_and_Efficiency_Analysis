# Manufacturing Cost and Efficiency Analysis

A personal project using SQL Server and Power BI to find where production costs exceed standard and which problem to tackle first.

## Data
2,599 production orders started between January and June 2024, covering 120 products, 10 work centres and 3 shifts. The model is a star schema with 1 fact table and 4 dimension tables.

This is synthetic data from findi360 (CC BY 4.0, www.findi360.com).

## Key findings
- Actual cost was 9.57% above standard (about SAR 1.91M).
- The night shift had a 5.64% scrap rate, compared with about 2.2% on the other two shifts. It accounted for 59% of scrap cost.
- Assembly 1 ran at 79% efficiency, while other work centres were around 91–93%.
- Only 44.32% of orders were completed on time.

## Dashboard
![Production Cost Overview](images/1.png)
![Scrap Analysis by Shift](images/2.png)
![Efficiency and On-Time Delivery](images/3.png)

