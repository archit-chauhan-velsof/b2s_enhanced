import 'dart:convert';

/// BOC: User Model Class
/// PURPOSE: To get the information of the user.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
class User {
  String id;
  String userType;
  String userName;
  String emailId;
  String enterpriseId;
  String enterpriseName;
  String password;
  String createdDate;
  String modifiedDate;

  User({
    this.id = '',
    this.userType = '',
    this.userName = '',
    this.emailId = '',
    this.enterpriseId = '',
    this.enterpriseName = '',
    this.password = '',
    this.createdDate = '',
    this.modifiedDate = '',
  });

  // Convert a User object to a map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_type': userType,
      'user_name': userName,
      'email_id': emailId,
      'enterprise_id': enterpriseId,
      'enterprise_name': enterpriseName,
      'password': password,
      'created_date': createdDate,
      'modified_date': modifiedDate,
    };
  }

  // Create a User object from a map.
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] ?? "",
      userType: map['user_type'] ?? "",
      userName: map['user_name'] ?? "",
      emailId: map['email_id'] ?? "",
      enterpriseId: map['enterprise_id'] ?? "",
      enterpriseName: map['enterprise_name'] ?? "",
      password: map['password'] ?? "",
      createdDate: map['created_date'] ?? "",
      modifiedDate: map['modified_date'] ?? "",
    );
  }

  // Convert a User object to a JSON string.
  String toJson() => json.encode(toMap());

  // Create a User object from a JSON string.
  factory User.fromJson(String source) => User.fromMap(json.decode(source));
}
