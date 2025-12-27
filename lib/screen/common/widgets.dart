import 'package:flutter/material.dart';

/// BOC: buildStoreFeatureRow
/// PURPOSE: This method is used to build the store feature row.
/// BY: Anurag Chauhan ON 10-05-2024
/// TASK ID: 148845
Widget buildStoreFeatureRow(String title, Icon icon1, Icon icon2,Icon icon3) { //Added one more icon param for pro++ by Archit on 18-12-2025
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 16.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 2,
          child: Text(title),
        ),
        Expanded(flex: 1, child: icon1),
        Expanded(flex: 1, child: icon2),
        Expanded(
          flex: 1,
          child: icon3,
        ),
      ],
    ),
  );
}

/// BOC: buildFeatureRow
/// PURPOSE: This method is used to build the feature row.
/// BY: Anurag Chauhan ON 10-05-2024
/// TASK ID: 148845
Widget buildFeatureRow(Icon icon, String title) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 16.0),
    child: Row(
      children: [
        Expanded(
          flex: 1,
          child: icon,
        ),
        Expanded(
          flex: 7,
          child: Text(title),
        ),
      ],
    ),
  );
}

/// BOC: CustomButton
/// PURPOSE: This is a custom button widget.
/// BY: Anurag Chauhan ON 10-05-2024
/// TASK ID: 148845
/// [icon] is the icon for the button.
/// [text] is the text for the button.
/// [onTap] is the callback when the button is pressed.
class CustomButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  const CustomButton({
    Key? key,
    required this.icon,
    required this.text,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColorLight,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.5),
              spreadRadius: 1,
              blurRadius: 1,
              offset: Offset(0, 1), // changes position of shadow
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20,),
            SizedBox(width: 10),
            Text(
              text,
              style: TextStyle(color: Colors.black),
            ),
          ],
        ),
      ),
    );
  }
}

/// BOC: CustomTextFormField
/// PURPOSE: This is a custom text form field widget.
/// BY: Anurag Chauhan ON 10-05-2024
/// TASK ID: 148845
/// [controller] is the controller for the text form field.
/// [labelText] is the label text for the text form field.
/// [isObscure] is used to obscure the text.
/// [validationMessage] is the validation message for the text form field.
/// [isEmail] is used to check if the text is an email or not.
/// [isId] is used to check if the text is an id or not.
class CustomTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final bool isObscure;
  final String validationMessage;
  final bool isEmail;
  final bool isId;

  const CustomTextFormField({
    Key? key,
    required this.controller,
    required this.labelText,
    this.isObscure = false,
    this.isEmail = false,
    this.isId = false,
    required this.validationMessage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: labelText),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return validationMessage;
        }
        if (isEmail) {
          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
            return 'Please enter a valid email';
          }
        }
        return null;
      },
      onEditingComplete: () {
        FocusScope.of(context).nextFocus();
      },
      obscureText: isObscure,
    );
  }
}

Widget noSheetFound(String message) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.white, width: 1.0),
            borderRadius: BorderRadius.circular(100.0),
          ),
          child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Icon(
                Icons.edit_document,
                size: 150,
                color: Colors.black12,
              )
          ),
        ),
        SizedBox(height: 16.0),
        Text(message, style: TextStyle(fontSize: 20), textAlign: TextAlign.center,),
        SizedBox(height: 16.0),
        Text('Click on Add Icon to Add New Sheet'),
        SizedBox(height: 48.0),
      ],
    ),
  );
}

/// BOC: Widget to show Progress Indicator with message
/// PURPOSE: It will show the progress indicator with the message.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
Widget showProgressIndicator(String message) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text(message),
      ],
    ),
  );
}
