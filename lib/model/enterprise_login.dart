/// BOC: Enterprise Login Model Class
/// PURPOSE: To get the details of the enterprise login.
/// BY: Anurag Chauhan ON 22-04-2024
/// PM ID: ----

class EnterpriseLogin {
  int id;
  String enterpriseId;
  String enterpriseName;
  String emailId;
  String subscriptionPlatform;
  String createdDate;
  String modifiedDate;

  EnterpriseLogin({
    required this.id,
    required this.enterpriseId,
    required this.enterpriseName,
    required this.emailId,
    required this.subscriptionPlatform,
    required this.createdDate,
    required this.modifiedDate,
  });

  factory EnterpriseLogin.fromJson(Map<String, dynamic> json) {
    return EnterpriseLogin(
      id: json['id'] ?? 0,
      enterpriseId: json['enterpriseId']?? '',
      enterpriseName: json['enterpriseName'] ?? '',
      emailId: json['emailId'] ?? '',
      subscriptionPlatform: json['subscription_platform'] ?? '',
      createdDate: json['created_date'] ?? '',
      modifiedDate: json['modified_date'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'enterpriseId': enterpriseId,
      'enterpriseName': enterpriseName,
      'emailId': emailId,
      'subscription_platform': subscriptionPlatform,
      'created_date': createdDate,
      'modified_date': modifiedDate,
    };
  }
}

/// EOC: Enterprise Login Model Class