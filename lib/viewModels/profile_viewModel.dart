import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_skripsi/views/login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class ProfileViewModel extends ChangeNotifier {
  UserModel? user;
  bool isLoading = false;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final oldPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  Future<void> fetchProfile() async {
    isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      isLoading = false;
      notifyListeners();
      return;
    }

    final response = await http.get(
      Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/user/profil'),
      // Uri.parse('http://172.20.10.11:8000/api/user/profil'),
      // Uri.parse('http://10.0.2.21:8000/api/user/profil'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final jsonData = jsonDecode(response.body);
      user = UserModel.fromJson(jsonData['data']);

      nameController.text = user!.name;
      emailController.text = user!.email;
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> updateProfileImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 80,
    );

    if (pickedFile == null) return;

    isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      isLoading = false;
      notifyListeners();
      return;
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/user/profil-image'),
      // Uri.parse('http://172.20.10.11:8000/api/user/profil-image'),
      // Uri.parse('http://10.0.2.2:8000/api/user/profil-image'),
    );

    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        pickedFile.path,
      ),
    );

    final response = await request.send();

    if (response.statusCode == 200) {
      await fetchProfile();
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> updateProfile(BuildContext context) async {
    isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      isLoading = false;
      notifyListeners();
      return;
    }

    final response = await http.put(
      Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/user/profil'),
      // Uri.parse('http://172.20.10.11:8000/api/user/profil'),
      // Uri.parse('http://10.0.2.2:8000/api/user/profil'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        "name": nameController.text,
        "email": emailController.text,
        "old_password": oldPasswordController.text,
        "new_password": newPasswordController.text,
        "confirm_password": confirmPasswordController.text,
      }),
    );

    isLoading = false;
    notifyListeners();

    final json = jsonDecode(response.body);

    if (response.statusCode == 200 && json['status'] == 'success') {
      await fetchProfile();

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text("Berhasil", style: GoogleFonts.poppins(fontWeight: FontWeight.w600),),
          content: Text(json['message'], style: GoogleFonts.poppins()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("OK" , style: GoogleFonts.poppins()),
            ),
          ],
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text("Gagal", style: GoogleFonts.poppins(fontWeight: FontWeight.w600),),
          content: Text(json['message'] ?? 'Terjadi kesalahan', style: GoogleFonts.poppins()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("OK", style: GoogleFonts.poppins()),
            ),
          ],
        ),
      );
    }
  }



  Future<void> logout(BuildContext context) async {
    isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      isLoading = false;
      notifyListeners();
      return;
    }

    try {
      await http.post(
        Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/logout'),
        // Uri.parse('http://172.20.10.11:8000/api/logout'),
        // Uri.parse('http://10.0.2.2:8000/api/logout'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    } catch (_) {

    }

    await prefs.remove('token');

    isLoading = false;
    notifyListeners();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }


}
