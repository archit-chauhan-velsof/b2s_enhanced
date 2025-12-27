import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../common/common_methods.dart';

/// BOC: Custom Form Widget
/// PURPOSE: This is used to create a custom form widget for the Enterprise and Inventory Sheets.
/// BY: Anurag Chauhan ON 23-04-2024
/// TASK ID: 148845
/// [formKey] is the key for the form.
/// [fetchedColumns] is the list of columns fetched from the database.
/// [columnControllers] is the list of controllers for the columns.
/// [selectedField] is the index of the selected field.
/// [setSelectedField] is the function to set the selected field.
/// [columnValues] is the list of values for the columns.
/// [validateFormField] is the function to validate the form field.
class CustomFormWidget extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final List<dynamic> fetchedColumns;
  final List<TextEditingController> columnControllers;
  final List<FocusNode> focusNodes; // Added by Anurag Chauhan on 04-09-2024
  final int selectedField;
  final Function(int) setSelectedField;
  final List<List<String>> columnValues;
  final Function(String, int) validateFormField;
  //BOC: New attributes for scanning mode by Archit on 19-12-2025
  final bool isScanningMode;
  final int? calculatedFieldIndex;
  final int? calculatedFieldDepColumnIndex;
  final Function(String)? onBarcodeScanned;
  final int calculatedFieldRule;
  final String? sheetId;
  final Database? db;
  //EOC: New attributes for scanning mode by Archit on 19-12-2025

  CustomFormWidget({
    required this.formKey,
    required this.fetchedColumns,
    required this.columnControllers,
    required this.focusNodes, // Added by Anurag Chauhan on 04-09-2024
    required this.selectedField,
    required this.setSelectedField,
    required this.columnValues,
    required this.validateFormField,
    //BOC: New attributes in constructor for scanning mode by Archit on 19-12-2025
    this.isScanningMode = false,
    this.calculatedFieldIndex,
    this.calculatedFieldDepColumnIndex,
    this.onBarcodeScanned,
    this.calculatedFieldRule = 0,
    this.sheetId,
    this.db
    //EOC: New attributes in constructor for scanning mode by Archit on 19-12-2025
  });

  @override
  State<CustomFormWidget> createState() => _CustomFormWidgetState();
}

