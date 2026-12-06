# BidNile Online Auctions — Technical Notes & Answers

## 1. Your 4 schemas, their tables, and why
To avoid dumping all tables into `dbo` and to mirror real-world domain boundaries (Bounded Contexts), the database is split into **4 logical schemas**:
1. **`Identity`** (`City`, `Member`, `Wallet`): Owns user registration, identity verification, geographical locations, referrals, and user financial balances.
2. **`Operations`** (`Warehouse`, `Employee`): Owns physical storage locations, warehouse capacities, GPS coordinates, and internal staff assignments/management.
3. **`Catalogue`** (`Category`, `Item`, `ItemPhoto`): Owns the merchandising hierarchy, listed second-hand items, JSON specifications, inspection records, and item media.
4. **`marketplace`** (`Auction`, `Bid`, `AuctionFollower`): Owns the core bidding engine, timed auction lifecycles, high-volume bids, and user engagement.

---

## 2. Relationship types in BidNile and how they were mapped
* **1:1 Relationship (`Member` ↔ `Wallet`, and `Employee` ↔ `Warehouse` Manager):**
  * *Member & Wallet:* Mapped using Shared Primary Key (`Wallet.MemberId` is both `PK` and `FK` referencing `Member.MemberId`), guaranteeing every wallet belongs to one member and no member has two wallets.
  * *Warehouse Manager:* Mapped by placing `ManagerEmployeeId` inside `Operations.Warehouse` with a `UNIQUE` constraint (`UQ_Warehouse_ManagerEmployeeId`), ensuring an employee manages at most one warehouse.
* **1:N Relationship (e.g., `Country` → `City`, `City` → `Member`, `Member` → `Item` as Seller, `Item` → `Auction`, `Auction` → `Bid`):**
  * Mapped by placing the parent's Primary Key as a Foreign Key column on the "Many" (child) table.
* **M:N Relationship (`Member` ↔ `Auction` via `AuctionFollower`):**
  * Mapped using a junction/bridge table (`AuctionFollower`) with a composite Primary Key `(MemberId, AuctionId)` and two FKs referencing `Member` and `Auction`, plus `FollowedAt` as a relationship attribute.
* **Recursive (Self-Referencing) Relationship (`Member` referrals & `Category` tree):**
  * *Member Referrals:* `InvitedByMemberId` in `IdentityAccess.Member` references `Member.MemberId` (nullable, with a `CHECK` preventing self-invitation).
  * *Category Hierarchy:* `ParentCategoryId` in `Catalog.Category` references `Category.CategoryId` (nullable for top-level categories like Vehicles and Electronics).
* **Circular Relationship (`Operations.Warehouse` ↔ `Operations.Employee`):**
  * Every `Employee` works in one `Warehouse` (`Employee.WarehouseId` → `Warehouse.WarehouseId`), while every `Warehouse` is managed by one `Employee` (`Warehouse.ManagerEmployeeId` → `Employee.EmployeeId`).
* **Weak Entity (`Catalog.ItemPhoto`):**
  * A photo has no independent identity without its item. Mapped with a composite Primary Key `(ItemId, Position)` where `ItemId` is an FK with `ON DELETE CASCADE` so photos disappear automatically when their parent item is deleted.

---

## 3. Data Type Justifications
* **`UNIQUEIDENTIFIER` (GUID) for `Member`:** Mobile apps generate member IDs offline/client-side before hitting the server. Using `UNIQUEIDENTIFIER` with `NEWSEQUENTIALID()` as a server fallback prevents ID collisions across distributed clients without relying on sequential server-side counters.
* **`BIGINT` for `Bid`:** `INT` maxes out at ~2.14 billion (`2,147,483,647`). Since BidNile expects hundreds of millions of bids per year and will cross 2.1 billion within a few years, `BIGINT` (up to ~9.22 quintillion) prevents primary key overflow.
* **`FLOAT` for GPS vs. `DECIMAL` for Money:** GPS latitude/longitude coordinates come from map providers as approximate floating-point measurements where minor binary rounding is acceptable. Financial balances, prices, and bids require exact base-10 arithmetic with zero rounding drift, making `DECIMAL(12,2)` mandatory.
* **`DATETIMEOFFSET` for `Auction`:** Auctions run across multiple time zones (Cairo `+02:00`, Riyadh `+03:00`, Dubai `+04:00`). `DATETIMEOFFSET` stores both the exact UTC instant and the local time-zone offset so start/end times are unambiguous across regions.

---

## 4. Why can't the circular relationship be created inside `CREATE TABLE`?
In SQL Server, a `FOREIGN KEY` constraint can only reference a table that **already exists** in the database catalog. Because `Warehouse` references `Employee` (`ManagerEmployeeId`) and `Employee` references `Warehouse` (`WarehouseId`), whichever table is created first cannot define its foreign key inline inside `CREATE TABLE` because the second table does not exist yet. Therefore, at least one (or both, as done in Task 3.1) must be added afterward via `ALTER TABLE ... ADD CONSTRAINT`.

---

## 5. The order you filled the tables in, and why
Because Foreign Keys are active before data insertion, parent tables must always be populated before child tables, and circular dependencies require inserting `NULL` first and updating afterward:
1. `IdentityAccess.Country` (no FKs)
2. `IdentityAccess.City` (depends on `Country`)
3. `IdentityAccess.Member` (insert root members with `InvitedByMemberId = NULL` first, then invited members referencing them)
4. `IdentityAccess.Wallet` (depends on `Member`)
5. `Operations.Warehouse` (insert with `ManagerEmployeeId = NULL` first to break the circular dependency with `Employee`)
6. `Operations.Employee` (depends on `Member` and `Warehouse`)
7. Update `Operations.Warehouse.ManagerEmployeeId` to assign managers now that `Employee` rows exist
8. `Catalog.Category` (insert top-level categories with `ParentCategoryId = NULL` first, then subcategories)
9. `Catalog.Item` (depends on `Member`, `Category`, `Warehouse`, and `Employee`)
10. `Catalog.ItemPhoto` (depends on `Item`)
11. `Sales.Auction` (depends on `Item`)
12. `Sales.Bid` (depends on `Auction` and `Member`)
13. `Marketing.AuctionFollower` (depends on `Member` and `Auction`)

---

## 6. The errors in 3.6 and 3.11, and how you fixed them
* **Error in 3.6 (`ALTER COLUMN MaxItems SMALLINT`):** SQL Server throws an error (`The object 'CK_Warehouse_Capacity' is dependent on column 'Capacity'`) because a `CHECK` constraint references the column whose data type is being altered. **Fix:** Drop `CK_Warehouse_Capacity` first, alter `MaxItems` to `SMALLINT NOT NULL`, and re-add `CK_Warehouse_MaxItems CHECK (MaxItems > 0 AND MaxItems <= 30000)`.
* **Error in 3.11 (`DROP COLUMN IsVerified`):** SQL Server throws an error (`The object 'DF_Member_IsVerified' is dependent on column 'IsVerified'`) because a `DEFAULT` constraint is bound to the column. **Fix:** Drop `DF_Member_IsVerified` first using `ALTER TABLE ... DROP CONSTRAINT`, then execute `ALTER TABLE ... DROP COLUMN IsVerified`.
