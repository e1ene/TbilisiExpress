USE TbilisiExpressDB;
GO

-- Monthly revenue, order volume and month-over-month growth 
CREATE OR ALTER VIEW vw_MonthlyRevenueGrowth AS
WITH MonthlyStats AS (
    SELECT 
        FORMAT(o.OrderTimestamp, 'yyyy-MM') AS OrderMonth,
        COUNT(DISTINCT o.OrderID) AS TotalOrders,
        ROUND(SUM(oi.Quantity * oi.UnitPriceGEL), 2) AS RevenueGEL,
        AVG(DATEDIFF(MINUTE, o.OrderTimestamp, o.DeliveredTimestamp)) AS AvgDeliveryMins
    FROM Orders o
    INNER JOIN OrderItems oi ON o.OrderID = oi.OrderID
    WHERE o.OrderStatus = 'Delivered'
    GROUP BY FORMAT(o.OrderTimestamp, 'yyyy-MM')
)
SELECT 
    OrderMonth,
    TotalOrders,
    RevenueGEL,
    AvgDeliveryMins,
    LAG(RevenueGEL) OVER (ORDER BY OrderMonth) AS PrevMonthRevenueGEL,
    ROUND(
        (RevenueGEL - LAG(RevenueGEL) OVER (ORDER BY OrderMonth)) * 100.0 / 
        NULLIF(LAG(RevenueGEL) OVER (ORDER BY OrderMonth), 0), 
    2) AS MoMGrowthPct
FROM MonthlyStats;
GO

-- Top 3 best-selling products per category 
CREATE OR ALTER VIEW vw_TopProductsByCategory AS
WITH ProductSales AS (
    SELECT 
        m.Category,
        p.ProductName,
        SUM(oi.Quantity) AS TotalUnitsSold,
        ROUND(SUM(oi.Quantity * oi.UnitPriceGEL), 2) AS TotalRevenueGEL,
        DENSE_RANK() OVER (PARTITION BY m.Category ORDER BY SUM(oi.Quantity * oi.UnitPriceGEL) DESC) AS CategoryRank
    FROM OrderItems oi
    INNER JOIN Products p ON oi.ProductID = p.ProductID
    INNER JOIN Merchants m ON p.MerchantID = m.MerchantID
    INNER JOIN Orders o ON oi.OrderID = o.OrderID
    WHERE o.OrderStatus = 'Delivered'
    GROUP BY m.Category, p.ProductName
)
SELECT Category, CategoryRank, ProductName, TotalUnitsSold, TotalRevenueGEL
FROM ProductSales
WHERE CategoryRank <= 3;
GO

-- District performance and cancellation rate
CREATE OR ALTER VIEW vw_DistrictPerformance AS
SELECT 
    c.District,
    COUNT(o.OrderID) AS TotalOrders,
    SUM(CASE WHEN o.OrderStatus = 'Delivered' THEN 1 ELSE 0 END) AS DeliveredOrders,
    SUM(CASE WHEN o.OrderStatus = 'Cancelled' THEN 1 ELSE 0 END) AS CancelledOrders,
    ROUND(SUM(CASE WHEN o.OrderStatus = 'Cancelled' THEN 1.0 ELSE 0 END) * 100.0 / COUNT(o.OrderID), 2) AS CancellationRatePct
FROM Orders o
INNER JOIN Customers c ON o.CustomerID = c.CustomerID
GROUP BY c.District;
GO

-- Preview all 3 views
SELECT * FROM vw_MonthlyRevenueGrowth ORDER BY OrderMonth;
SELECT * FROM vw_TopProductsByCategory ORDER BY Category, CategoryRank;
SELECT * FROM vw_DistrictPerformance ORDER BY TotalOrders DESC;
GO