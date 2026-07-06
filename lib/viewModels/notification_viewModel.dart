import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mobile_skripsi/models/notification_model.dart';
import 'package:mobile_skripsi/service/fcm_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;


class NotificationViewModel extends ChangeNotifier {
  final FcmService _fcmService = FcmService();

  List<NotificationModel> _notifications = [];

  // STATE: Loading Indicator
  bool _isLoading = false;
  // STATE: Apakah ada notifikasi baru?
  bool _hasUnreadNotification = false;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  // Getter agar View bisa membaca data (tapi tidak mengubah langsung)
  bool get hasUnreadNotification => _hasUnreadNotification;

  // Constructor: Langsung listen ke service saat ViewModel dibuat
  NotificationViewModel() {
    _initService();
  }

  void _initService() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');

    if (userId != null) {
      await _fcmService.initFCM();

      fetchNotifications();
    }
    // LOGIC: Saat ada pesan masuk di foreground -> ubah state jadi true
    _fcmService.onForegroundMessage.listen((message) {
      _hasUnreadNotification = true;
      fetchNotifications();
      notifyListeners();
    });
  }

  Future<void> fetchNotifications() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final token = prefs.getString('token');

      if (userId == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      final url = Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/notifications/$userId');
      // final url = Uri.parse('http://172.20.10.11:8000/api/notifications/$userId');
      // final url = Uri.parse('http://10.0.2.2:8000/api/notifications/$userId');
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);

        // Asumsi format response Laravel: { "data": [...] }
        if (json['data'] != null) {
          final List data = json['data'];
          _notifications = data.map((e) => NotificationModel.fromJson(e)).toList();
        }
      } else {
        print("Gagal ambil notifikasi: ${response.statusCode}");
      }
    } catch (e) {
      print("Error fetch notifications: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> deleteAllNotifications() async {
    // Kita set loading true agar UI tidak bisa diklik dulu
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final token = prefs.getString('token');

      if (userId == null) return;

      final url = Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/notifications/delete-all/$userId');
      // final url = Uri.parse('http://172.20.10.11:8000/api/notifications/delete-all/$userId');
      // final url = Uri.parse('http://10.0.2.2:8000/api/notifications/delete-all/$userId');

      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        // Jika sukses di server, kosongkan list di aplikasi secara manual
        // agar tidak perlu request ulang (lebih cepat/snappy)
        _notifications.clear();
        _hasUnreadNotification = false; // Reset badge juga
      } else {
        print("Gagal hapus notifikasi: ${response.body}");
      }
    } catch (e) {
      print("Error delete notifications: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  // LOGIC: Dipanggil saat user membuka halaman notifikasi
  void markAsRead() {
    _hasUnreadNotification = false;
    notifyListeners();
  }
}