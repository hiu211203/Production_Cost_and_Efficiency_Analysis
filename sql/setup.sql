-- SQL Server 2017+. Đổi 'C:\data\' thành thư mục chứa CSV (máy chạy SQL Server phải đọc được).
CREATE DATABASE MfgPortfolio;
GO
USE MfgPortfolio;
GO
CREATE TABLE DimDate (DateKey INT PRIMARY KEY, [Date] DATE, [Year] INT, [Quarter] INT, MonthNumber INT,
  YearMonth CHAR(7), YearMonthSort INT, DayOfWeek INT, IsWeekend VARCHAR(5));
CREATE TABLE DimProduct (ProductID INT PRIMARY KEY, ProductCode VARCHAR(20), ProductName VARCHAR(100),
  ProductFamily VARCHAR(30), StandardUnitCostSAR DECIMAL(12,2), StandardMinutesPerUnit INT);
CREATE TABLE DimShift (ShiftID INT PRIMARY KEY, ShiftName VARCHAR(20), ShiftStart VARCHAR(5));
CREATE TABLE DimWorkCentre (WorkCentreID INT PRIMARY KEY, WorkCentreName VARCHAR(30), WorkCentreType VARCHAR(30));
CREATE TABLE FactProductionOutput (OrderID INT PRIMARY KEY,
  StartDateKey INT REFERENCES DimDate, DueDateKey INT REFERENCES DimDate, CompletionDateKey INT REFERENCES DimDate,
  ProductID INT REFERENCES DimProduct, WorkCentreID INT REFERENCES DimWorkCentre, ShiftID INT REFERENCES DimShift,
  OrderStatus VARCHAR(20), PlannedQty INT, ProducedQty INT, ScrapQty INT, RunMinutes INT, DowntimeMinutes INT,
  StandardCostSAR DECIMAL(14,2), ActualCostSAR DECIMAL(14,2), OnTime VARCHAR(5));
GO
BULK INSERT DimDate FROM 'C:\data\DimDate.csv' WITH (FORMAT='CSV', FIRSTROW=2, ROWTERMINATOR='0x0a');
BULK INSERT DimProduct FROM 'C:\data\DimProduct.csv' WITH (FORMAT='CSV', FIRSTROW=2, ROWTERMINATOR='0x0a');
BULK INSERT DimShift FROM 'C:\data\DimShift.csv' WITH (FORMAT='CSV', FIRSTROW=2, ROWTERMINATOR='0x0a');
BULK INSERT DimWorkCentre FROM 'C:\data\DimWorkCentre.csv' WITH (FORMAT='CSV', FIRSTROW=2, ROWTERMINATOR='0x0a');
BULK INSERT FactProductionOutput FROM 'C:\data\FactProductionOutput.csv' WITH (FORMAT='CSV', FIRSTROW=2, ROWTERMINATOR='0x0a');
GO

-- ===== KIỂM TRA CHẤT LƯỢNG DỮ LIỆU =====
-- Mọi cột error_rows phải bằng 0
SELECT 'qty_mismatch' AS check_name, COUNT(*) AS error_rows FROM FactProductionOutput
WHERE PlannedQty - ScrapQty <> ProducedQty
UNION ALL
SELECT 'std_cost_mismatch', COUNT(*) FROM FactProductionOutput f JOIN DimProduct p ON p.ProductID=f.ProductID
WHERE ABS(f.ProducedQty*p.StandardUnitCostSAR - f.StandardCostSAR) > 1
UNION ALL
SELECT 'ontime_mismatch', COUNT(*) FROM FactProductionOutput
WHERE (CompletionDateKey <= DueDateKey AND UPPER(OnTime)='FALSE')
   OR (CompletionDateKey >  DueDateKey AND UPPER(OnTime)='TRUE');
