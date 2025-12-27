import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:settings_ui/settings_ui.dart';


/// BOC: Settings Page
/// PURPOSE: To show the settings page
/// BY: Anurag Chauhan ON 16-05-2024
/// PM ID: 148845
class SettingsPage extends StatefulWidget {
  static const route = 'settings_page';
  @override
  _SettingsPageState createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // bool _compatibilityMode = true;
  // bool _showCompatibilityPopup = true;
  // //bool _exampleSwitch = false;
  // bool _torchMode = false;
  String _selectedLanguage = 'en';
  String _selectedDateFormat = 'MM-dd-yyyy';
  String _selectedTimeFormat = 'HH:mm';
  bool _showScannableMessage = true;
  bool _showUniqueMessage = true;
  LocalSharedPreference prefs = LocalSharedPreference();


  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  _loadPreferences() async {

     //  _compatibilityMode = true;
     //  _showCompatibilityPopup = true;
     // // _exampleSwitch = false;
     //  _torchMode = await prefs.getTorchMode();
      _selectedLanguage = 'en';
      _selectedDateFormat = 'MM-dd-yyyy';
      _selectedTimeFormat = 'HH:mm';
      _showScannableMessage = await prefs.getShowScannerMessage();
      _showUniqueMessage = await prefs.getShowUniqueMessage();
      setState(() {

      });

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Settings'),
      ),
      body: SettingsList(sections: [
        SettingsSection(
          title: Text('Messages'),
          tiles: [
            SettingsTile.switchTile(
              title: Text('Show Scannable Field Message'),
              leading: Icon(Icons.message),
              onToggle: (bool value) {
                setState(() {
                  _showScannableMessage = value;
                  prefs.setShowScannerMessage(value);
                });
              }, initialValue: _showScannableMessage,
            ),
            SettingsTile.switchTile(
              title: Text('Show Unique Field Value Message'),
              leading: Icon(Icons.message),
              onToggle: (bool value) {
                setState(() {
                  _showUniqueMessage = value;
                  prefs.setShowUniqueMessage(value);
                });
              }, initialValue: _showUniqueMessage,
            ),
          ],
        ),
      ]),
    );
  }

  _selectLanguage(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: Text('Choose a Language'),
          children: <Widget>[
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'en');
              },
              child: Text('English'),
            ),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'es');
              },
              child: Text('Spanish'),
            ),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'fr');
              },
              child: Text('French'),
            ),
          ],
        );
      },
    );

    if (selected != null && selected != _selectedLanguage) {
      setState(() {
        _selectedLanguage = selected;
      });
    }
  }

  _selectDateFormat(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: Text('Choose Date Format'),
          children: <Widget>[
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'MM-dd-yyyy');
              },
              child: Text('MM-dd-yyyy'),
            ),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'dd-MM-yyyy');
              },
              child: Text('dd-MM-yyyy'),
            ),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'yyyy-MM-dd');
              },
              child: Text('yyyy-MM-dd'),
            ),
          ],
        );
      },
    );

    if (selected != null && selected != _selectedDateFormat) {
      setState(() {
        _selectedDateFormat = selected;
      });
    }
  }

  _selectTimeFormat(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: Text('Choose Time Format'),
          children: <Widget>[
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'HH:mm');
              },
              child: Text('24-hour'),
            ),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'hh:mm a');
              },
              child: Text('12-hour'),
            ),
          ],
        );
      },
    );

    if (selected != null && selected != _selectedTimeFormat) {
      setState(() {
        _selectedTimeFormat = selected;

      });
    }
  }
}