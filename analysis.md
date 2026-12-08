# Sprint 3/Final Analysis
## Sale consistency and the TA's price question
The existing checks reject negative prices and require battery capacity to be greater than zero. The `Sale` table currently has no status column. I would add `draft` and `completed` as possible statuses. A sale could only be marked complete if `SaleItem` contains at least one bike with the same `SaleID`. Once a sale is complete, its last bike could not be removed or moved to another sale. I would lock the `Sale` row while changing its status or items so that two people could not change the same sale at the same time.

The price trigger only runs on `UPDATE`. A user with permission to delete and insert sale items can therefore replace an item with one that has a different `PricePaid`. Section 1 of `sales.sql` checks this by replacing the row for bike 1, comparing the two prices, and rolling back to restore the original row. I would give checkout staff permission to record sales and keep corrections to past sales as a separate authorised task.

I chose `READ COMMITTED` because the stock lookup should only show a bike as sold after the sale is committed. In section 2, connection B should count 0 rows for bike 2 before connection A commits and 1 afterwards. If two people try to sell the same bike, the primary key on `SaleItem.BikeID` prevents both sales from recording it.

## Manual Recovery
Suppose bikes A and B start with listed prices of 100 and 200. The following entries reach the log on disk before a crash.

    START T1
    T1, A, old 100, new 110
    COMMIT T1
    START T2
    T2, B, old 200, new 180
    CRASH

At the time of the crash, suppose the prices on disk are A = 100 and B = 180. T1 committed, so I would redo its change and set A to 110. T2 had no commit entry, so I would undo its change and restore B to 200. The recovered prices are 110 and 200.

## Date Index Performance 
Assume one page per B+-tree node, an empty cache, and three levels in the tree. The leaves are linked, and the index contains everything needed for the lookup. I’m counting only index pages.

For an exact lookup where the match is in one leaf, MySQL would read the root, one internal node, and the leaf. That takes 3 page reads. A range covering three consecutive leaves follows the same path to the first leaf, then reads two more leaves, for 5 reads in total. If many entries have the same date, even a lookup for one date can cross a leaf boundary.

An insert into a leaf with room takes 3 reads and 1 write. If the rightmost leaf splits and its parent has room, the lookup still takes 3 reads. The split writes the original leaf, the new leaf, and the parent, for 6 I/Os in total. This excludes allocation and logging.

In Sprint 2, without the index, the table scan read 10,000 rows and took 4.03 ms. With the date index, MySQL used a covering index lookup to count the 27 matching entries in 0.0567 ms. Those timings came from one run. The page counts above come from the example tree. The `EXPLAIN ANALYZE` output did not measure disk page reads.

## Two Plans for November Purchasers (`queries.sql`, 11b)
1. Join `Customer` to `Sale` on `CustomerID`, join `SaleItem` on `SaleID`, then filter by November.
2. Filter `Sale` by November, join `Customer` on `CustomerID`, then join `SaleItem` on `SaleID`.

Both plans select distinct customer IDs and names and sort by customer ID. The date filter only uses `Sale.SaleDate`, so applying it before these inner joins returns the same customers. In the original sample, 3 of the 4 sales are in November. Filtering first sends only those 3 sales into the first join and skips the October sale and its two items.

## Sales Table Normalisation 
Consider a sale line before splitting it into tables: `R(BikeID, SaleID, CustomerID, SaleDate, PricePaid)`. Each bike sells at most once. A sale can include several bikes, but it has one customer and one date. Under those rules, the following dependencies form a minimal basis.

- `BikeID → SaleID`
- `BikeID → PricePaid`
- `SaleID → CustomerID`
- `SaleID → SaleDate`

Each dependency has one attribute on each side, and none of the four can be derived from the other three. For example, without `BikeID → PricePaid`, there is no way to determine the price from the remaining rules. A separate `BikeID → CustomerID` rule would be redundant because `BikeID` determines `SaleID`, which already determines `CustomerID`.
`BikeID` determines the entire row and is the only candidate key under these rules. In the combined relation, `SaleID → SaleDate` violates 3NF because `SaleID` is not a superkey and `SaleDate` is not part of a candidate key. A sale with two bikes would repeat the date on both lines.

In `SaleItem`, `BikeID` determines which sale the bike was part of and how much was paid for it. In `Sale`, `SaleID` determines the customer and the date. Splitting the data this way keeps all four dependencies. The join is lossless because each item matches exactly one sale by `SaleID`. Both tables meet BCNF, and therefore 3NF, because every nontrivial functional dependency within each table has a superkey on its left side.

For the 4NF example, suppose the shop tracks which technicians are authorised to service each model. In `ModelActivity(ModelID, BikeID, TechnicianID)`, the list of authorised technicians is independent of the list of bikes for that model. A model with two bikes and two authorised technicians would need four rows to record all the combinations.
This gives two nontrivial multivalued dependencies, `ModelID ↠ BikeID` and `ModelID ↠ TechnicianID`. Since `ModelID` is not a superkey, the relation violates 4NF. Splitting it into model–bike pairs and model–technician pairs lets the shop record each fact once. In the actual `MaintenanceRecord` table, the technician identifies who performed a particular repair on a particular bike. Splitting those facts apart would lose that connection.

This analysis covers the sales tables and one 4NF example. I would review the dependencies in the remaining tables at the start of the next sprint.
