CREATE TABLE 'table_inventory_sheets' (
"_id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
"sheet_name" TEXT,
"created_date" TEXT,
"modified_date" TEXT);
CREATE TABLE 'table_inventory_sheets_columns' (
"_id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
"sheet_id" INTEGER NOT NULL,
"column_name" TEXT,
"column_type" TEXT,
"created_date" TEXT,
"modified_date" TEXT);
CREATE TABLE 'table_inventory_sheets_columns_type' (
"_id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT ,
"column_id" INTEGER NOT NULL,
"column_value" TEXT,
"isDefault" INTEGER,
"update_flag" INTEGER,
"created_date" TEXT,
"modified_date" TEXT);