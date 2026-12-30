USE MfgPortfolio;
GO

-- ===== VIEW =====
CREATE OR ALTER VIEW vw_Production AS
SELECT f.OrderID, d.YearMonth, w.WorkCentreName, s.ShiftName, p.ProductFamily, p.ProductName,
  f.PlannedQty, f.ProducedQty, f.ScrapQty, f.RunMinutes, f.DowntimeMinutes,
  f.StandardCostSAR, f.ActualCostSAR,
  f.ActualCostSAR - f.StandardCostSAR AS CostVarianceSAR,
  f.ScrapQty * p.StandardUnitCostSAR AS ScrapCostSAR,
  f.ProducedQty * p.StandardMinutesPerUnit AS StandardRunMinutes,
  CASE WHEN UPPER(f.OnTime)='TRUE' THEN 1 ELSE 0 END AS IsOnTime,
  DATEDIFF(day, due.[Date], done.[Date]) AS DaysLate
FROM FactProductionOutput f
JOIN DimDate d    ON d.DateKey = f.StartDateKey
JOIN DimDate due  ON due.DateKey = f.DueDateKey
JOIN DimDate done ON done.DateKey = f.CompletionDateKey
JOIN DimProduct p    ON p.ProductID = f.ProductID
JOIN DimWorkCentre w ON w.WorkCentreID = f.WorkCentreID
JOIN DimShift s      ON s.ShiftID = f.ShiftID;
GO

-- ===== PHÂN TÍCH =====
-- Q1. Tổng quan KPI
SELECT COUNT(*) AS Orders,
  100.0*SUM(ScrapQty)/SUM(PlannedQty) AS ScrapPct,
  SUM(CostVarianceSAR) AS CostVarianceSAR,
  100.0*SUM(CostVarianceSAR)/SUM(StandardCostSAR) AS CostVariancePct,
  100.0*SUM(StandardRunMinutes)/SUM(RunMinutes) AS EfficiencyPct,
  100.0*SUM(IsOnTime)/COUNT(*) AS OnTimePct
FROM vw_Production;

-- Q2. Xu hướng theo tháng bắt đầu lệnh
WITH m AS (
  SELECT YearMonth, COUNT(*) AS Orders, 100.0*SUM(CostVarianceSAR)/SUM(StandardCostSAR) AS VarPct
  FROM vw_Production GROUP BY YearMonth)
SELECT YearMonth, Orders, VarPct, VarPct - LAG(VarPct) OVER (ORDER BY YearMonth) AS ChangeVsPrevMonth
FROM m ORDER BY YearMonth;

-- Q3. So sánh ca
SELECT ShiftName, 100.0*SUM(ScrapQty)/SUM(PlannedQty) AS ScrapPct, SUM(ScrapCostSAR) AS ScrapCostSAR,
  100.0*SUM(CostVarianceSAR)/SUM(StandardCostSAR) AS VarPct,
  100.0*SUM(StandardRunMinutes)/SUM(RunMinutes) AS EfficiencyPct
FROM vw_Production GROUP BY ShiftName ORDER BY ScrapPct DESC;

-- Q4. Xếp hạng work centre
SELECT WorkCentreName, 100.0*SUM(StandardRunMinutes)/SUM(RunMinutes) AS EfficiencyPct,
  100.0*SUM(CostVarianceSAR)/SUM(StandardCostSAR) AS VarPct,
  100.0*SUM(IsOnTime)/COUNT(*) AS OnTimePct,
  RANK() OVER (ORDER BY 1.0*SUM(StandardRunMinutes)/SUM(RunMinutes)) AS WorstEfficiencyRank
FROM vw_Production GROUP BY WorkCentreName ORDER BY WorstEfficiencyRank;

-- Q5. Kịch bản: ca đêm đạt tỷ lệ phế phẩm như 2 ca còn lại
WITH b AS (SELECT 1.0*SUM(ScrapQty)/SUM(PlannedQty) AS rate FROM vw_Production WHERE ShiftName<>'Night'),
n AS (SELECT 1.0*SUM(ScrapQty)/SUM(PlannedQty) AS rate, SUM(ScrapCostSAR) AS cost FROM vw_Production WHERE ShiftName='Night')
SELECT n.cost * (1 - b.rate/n.rate) AS PotentialSaving6MonthsSAR FROM n CROSS JOIN b;

-- Q6. Phân bố mức độ trễ hạn
SELECT CASE WHEN DaysLate<=0 THEN '0. Dung han' WHEN DaysLate<=2 THEN '1. Tre 1-2 ngay'
            WHEN DaysLate<=5 THEN '2. Tre 3-5 ngay' ELSE '3. Tre >5 ngay' END AS Bucket,
  COUNT(*) AS Orders, 100.0*COUNT(*)/SUM(COUNT(*)) OVER () AS Pct
FROM vw_Production
GROUP BY CASE WHEN DaysLate<=0 THEN '0. Dung han' WHEN DaysLate<=2 THEN '1. Tre 1-2 ngay'
            WHEN DaysLate<=5 THEN '2. Tre 3-5 ngay' ELSE '3. Tre >5 ngay' END
ORDER BY Bucket;
