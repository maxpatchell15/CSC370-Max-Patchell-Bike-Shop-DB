# Sprint 3/Final Analysis
## Sale consistency and recorded prices
The existing checks reject negative prices and require battery capacity to be greater than zero. The Sale table currently has no status column. I would add draft and completed as possible statuses. A sale could only be marked complete if SaleItem contains at least one bike with the same SaleID. Once a sale is complete, its last bike could not be removed or moved to another sale. I would lock the Sale row while changing its status or items so that two people could not change the same sale at the same time.

The price trigger only runs on UPDATE. A user with permission to delete and insert sale items can therefore replace an item with one that has a different PricePaid. In section 1 of sales.sql, I replaced the row for bike 1. The recorded price went from 10,000.36 to 10,001.36. After the rollback, it was back to 10,000.36. I would give checkout staff permission to record sales and keep corrections to past sales as a separate authorised task.

I chose READ COMMITTED because the stock lookup should only show a bike as sold after the sale is committed. In section 2, connection B counted 0 rows for bike 2 before connection A committed and 1 afterwards. If two people try to sell the same bike, the primary key on SaleItem.BikeID prevents both sales from recording it.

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
Assume one page per B+ tree node, an empty cache, and three levels in the tree. The leaves are linked, and the index contains everything needed for the lookup. I counted only index pages.

For an exact lookup where the match is in one leaf, MySQL would read the root, one internal node, and the leaf. That takes 3 page reads. A range covering three consecutive leaves follows the same path to the first leaf, then reads two more leaves, for 5 reads in total. If many entries have the same date, even a lookup for one date can cross a leaf boundary.

An insert into a leaf with room takes 3 reads and 1 write. If the rightmost leaf splits and its parent has room, the lookup still takes 3 reads. The split writes the original leaf, the new leaf, and the parent, for 6 I/Os in total. This excludes allocation and logging.

In Sprint 2, without the index, the table scan read 10,000 rows and took 4.03 ms. With the date index, MySQL used a covering index lookup to count the 27 matching entries in 0.0567 ms. Those timings came from one run. The page counts above come from the example tree. The EXPLAIN ANALYZE output did not measure disk page reads.

## Two Plans for November Purchasers (queries.sql, 11b)
1. Join Customer to Sale on CustomerID, join SaleItem on SaleID, then filter by November.
2. Filter Sale by November, join Customer on CustomerID, then join SaleItem on SaleID.

Both plans select distinct customer IDs and names and sort by customer ID. The date filter only uses Sale.SaleDate, so applying it before these inner joins returns the same customers. In the original sample, 3 of the 4 sales are in November. Filtering first sends only those 3 sales into the first join and skips the October sale and its two items.

## Sales Table Normalisation

I started with one row per bike sold in R(BikeID, SaleID, CustomerID, SaleDate, PricePaid). Each bike can only be sold once, so BikeID tells me which sale it belongs to and what the customer paid for that bike. A sale can include several bikes, but it has one customer and one date.

My minimal basis is BikeID -> SaleID, BikeID -> PricePaid, SaleID -> CustomerID and SaleID -> SaleDate. Each rule gives one value, and removing any rule loses information. For example, if I take out BikeID -> PricePaid, none of the other rules determine the paid price. The customer can be found from the bike by following its SaleID, so a separate rule would be redundant.

BikeID is the only candidate key for the combined table. If someone buys two bikes in one sale, both rows would contain the same SaleID and date. This violates 3NF because SaleID determines SaleDate, even though SaleID can appear on several rows and SaleDate is outside the candidate key.

In the schema, Sale stores the customer and date once per sale. SaleItem stores the SaleID and PricePaid for each bike. Joining on SaleID recovers the original rows because each sale item belongs to exactly one sale. The split is lossless and preserves all four dependencies. Both tables meet BCNF, and therefore 3NF, because the dependencies in each table follow from its key.

For 4NF, I looked at what would happen if the shop kept a list of technicians authorised to service each model. Say the shop has two bikes of the same model and two technicians authorised for it. In a table with ModelID, BikeID and TechnicianID, I would need four rows to list every combination. Buying a third bike would mean adding two more rows even though the list of authorised technicians stayed the same.

The two independent lists give the multivalued dependencies ModelID -> BikeID and ModelID -> TechnicianID. ModelID alone cannot identify a row, so putting both lists in one table violates 4NF. I would keep the bikes for each model in one table and the technicians authorised for each model in another. MaintenanceRecord shows who actually worked on a particular bike. For that record I need to keep the technician and the bike together.

Next sprint I would start by checking the keys and dependencies in the rest of the schema.
