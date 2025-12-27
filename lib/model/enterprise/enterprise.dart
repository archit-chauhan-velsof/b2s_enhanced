/// Enterprise model class
/// This class will be used to create the Enterprise object and perform operations on it.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845

class Enterprise {
  String id;
  String enterpriseName;
  String uniqueEnterpriseId;
  String ownerId;
  String ownerName;
  bool hasSubscription;
  String subscriptionPlatform;
  String purchaseSku;
  int numberOfUsers;
  String subscriptionExpiryDate;
  String purchaseToken;
  String createdDate;
  String modifiedDate;

  Enterprise({
    required this.id,
    required this.enterpriseName,
    required this.uniqueEnterpriseId,
    required this.ownerId,
    required this.ownerName,
    required this.hasSubscription,
    required this.subscriptionPlatform,
    required this.purchaseSku,
    required this.numberOfUsers,
    required this.subscriptionExpiryDate,
    required this.purchaseToken,
    required this.createdDate,
    required this.modifiedDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'enterprise_name': enterpriseName,
      'unique_enterprise_id': uniqueEnterpriseId,
      'owner_id': ownerId,
      'owner_name': ownerName,
      'has_subscription': hasSubscription,
      'subscription_platform': subscriptionPlatform,
      'purchase_sku': purchaseSku,
      'number_of_users': numberOfUsers,
      'subscription_expiry_date': subscriptionExpiryDate,
      'purchase_token': purchaseToken,
      'created_date': createdDate,
      'modified_date': modifiedDate,
    };
  }

  Enterprise.fromMap(Map<String, dynamic> map)
      : id = map['id'] ?? "",
        enterpriseName = map['enterprise_name'] ?? "",
        uniqueEnterpriseId = map['unique_enterprise_id'] ?? "",
        ownerId = map['owner_id'] ?? "",
        ownerName = map['owner_name'] ?? "",
        hasSubscription = map['has_subscription'] ?? false,
        subscriptionPlatform = map['subscription_platform'] ?? "",
        purchaseSku = map['purchase_sku'] ?? "",
        numberOfUsers = map['number_of_users'] ?? 0,
        subscriptionExpiryDate = map['subscription_expiry_date'] ?? "",
        purchaseToken = map['purchase_token'] ?? "",
        createdDate = map['created_date'] ?? "",
        modifiedDate = map['modified_date'] ?? "";

  Enterprise copyWith({
    required String id,
    required String enterpriseName,
    required String uniqueEnterpriseId,
    required String ownerId,
    required String ownerName,
    required bool hasSubscription,
    required String subscriptionPlatform,
    required String purchaseSku,
    required int numberOfUsers,
    required String subscriptionExpiryDate,
    required String purchaseToken,
    required String createdDate,
    required String modifiedDate,
  }) {
    return Enterprise(
      id: id,
      enterpriseName: enterpriseName,
      uniqueEnterpriseId: uniqueEnterpriseId,
      ownerId: ownerId,
      ownerName: ownerName,
      hasSubscription: hasSubscription,
      subscriptionPlatform: subscriptionPlatform,
      purchaseSku: purchaseSku,
      numberOfUsers: numberOfUsers,
      subscriptionExpiryDate: subscriptionExpiryDate,
      purchaseToken: purchaseToken,
      createdDate: createdDate,
      modifiedDate: modifiedDate,
    );
  }
}
