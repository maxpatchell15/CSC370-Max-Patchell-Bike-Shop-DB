-- Sprint 3
-- Run the sections in order. Bike 1 should already be sold and bike 2 should be unsold before starting.
-- Section 2 uses two separate connections to bike_shop
-- 1. Check if deleting and replacing a sale item allows a price change
START TRANSACTION;

SELECT SaleID, PricePaid INTO @sale, @price
FROM SaleItem
WHERE BikeID = 1;

DELETE FROM SaleItem
WHERE BikeID = 1;

INSERT INTO SaleItem (BikeID, SaleID, PricePaid)
VALUES (1, @sale, @price + 1);

-- Expected: replacement price is one dollar higher
SELECT
    @price AS OriginalPrice,
    PricePaid AS ReplacementPrice
FROM SaleItem
WHERE BikeID = 1;

ROLLBACK;

-- Expected: original price is back
SELECT PricePaid
FROM SaleItem
WHERE BikeID = 1;


-- 2a. Create a sale for bike 2 in connection A
START TRANSACTION;

INSERT INTO Sale (CustomerID, SaleDate)
VALUES (1, '2026-12-02');

SET @new_sale = LAST_INSERT_ID();

INSERT INTO SaleItem (BikeID, SaleID, PricePaid)
VALUES (2, @new_sale, 9000);

-- Leave the sale open and switch to connection B

-- 2b. Check if connection B can see the sale before it is committed
USE bike_shop;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;

-- Expected: 0
SELECT COUNT(*) AS Sold
FROM SaleItem
WHERE BikeID = 2;

-- 2c. Switch back to connection A and commit the sale
COMMIT;

-- 2d. Check bike 2 again in connection B
-- Expected: 1
SELECT COUNT(*) AS Sold
FROM SaleItem
WHERE BikeID = 2;

COMMIT;


-- 3. Roll back a sale for a bike that is already sold (connection A)
START TRANSACTION;

INSERT INTO Sale (CustomerID, SaleDate)
VALUES (1, '2026-12-02');

SET @failed_sale = LAST_INSERT_ID();

-- Run this insert on its own. Expected: duplicate BikeID error
INSERT INTO SaleItem (BikeID, SaleID, PricePaid)
VALUES (1, @failed_sale, 9000);

-- After the error, undo the sale created above
ROLLBACK;

-- Expected: 0 sales with this ID
SELECT COUNT(*) AS PartialSales
FROM Sale
WHERE SaleID = @failed_sale;


-- 4. Show the plan for november purchasers from query 11b
EXPLAIN ANALYZE
SELECT DISTINCT Customer.CustomerID, Customer.Name
FROM Customer
JOIN Sale ON Customer.CustomerID = Sale.CustomerID
JOIN SaleItem ON Sale.SaleID = SaleItem.SaleID
WHERE Sale.SaleDate >= '2026-11-01'
  AND Sale.SaleDate < '2026-12-01'
ORDER BY Customer.CustomerID;
