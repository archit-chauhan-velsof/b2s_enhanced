import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:barcodetosheet/screen/common/widgets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/constants.dart';

/// BOC: Store
/// PURPOSE: This screen will show the store activity where user can buy the PRO and PRO+ features.
/// BY: Anurag Chauhan ON 10-05-2024
/// PM ID: 148845
class Store extends StatefulWidget {
  static const route = 'store';
  @override
  _StoreState createState() => _StoreState();
}

class _StoreState extends State<Store> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text('Store'),
          leading: Icon(Icons.local_grocery_store_sharp),
        ),
        body: Consumer<InAppBillingProvider>(
          builder: (context, provider, child) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Features',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'PRO++',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'PRO+',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'PRO',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Expanded(
                    child: ListView(
                      children: [
                        buildStoreFeatureRow(kNoAds,kCheckIcon, kCheckIcon, kCheckIcon),
                        buildStoreFeatureRow(kUnlimitedSheets,kCheckIcon, kCheckIcon, kCheckIcon,),
                        buildStoreFeatureRow(kUnlimitedEntries,kCheckIcon, kCheckIcon, kCheckIcon),
                        buildStoreFeatureRow(kRestrictBlank,kCheckIcon, kCheckIcon, kRemoveIcon),
                        buildStoreFeatureRow(kNumericValidation,kCheckIcon, kCheckIcon, kRemoveIcon),
                        buildStoreFeatureRow(kRadioButtons,kCheckIcon, kCheckIcon, kRemoveIcon),
                        buildStoreFeatureRow(kDropdown,kCheckIcon, kCheckIcon, kRemoveIcon),
                        buildStoreFeatureRow(kImport,kCheckIcon, kCheckIcon, kRemoveIcon),
                        buildStoreFeatureRow(kSheetsFromTemplates,kCheckIcon, kCheckIcon, kRemoveIcon),
                        // Feature listing for calculated field. By Archit on 18-12-2025
                        buildStoreFeatureRow(kCalculatedFieldFeature,kCheckIcon, kRemoveIcon, kRemoveIcon),
                      ],
                    ),
                  ),
                  if (provider.products.isNotEmpty) ...[
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Container(),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(provider.products.length > 3 ? provider.products[3].priceString : ''),
                        ),
                        Expanded(
                          flex: 1,
                          child: Column(
                            children: [
                              Text(
                                provider.products.length > 2 ? provider.products[2].priceString : '',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              SizedBox(
                                height: 5.0,
                              ),
                              Text(provider.products.length > 1 ? provider.products[1].priceString : ''),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(provider.products.length > 4 ? provider.products[4].priceString : ''),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Container(),
                        ),
                        Expanded(
                          flex: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: provider.isProPlusUser ? Colors.grey : Colors.green,
                              ),
                              onPressed: provider.isProPlusUser
                                  ? null
                                  : () {
                                if (provider.products.isNotEmpty) {
                                  provider.buy(provider.products[3]);
                                }
                              },
                              child: Text(provider.isProPlusPlusUser ? 'Pro++ User' : 'Buy',style: TextStyle(fontSize: 10),),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: provider.isProPlusUser ? Colors.grey : Colors.green,
                              ),
                              onPressed: provider.isProPlusUser
                                  ? null
                                  : () {
                                if (provider.products.isNotEmpty) {
                                  provider.buy(provider.products[1]);
                                }
                              },
                              child: Text(provider.isProPlusUser ? 'Pro+ User' : 'Buy',style: TextStyle(fontSize: 10),),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: provider.isProUser ? Colors.grey : Colors.green,
                              ),
                              onPressed: provider.isProUser
                                  ? null
                                  : () {
                                if (provider.products.length > 4) {
                                  provider.buy(provider.products[4]);
                                }
                              },
                              child: Text(provider.isProUser ? 'Pro User' : 'Buy',style: TextStyle(fontSize: 10),),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// EOC: Store
