USE TbilisiExpressDB;
GO

--------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_PlaceOrder
    @CustomerID INT,
    @MerchantID INT,
    @ProductID INT,
    @Quantity INT,
    @DeliveryFeeGEL DECIMAL(6,2) = 3.50
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CurrentStock INT;
        DECLARE @UnitPrice DECIMAL(10,2);
        DECLARE @NewOrderID INT;

        -- Lock row briefly to prevent race-condition overselling
        SELECT 
            @CurrentStock = StockQuantity,
            @UnitPrice = PriceGEL
        FROM Products WITH (UPDLOCK, ROWLOCK)
        WHERE ProductID = @ProductID AND MerchantID = @MerchantID;

        IF @UnitPrice IS NULL
            THROW 50001, 'Product does not belong to the specified merchant.', 1;

        IF @CurrentStock < @Quantity
            THROW 50002, 'Insufficient stock to fulfill order.', 1;

        -- Deduct stock
        UPDATE Products
        SET StockQuantity = StockQuantity - @Quantity
        WHERE ProductID = @ProductID;

        -- Insert Order header
        INSERT INTO Orders (CustomerID, MerchantID, OrderStatus, DeliveryFeeGEL)
        VALUES (@CustomerID, @MerchantID, 'Pending', @DeliveryFeeGEL);

        SET @NewOrderID = SCOPE_IDENTITY();

        -- Insert Order line item
        INSERT INTO OrderItems (OrderID, ProductID, Quantity, UnitPriceGEL)
        VALUES (@NewOrderID, @ProductID, @Quantity, @UnitPrice);

        COMMIT TRANSACTION;

        SELECT @NewOrderID AS CreatedOrderID, 'Order placed successfully' AS StatusMessage;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO

-----------------------------------------------------------------------------------
CREATE OR ALTER TRIGGER trg_AuditProductPriceChange
ON Products
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(PriceGEL)
    BEGIN
        INSERT INTO ProductPriceAudit (ProductID, OldPriceGEL, NewPriceGEL)
        SELECT 
            i.ProductID,
            d.PriceGEL AS OldPriceGEL,
            i.PriceGEL AS NewPriceGEL
        FROM inserted i
        INNER JOIN deleted d ON i.ProductID = d.ProductID
        WHERE i.PriceGEL <> d.PriceGEL;
    END
END;
GO

-- Test
UPDATE Products SET PriceGEL = PriceGEL + 1.50 WHERE ProductID = 1;
SELECT * FROM ProductPriceAudit;

EXEC sp_PlaceOrder @CustomerID = 1, @MerchantID = 1, @ProductID = 1, @Quantity = 2;

-----------------------------------------------------------------------------------

USE TbilisiExpressDB;
SET STATISTICS IO, TIME ON;
GO

SELECT 
    m.Category,
    FORMAT(o.OrderTimestamp, 'yyyy-MM') AS OrderMonth,
    COUNT(DISTINCT o.OrderID) AS TotalOrders,
    SUM(oi.Quantity * oi.UnitPriceGEL) AS GrossMerchandiseValue,
    AVG(DATEDIFF(MINUTE, o.OrderTimestamp, o.DeliveredTimestamp)) AS AvgDeliveryMinutes
FROM Orders o
INNER JOIN Merchants m ON o.MerchantID = m.MerchantID
INNER JOIN OrderItems oi ON o.OrderID = oi.OrderID
WHERE o.OrderStatus = 'Delivered'
  AND o.OrderTimestamp >= '2026-01-01'
GROUP BY m.Category, FORMAT(o.OrderTimestamp, 'yyyy-MM')
ORDER BY OrderMonth DESC, GrossMerchandiseValue DESC;
GO

-----------------------------------------------------------------------------------------------------
CREATE NONCLUSTERED INDEX IX_Orders_Status_Timestamp
ON Orders (OrderStatus, OrderTimestamp)
INCLUDE (MerchantID, DeliveredTimestamp);

CREATE NONCLUSTERED INDEX IX_OrderItems_OrderID
ON OrderItems (OrderID)
INCLUDE (Quantity, UnitPriceGEL);
GO