-- Sprint 3
-- Run each section using the account named in the comment

-- 1. Create the two test users and views (admin account)
USE bike_s3;

-- Save the generated passwords for the stock and service connections
CREATE USER 's3_stock'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
CREATE USER 's3_service'@'localhost' IDENTIFIED BY RANDOM PASSWORD;

-- Show bikes that have no sale item
CREATE VIEW AvailableStock AS
SELECT
    Bicycle.BikeID,
    Bicycle.ModelID,
    Bicycle.ListedPrice
FROM Bicycle
WHERE NOT EXISTS (
    SELECT 1
    FROM SaleItem
    WHERE SaleItem.BikeID = Bicycle.BikeID
);

-- Allow maintenance records to be added through the view
CREATE VIEW ServiceEntry AS
SELECT
    BikeID,
    RecordNumber,
    TechnicianID,
    ServiceDate,
    Description
FROM MaintenanceRecord;

GRANT SELECT ON bike_s3.AvailableStock TO 's3_stock'@'localhost';
GRANT INSERT ON bike_s3.ServiceEntry TO 's3_service'@'localhost';


-- 2. Check what the stock user can see (stock account)
-- Expected: available bikes
SELECT *
FROM bike_s3.AvailableStock;

-- Expected: permission denied
SELECT Email
FROM bike_s3.Customer;


-- 3. Add a maintenance record for bike 4 (service account)
INSERT INTO bike_s3.ServiceEntry
    (BikeID, RecordNumber, TechnicianID, ServiceDate, Description)
VALUES
    (4, 3, 1, '2026-12-02', 'Checked brakes');


-- 4. Check the record and remove insert permission (admin account)
-- Expected: record 3 for bike 4, with description 'Checked brakes'
SELECT *
FROM bike_s3.MaintenanceRecord
WHERE BikeID = 4 AND RecordNumber = 3;

REVOKE INSERT ON bike_s3.ServiceEntry FROM 's3_service'@'localhost';


-- 5. Try adding another record after the permission is removed (service account)
-- Expected: permission denied
INSERT INTO bike_s3.ServiceEntry
    (BikeID, RecordNumber, TechnicianID, ServiceDate, Description)
VALUES
    (4, 4, 1, '2026-12-02', 'Checked tyres');


-- 6. Remove the test users after recording the results (admin account)
DROP USER 's3_service'@'localhost', 's3_stock'@'localhost';
