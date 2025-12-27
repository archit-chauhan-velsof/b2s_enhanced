import 'dart:io' show Platform;
import 'package:barcodetosheet/common/common_methods.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../helper/local_shared_preferences.dart';
import '../../provider/in_app_billing_provider.dart';

/// BOC: Subscription Payment
/// PURPOSE: This screen will show the subscription payment screen for the enterprise.
/// BY: Anurag Chauhan ON 29-05-2024
/// PM ID: 148845
/// [products] is the list of products.
/// [onProductSelected] is the callback when the product is selected.
class SubscriptionPayment extends StatefulWidget {
  final List<StoreProduct> products;
  final Function(StoreProduct)? onProductSelected;

  const SubscriptionPayment({
    Key? key,
    required this.products,
    this.onProductSelected,
  }) : super(key: key);

  @override
  State<SubscriptionPayment> createState() => _SubscriptionPaymentState();
}

class _SubscriptionPaymentState extends State<SubscriptionPayment> with SingleTickerProviderStateMixin {
  int initialIndex = 0;
  Function(StoreProduct)? _onProductSelected;
  List<StoreProduct> _products = [];
  bool _isLoading = false;
  late AnimationController _animationController;
  late Animation<double> _animation;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _onProductSelected = widget.onProductSelected;
    _products = widget.products;
    
    // Setup animation controller
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    
    _animationController.forward();
    