class _CustomFormWidgetState extends State<CustomFormWidget> {
  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: 4,
      child: Container(
        color: Colors.grey[100],
        child: RawScrollbar(
          thumbColor: Theme
              .of(context)
              .primaryColor,
          thumbVisibility: true,
          child: SingleChildScrollView(
            child: Form(
              key: widget.formKey,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: List.generate(
                    widget.fetchedColumns.length,
                        (index) {
                      print("scanning mode: =========================== ${widget.isScanningMode}");
                      print("calculated Fields depends on ${widget.calculatedFieldDepColumnIndex}");
                      // In scanning mode, only show dependent column
                      if (widget.isScanningMode) {
                        if (widget.calculatedFieldDepColumnIndex != null &&
                            index != widget.calculatedFieldDepColumnIndex) {
                          print("returning shrink for index $index ");
                          return const SizedBox.shrink();
                        }
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  '${widget.fetchedColumns[index]!
                                      .columnName}:',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: _buildFormField(context, index),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }


    Widget _buildFormField(BuildContext context, int index) {
    switch (widget.fetchedColumns[index]!.columnType) {
      case 'Text':
      case 'Text - Not Null':
        return _buildTextFormField(index, TextInputType.text, context);
      case 'Number':
      case 'Number - Not Null':
        return _buildTextFormField(index, TextInputType.number, context,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,15}'))
            ]);
      case 'E-mail':
      case 'E-mail (Required)':
        return _buildTextFormField(index, TextInputType.emailAddress, context);
      case 'Web':
      case 'Web (Required)':
        return _buildTextFormField(index, TextInputType.url, context);
      case 'Date (Selectable)':
        return _buildDatePickerFormField(index, context);
      case 'Date':
        return _buildTextFormField(index, TextInputType.datetime, context);
      case 'Date (Auto-Filled)':
        return _buildAutoFilledDateFormField(index, context,
            enabled: widget.fetchedColumns[index]!.isScannable);
      case 'Current Date and Time':
        return _buildAutoFilledDateFormField(index, context,
            enabled: widget.fetchedColumns[index]!.isScannable, isDateTime: true);
      case 'Time (Selectable)':
        return _buildTimePickerFormField(index, context);
      case 'Longitude':
        return _buildGeoLocationFormField(index, context, 'Longitude');
      case 'Latitude':
        return _buildGeoLocationFormField(index, context, 'Latitude');
      case 'Dropdown':
        return _buildDropdownFormField(index, context);
      case 'Radio buttons':
        return _buildRadioGroupFormField(index, context);
      // BOC:  Adding new form field for scanner type to be used in the scanning mode BY Archit on 19-12-2025
      case 'Calculated':
        return _buildCalculatedFormField(index, context);
      // EOC:  Adding new form field for scanner type to be used in the scanning mode BY Archit on 19-12-2025
      default:
        return _buildTextFormField(index, TextInputType.text, context);
    }
  }

  Widget _buildTextFormField(int index, TextInputType keyboardType,
      BuildContext context, {List<TextInputFormatter>? inputFormatters}) {
    return TextFormField(
      controller: widget.columnControllers[index],
      focusNode: widget.focusNodes[index], // Added by Anurag Chauhan on 04-09-2024
      decoration: InputDecoration(
        hintText: 'Enter ${widget.fetchedColumns[index]!.columnName}',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.all(12),
      ),
      style: TextStyle(fontSize: 14),
      validator: (value) {
        return widget.validateFormField(value!, index);
      },
      onTap: widget.fetchedColumns[index]!.isScannable
          ? () async {
        if(widget.columnControllers[index].text.isEmpty) {
          String result = await scanBarcode(context);
          if (result.isNotEmpty) {
            widget.columnControllers[index].text = result;
            //BOC: if in scanning mode, instead of moving focus to next fields auto-submit the barcode and increase the calculated field by Archit on 19-12-2025
            if(widget.isScanningMode && widget.calculatedFieldDepColumnIndex !=null && index == widget.calculatedFieldDepColumnIndex && widget.onBarcodeScanned !=null) {
              widget.onBarcodeScanned!(result);
            }
            else {
              FocusScope.of(context).nextFocus();
            }
            //EOC: if in scanning mode, instead of moving focus to next fields auto-submit the barcode and increase the calculated field by Archit on 19-12-2025
          }
        }
      }
          : () {
        widget.setSelectedField(index);
      },
      /**
       * BOC: onEditingComplete
       * PURPOSE: This is used to move the focus to the next field when the user presses the enter key.
       * BY: Anurag Chauhan ON 04-09-2024
       * TASK ID: 148845
       */
      onEditingComplete: () {
        if(index < widget.columnControllers.length - 1)
        widget.focusNodes[index + 1].requestFocus();
        else{
          widget.focusNodes[index].unfocus();
        }
      },
      /**
       * EOC: onEditingComplete
       */
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
    );
  }

  Widget _buildDatePickerFormField(int index, BuildContext context) {
    return TextFormField(
      controller: widget.columnControllers[index],
      focusNode: widget.focusNodes[index], // Added by Anurag Chauhan on 04-09-2024
      decoration: InputDecoration(
        hintText: 'Enter ${widget.fetchedColumns[index]!.columnName}',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.all(12),
      ),
      keyboardType: TextInputType.datetime,
      style: TextStyle(fontSize: 14),
      validator: (value) {
        return widget.validateFormField(value!, index);
      },
      onTap: widget.fetchedColumns[index]!.isScannable
          ? () async {
        String result = await scanBarcode(context);
        if (result.isNotEmpty) widget.columnControllers[index].text = result;
      }
          : () {
        showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        ).then((value) {
          if (value != null) {
            widget.columnControllers[index].text =
                value.toString().substring(0, 10);
          }
        });
      },
    );
  }

  Widget _buildAutoFilledDateFormField(int index, BuildContext context,
      {bool enabled = true, bool isDateTime = false}) {
    return TextFormField(
      controller: widget.columnControllers[index] =
          TextEditingController(text: getCurrentDateTime()),
      focusNode: widget.focusNodes[index], // Added by Anurag Chauhan on 04-09-2024
      decoration: InputDecoration(
        hintText: 'Enter ${widget.fetchedColumns[index]!.columnName}',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.all(12),
      ),
      style: TextStyle(fontSize: 14),
      validator: (value) {
        return widget.validateFormField(value!, index);
      },
      onTap: widget.fetchedColumns[index]!.isScannable
          ? () async {
        String result = await scanBarcode(context);
        if (result.isNotEmpty) widget.columnControllers[index].text = result;
      }
          : () {
        widget.setSelectedField(index);
      },
      enabled: enabled,
    );
  }

  Widget _buildTimePickerFormField(int index, BuildContext context) {
    return TextFormField(
      controller: widget.columnControllers[index],
      focusNode: widget.focusNodes[index], // Added by Anurag Chauhan on 04-09-2024
      keyboardType: TextInputType.datetime,
      decoration: InputDecoration(
        hintText: 'Enter ${widget.fetchedColumns[index]!.columnName}',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.all(12),
      ),
      style: TextStyle(fontSize: 14),
      validator: (value) {
        return widget.validateFormField(value!, index);
      },
      onTap: widget.fetchedColumns[index]!.isScannable
          ? () async {
        String result = await scanBarcode(context);
        if (result.isNotEmpty) widget.columnControllers[index].text = result;
      }
          : () {
        showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
        ).then((value) {
          if (value != null) {
            widget.columnControllers[index].text = value.format(context);
          }
        });
      },
    );
  }

  Widget _buildGeoLocationFormField(
      int index, BuildContext context, String locationType) {
    return TextFormField(
      controller: widget.columnControllers[index],
      focusNode: widget.focusNodes[index], // Added by Anurag Chauhan on 04-09-2024
      decoration: InputDecoration(
        hintText: 'Enter ${widget.fetchedColumns[index]!.columnName}',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.all(12),
      ),
      keyboardType: TextInputType.number,
      style: TextStyle(fontSize: 14),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,6}'))
      ],
      validator: (value) {
        return widget.validateFormField(value!, index);
      },
      onTap: widget.fetchedColumns[index]!.isScannable
          ? () async {
        String result = await scanBarcode(context);
        if (result.isNotEmpty) widget.columnControllers[index].text = result;
      }
          : () async {
        final result = await fetchLatLong(locationType);
        if (result.contains('Location') || result.contains('Permission')) {
          showSnackBar(context, result);
        } else {
          widget.columnControllers[index].text = result;
        }
      },
    );
  }

