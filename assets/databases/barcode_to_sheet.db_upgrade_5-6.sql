ALTER TABLE 'table_inventory_sheets' ADD
"google_sheet_id" TEXT DEFAULT "";

CREATE TABLE 'table_inventory_sheets_offline_rows' (
"_id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
"google_sheet_id" TEXT NOT NULL,
"sheet_id" INTEGER NOT NULL,
"row_id" INTEGER NOT NULL,
"row_data" TEXT NOT NULL);