    final activeProducts = Provider.of<InAppBillingProvider>(context, listen: false).activePurchasedProducts;
    for (int i = 0; i < _products.length; i++) {
      if (activeProducts.contains(_products[i].identifier.split(':').first)) {
        initialIndex = i;
        _currentIndex = i;
        break;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if(_isLoading) {
          return false;
        }
        return true;
      },
      child: SafeArea(
        child: Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF2C3E50),
                  Color(0xFF1A2530),
                ],
              ),
            ),
            child: Column(
              children: [
                if(widget.onProductSelected == null)
                  _buildHeader(),
                if (_isLoading && widget.onProductSelected == null)
                  LinearProgressIndicator(
                    color: Colors.amber,
                    backgroundColor: Colors.amber.withOpacity(0.3),
                  ),
                SizedBox(height: 20),
                Text(
                  'Choose Your Enterprise Plan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Unlock premium features for your team',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                    letterSpacing: 0.3,
                  ),
                ),
                SizedBox(height: 30),
                Expanded(
                  child: CarouselSlider.builder(
                    itemCount: _products.length,
                    itemBuilder: (context, index, realIndex) {
                      final activeProducts = Provider.of<InAppBillingProvider>(context, listen: false).activePurchasedProducts;
                      bool isSubscribed = activeProducts.contains(_products[index].identifier.split(':').first);
                      return AnimatedBuilder(
                        animation: _animation,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: index == _currentIndex ? 1.0 : 0.9,
                            child: _buildProductCard(context, _products[index], isSubscribed),
                          );
                        },
                      );
                    },
                    options: CarouselOptions(
                      height: 450,
                      aspectRatio: 16/9,
                      viewportFraction: 0.75,
                      initialPage: initialIndex,
                      enableInfiniteScroll: false,
                      reverse: false,
                      autoPlay: false,
                      enlargeFactor: 0.3,
                      enlargeCenterPage: true,
                      scrollDirection: Axis.horizontal,
                      onPageChanged: (index, reason) {
                        setState(() {
                          _currentIndex = index;
                          _animationController.reset();
                          _animationController.forward();
                        });
                      },
                    ),
                  ),
                ),
                SizedBox(height: 20),
                _buildPageIndicator(),
                SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        _products.length,
        (index) => Container(
          width: 10,
          height: 10,
          margin: EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _currentIndex == index 
                ? Colors.amber 
                : Colors.white.withOpacity(0.3),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF3498DB),
            Color(0xFF2980B9),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.workspace_premium,
              size: 70,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 15),
          Text(
            'Enterprise Subscription',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Powerful tools for your business',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, StoreProduct product, bool isSubscribed) {
    final int userCount = extractIntFromString(product.title);
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            spreadRadius: 1,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            _buildProductHeader(product),
            Expanded(
              child: _buildProductDetails(context, product),
            ),
            _buildProductFooter(product, isSubscribed),
          ],
        ),
      ),
    );
  }

  Widget _buildProductHeader(StoreProduct product) {
    final int userCount = extractIntFromString(product.title);
    String planName = "";
    
    if (userCount <= 5) {
      planName = "Starter";
    } else if (userCount <= 15) {
      planName = "Business";
    } else {
      planName = "Enterprise";
    }
    
    return Container(
      padding: EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: userCount <= 5 
              ? [Color(0xFF3498DB), Color(0xFF2980B9)]
              : userCount <= 15 
                  ? [Color(0xFF9B59B6), Color(0xFF8E44AD)]
                  : [Color(0xFFE74C3C), Color(0xFFC0392B)],
        ),
      ),
      child: Column(
        children: [
          Text(
            planName,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
          SizedBox(height: 5),
          Text(
            '$userCount Users',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductDetails(BuildContext context, StoreProduct product) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (product.introductoryPrice != null)
              Column(
                children: [
                  _buildPriceTag(
                    "Special Offer",
                    product.defaultOption!.introPhase!.price.formatted,
                    "For the first month",
                    isHighlighted: true,
                  ),
                  SizedBox(height: 8),
                  _buildPriceTag(
                    "Regular Price",
                    product.priceString,
                    "After first month",
                    isHighlighted: false,
                  ),
                ],
              )
            else
              _buildPriceTag(
                "Monthly Price",
                product.priceString,
                "Billed monthly",
                isHighlighted: true,
              ),
            
            SizedBox(height: 12),
            
            // Features list - more compact
            _buildFeatureItem("Unlimited Inventory Sheets", true),
            _buildFeatureItem("Multiple Users", true),
            _buildFeatureItem("Priority Support", true),
            _buildFeatureItem("Data Backup", true),
            _buildFeatureItem("Work Synchronization with other devices", true),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceTag(String label, String price, String sublabel, {required bool isHighlighted}) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      decoration: BoxDecoration(
        color: isHighlighted ? Color(0xFFFFF8E1) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isHighlighted ? Colors.amber : Colors.grey.withOpacity(0.3),
          width: isHighlighted ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isHighlighted ? Colors.amber.shade800 : Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 3),
          Text(
            price,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isHighlighted ? Colors.amber.shade800 : Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 2),
          Text(
            sublabel,
            style: TextStyle(
              fontSize: 11,
              color: isHighlighted ? Colors.amber.shade800.withOpacity(0.7) : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(String feature, bool isIncluded) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isIncluded ? Icons.check_circle : Icons.remove_circle_outline,
            color: isIncluded ? Colors.green : Colors.grey.shade400,
            size: 16,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              feature,
              style: TextStyle(
                fontSize: 13,
                color: isIncluded ? Colors.black87 : Colors.grey.shade500,
                fontWeight: isIncluded ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductFooter(StoreProduct product, bool isSubscribed) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border(
          top: BorderSide(
            color: Colors.grey.shade300,
            width: 1,
          ),
        ),
      ),
      child: isSubscribed
          ? Container(
              padding: EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Currently Subscribed',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          : GestureDetector(
              onTap: () async {
                if (_isLoading) return;
                
                if (_onProductSelected != null) {
                  _onProductSelected!(product);
                } else {
                  try {
                    setState(() {
                      _isLoading = true;
                    });
                    final data = await Purchases.purchaseStoreProduct(product);
                    if (data.activeSubscriptions.isNotEmpty && 
                        data.activeSubscriptions.contains(product.identifier)) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Successfully subscribed to ${product.title}'),
                        backgroundColor: Colors.green,
                      ));
                      final updatedProds = await Provider.of<InAppBillingProvider>(context, listen: false).getSubs();
                      setState(() {
                        _products = updatedProds;
                      });
                      LocalSharedPreference().setNoOfUsers(extractIntFromString(product.title));
                      await _updateEnterprise(product, data);
                    }
                  } catch (e) {
                    setState(() {
                      _isLoading = false;
                    });
                    print(e);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('Subscription failed'),
                      backgroundColor: Colors.red,
                    ));
                  }
                }
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF39C12),
                      Color(0xFFE67E22),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFFF39C12).withOpacity(0.4),
                      spreadRadius: 1,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shopping_cart,
                      color: Colors.white,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Subscribe Now',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _updateEnterprise(StoreProduct product, CustomerInfo data) async {
    try {
      final enterprises = FirebaseDatabase.instance.ref().child('enterprises');
      final enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      final enterpriseSnapshot = await enterprises
          .orderByChild('unique_enterprise_id')
          .equalTo(await LocalSharedPreference().getEnterpriseUniqueId())
          .once();

      final enterpriseData = enterpriseSnapshot.snapshot.value as Map;
      final enterpriseDetails = enterpriseData.values.first;

      final enterprise = {
        'created_date': enterpriseDetails['created_date'],
        'enterprise_name': enterpriseDetails['enterprise_name'],
        'has_subscription': true,
        'id': enterpriseId,
        'modified_date': getCurrentDateTime(),
        'number_of_users': extractIntFromString(product.identifier.split(':').first),
        'owner_id' : await LocalSharedPreference().getAdminEmail(),
        'owner_name': await LocalSharedPreference().getAdminName(),
        'purchase_sku': product.identifier.split(':').first,
        'purchase_token' : await LocalSharedPreference().getPurchaseToken(),
        'subscription_expiry_date' : "",
        'subscription_platform': Platform.operatingSystem == 'android' ? 'Android' : 'iOS',
        'unique_enterprise_id': await LocalSharedPreference().getEnterpriseUniqueId(),
      };
      LocalSharedPreference().setPurchaseSku(product.identifier.split(':').first);
      await enterprises.update({enterpriseId: enterprise});
      LocalSharedPreference().setIsSubscribed(true);
    } finally {
      setState(() {
        _isLoading = false;
      });
      Navigator.pop(context);
    }
  }
}