  Widget _buildDropdownFormField(int index, BuildContext context) {
    return DropdownButtonFormField(
      isExpanded: true,
      focusNode: widget.focusNodes[index], // Added by Anurag Chauhan on 04-09-2024
      value: widget.columnControllers[index].text.isEmpty
          ? null
          : widget.columnControllers[index].text,
      decoration: InputDecoration(
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12),
      ),
      items: widget.columnValues[index]
          .map((e) => DropdownMenuItem(child: Text(e), value: e))
          .toList(),
      onChanged: (value) {
        setState(() {
          widget.columnControllers[index].text = value.toString();
        });
      },
    );
  }

  Widget _buildRadioGroupFormField(int index, BuildContext context) {
    return Column(
      children: widget.columnValues[index].map((e) {
        return Row(
          children: [
            Radio(
              value: e,
              focusNode: widget.focusNodes[index], // Added by Anurag Chauhan on 04-09-2024
              groupValue: widget.columnControllers[index].text,
              onChanged: (value) {
                setState(() {
                  widget.columnControllers[index].text = value.toString();
                });
              },
            ),
            Text(e, style: TextStyle(fontSize: 14)),
          ],
        );
      }).toList(),
    );
  }
  // BOC: Form field for calculated type by Archit on 19-12-2025
  Widget _buildCalculatedFormField(int index, BuildContext context) {
    // In scanning mode, hide calculated field
    if (widget.isScanningMode) {
      return SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.columnControllers[index],
          focusNode: widget.focusNodes[index],
          decoration: InputDecoration(
            hintText: 'Enter ${widget.fetchedColumns[index]!.columnName}',
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.all(12),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,15}'))
          ],
          style: TextStyle(fontSize: 14),
          validator: (value) {
            return widget.validateFormField(value!, index);
          },
        ),
        SizedBox(height: 4),
        Text(
          'Calculated Field. Set initial value.',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
// EOC: Form field for calculated type by Archit on 19-12-2025
}
