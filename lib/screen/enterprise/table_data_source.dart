import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

import '../../model/enterprise/enterprise_columns.dart';

/// BOC: DataSource for Enterprise Sheet
/// PURPOSE: This class is used to create the data source for the enterprise sheet.
/// BY: Anurag Chauhan ON 3-06-2024
/// TASK ID: 148845
/// [dataEntries] is the list of data entries.
/// [fetchedColumns] is the list of fetched columns.
/// [context] is the context of the screen.
/// [updateAt] is the list of updated at.
/// [updateBy] is the list of updated by.
class DataSource extends DataGridSource {
  DataSource({required this.dataEntries, required this.fetchedColumns, required this.context, required this.updateAt, required this.updateBy}) {
    buildDataGridRows();
  }

  List<List<String>> dataEntries;
  List<EnterpriseSheetColumns> fetchedColumns;
  List<DataGridRow> dataGridRows = [];
  List<String> updateBy = [];
  List<String> updateAt = [];
  BuildContext context;

  void buildDataGridRows() {
    dataGridRows = dataEntries.map<DataGridRow>((entry) {
      return DataGridRow(cells: [
        DataGridCell(columnName: 'Updated By', value: '${updateBy[dataEntries.indexOf(entry)]}\n${updateAt[dataEntries.indexOf(entry)]}'),
        DataGridCell<String>(columnName: 'S. No.', value: (dataEntries.indexOf(entry) + 1).toString()),
        ...entry.asMap().entries.map<DataGridCell<String>>((e) {
          return DataGridCell<String>(columnName: fetchedColumns[e.key].columnName, value: e.value);
        }).toList(),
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
            child: Text(
              e.value.toString(),
              style: TextStyle(
                color: e.columnName == 'Updated By' ? Colors.red : null,
              ),
            ),
          );
        }).toList());
  }

  int get rowCount => dataEntries.length; // Return the number of rows

  Object? getValue(RowColumnIndex rowColumnIndex) {
    return dataEntries[rowColumnIndex.rowIndex][rowColumnIndex.columnIndex];
  }

  void setValue(RowColumnIndex rowColumnIndex, Object? value) {
    dataEntries[rowColumnIndex.rowIndex][rowColumnIndex.columnIndex] = value.toString();
    buildDataGridRows();
    notifyListeners();
  }

  Object? getCellValue(String value) {
    return dataEntries.where((element) => element.contains(value));
  }


  @override
  void dispose() {
    super.dispose();
  }
}
