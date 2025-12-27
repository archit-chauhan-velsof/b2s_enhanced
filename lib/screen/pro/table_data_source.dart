import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

import '../../database/table_inventory_sheets_columns.dart';

/// BOC: DataSource for Inventory Sheet
/// PURPOSE: This class is used to create the data source for the inventory sheet.
/// BY: Anurag Chauhan ON 3-06-2024
/// TASK ID: 148845
/// [dataEntries] is the list of data entries.
/// [fetchedColumns] is the list of fetched columns.
class DataSource extends DataGridSource {
  DataSource({required this.dataEntries, required this.fetchedColumns}) {
    buildDataGridRows();
  }

  List<List<String>> dataEntries;
  List<InventorySheetColumn> fetchedColumns;
  List<DataGridRow> dataGridRows = [];

  void buildDataGridRows() {
    dataGridRows = dataEntries.map<DataGridRow>((entry) {
      return DataGridRow(cells: [
        DataGridCell<String>(columnName: 'S. No.', value: (dataEntries.indexOf(entry) + 1).toString()),
        ...List.generate(entry.length, (index) {
          String columnName = index < fetchedColumns.length 
              ? fetchedColumns[index].columnName 
              : 'Column ${index + 1}';
          return DataGridCell<String>(
            columnName: columnName,
            value: entry[index],
          );
        }),
      ]);
    }).toList();
  }

  @override
  List<DataGridRow> get rows => dataGridRows;

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    return DataGridRowAdapter(
        cells: row.getCells().map<Widget>((e) {
          return Container(
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.all(8.0),
            child: Text(e.value.toString()),
          );
        }).toList());
  }

  Object? getValue(RowColumnIndex rowColumnIndex) {
    if (rowColumnIndex.rowIndex < dataEntries.length && 
        rowColumnIndex.columnIndex < dataEntries[rowColumnIndex.rowIndex].length) {
      return dataEntries[rowColumnIndex.rowIndex][rowColumnIndex.columnIndex];
    }
    return '';
  }

  void setValue(RowColumnIndex rowColumnIndex, Object? value) {
    if (rowColumnIndex.rowIndex < dataEntries.length && 
        rowColumnIndex.columnIndex < dataEntries[rowColumnIndex.rowIndex].length) {
      dataEntries[rowColumnIndex.rowIndex][rowColumnIndex.columnIndex] = value.toString();
      buildDataGridRows();
      notifyListeners();
    }
  }
}
