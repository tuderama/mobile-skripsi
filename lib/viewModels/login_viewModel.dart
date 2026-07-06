import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:mobile_skripsi/models/login_model.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_skripsi/service/fcm_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginViewModel extends ChangeNotifier {
  bool isLoading = false;
  String? errorMessage;
  LoginResponse? loginResponse;

  Future<bool> login({required String email, required String password}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final url = Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/login');
    // final url = Uri.parse('http://172.20.10.11:8000/api/login');
    // final url = Uri.parse('http://10.0.2.2:8000/api/login');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'login': email, 'password': password}),
      );

      final json = jsonDecode(response.body);

      if (json['status'] == 'success') {
        loginResponse = LoginResponse.fromJson(json);
        final token = loginResponse!.token;
        final int? userId = loginResponse?.data?.id;
        if (token != null && userId != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', token);
          await prefs.setInt('user_id', userId);
        }
        isLoading = false;
        notifyListeners();
        return true;
      } else {
        errorMessage = json['message'] ?? 'Login gagal';
      }
    } catch (e) {
      errorMessage = '${e}';
      print(e);
    }

    isLoading = false;
    notifyListeners();
    return false;
  }
}
