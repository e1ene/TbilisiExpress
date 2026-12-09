CREATE DATABASE TbilisiExpressDB;
GO

USE TbilisiExpressDB;
GO

-- Customers
CREATE TABLE Customers (
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    Email NVARCHAR(150) NOT NULL UNIQUE,
    Phone NVARCHAR(25) NOT NULL,
    District NVARCHAR(50) NOT NULL, -- e.g., Vake, Saburtalo, Vera, Gldani
    CreatedAt DATETIME2 DEFAULT SYSDATETIME()
);

-- Merchants
CREATE TABLE Merchants (
    MerchantID INT IDENTITY(1,1) PRIMARY KEY,
    MerchantName NVARCHAR(120) NOT NULL,
    Category NVARCHAR(50) NOT NULL CHECK (Category IN ('Georgian Cuisine', 'Fast Food', 'Supermarket', 'Pharmacy', 'Bakery')),
    District NVARCHAR(50) NOT NULL,
    Rating DECIMAL(3,2) CHECK (Rating BETWEEN 1.00 AND 5.00),
    IsActive BIT DEFAULT 1
);

-- Menu / Catalog Items
CREATE TABLE Products (
    ProductID INT IDENTITY(1,1) PRIMARY KEY,
    MerchantID INT NOT NULL FOREIGN KEY REFERENCES Merchants(MerchantID),
    ProductName NVARCHAR(120) NOT NULL,
    PriceGEL DECIMAL(10,2) NOT NULL CHECK (PriceGEL > 0),
    StockQuantity INT NOT NULL DEFAULT 100 CHECK (StockQuantity >= 0)
);

-- Couriers
CREATE TABLE Couriers (
    CourierID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    VehicleType NVARCHAR(20) NOT NULL CHECK (VehicleType IN ('Bike', 'Scooter', 'Car')),
    JoinedDate DATE NOT NULL
);

-- Orders
CREATE TABLE Orders (
    OrderID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL FOREIGN KEY REFERENCES Customers(CustomerID),
    MerchantID INT NOT NULL FOREIGN KEY REFERENCES Merchants(MerchantID),
    CourierID INT NULL FOREIGN KEY REFERENCES Couriers(CourierID),
    OrderStatus NVARCHAR(20) NOT NULL CHECK (OrderStatus IN ('Pending', 'Preparing', 'Delivered', 'Cancelled')),
    OrderTimestamp DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    DeliveredTimestamp DATETIME2 NULL,
    DeliveryFeeGEL DECIMAL(6,2) NOT NULL DEFAULT 3.50 CHECK (DeliveryFeeGEL >= 0)
);

-- Order line items
CREATE TABLE OrderItems (
    OrderItemID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID INT NOT NULL FOREIGN KEY REFERENCES Orders(OrderID) ON DELETE CASCADE,
    ProductID INT NOT NULL FOREIGN KEY REFERENCES Products(ProductID),
    Quantity INT NOT NULL CHECK (Quantity > 0),
    UnitPriceGEL DECIMAL(10,2) NOT NULL CHECK (UnitPriceGEL > 0)
);

-- Price oudit log
CREATE TABLE ProductPriceAudit (
    AuditID INT IDENTITY(1,1) PRIMARY KEY,
    ProductID INT NOT NULL,
    OldPriceGEL DECIMAL(10,2) NOT NULL,
    NewPriceGEL DECIMAL(10,2) NOT NULL,
    ChangedAt DATETIME2 DEFAULT SYSDATETIME(),
    ChangedBy NVARCHAR(100) DEFAULT SYSTEM_USER
);
GO

USE TbilisiExpressDB;
SELECT 'Customers' AS TableName, COUNT(*) AS TotalRows FROM Customers
UNION ALL SELECT 'Merchants', COUNT(*) FROM Merchants
UNION ALL SELECT 'Products', COUNT(*) FROM Products
UNION ALL SELECT 'Couriers', COUNT(*) FROM Couriers
UNION ALL SELECT 'Orders', COUNT(*) FROM Orders
UNION ALL SELECT 'OrderItems', COUNT(*) FROM OrderItems;