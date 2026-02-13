import 'package:mobile_skripsi/models/user_model.dart';

class LoginResponse {
  final String status;
  final int statusCode;
  final String message;
  final UserModel? data;
  final String? token;

  LoginResponse({
    required this.status,
    required this.statusCode,
    required this.message,
    this.data,
    this.token,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      status: json['status'],
      statusCode: json['statusCode'],
      message: json['message'],
      data: json['data'] != null ? UserModel.fromJson(json['data']) : null,
      token: json['token'],
    );
  }
}
