# Hypothetical Sprint 4 Plan

In a further two weeks I would focus on preserving sale history and resolving the design questions raised by the TA/Client.

| When | Current limitation and course goal | Evidence I would collect |
|---|---|---|
| Week 1 | The update trigger leaves a delete-and-reinsert path. Build a checkout operation that commits a sale and its items together, enforces the completed-sale rule and limits ordinary staff to permitted operations. This extends Back-end Engineering Levels 1 and 2 and applies least privilege from security engineering. | A valid checkout commits. An empty checkout and a duplicate bike leave no partial sale. Two sessions attempt the same bike and exactly one succeeds. Staff can use the inventory view but cannot replace a recorded item. Revoke access and repeat the view test. Reconstruct one interrupted checkout from a log and compare with the expected rows. |
| Week 1, first task | Extend the worked sales analysis to the remaining tables to develop Data Modelling Levels 2 and 3 by identifying dependencies and deciding whether a decomposition improves the design. | List candidate keys and a minimal dependency basis for each remaining table. Check 3NF and 4NF against the business rules and document projected dependencies for any proposed split. Record whether the analysis justifies a schema change. |
| Week 2 | The date-index result covers a single date. Build on the index choice from Data Analytics Level 3 by applying Level 4 query-plan analysis and algorithms coursework to a wider sales report. | Compare a day and a month. Predict lookup and range page reads and insertion cost with a leaf split. Draw equivalent plans with the date filter above and below the join. Use EXPLAIN ANALYZE to compare predicted and observed row counts and explain one difference. |

To assess my own progress, I would predict the results before each run and ask a friend/student/TA to reproduce them from a fresh database using only the repository.
