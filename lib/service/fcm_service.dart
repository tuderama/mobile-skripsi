import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FcmService {
  Stream<RemoteMessage> get onForegroundMessage => FirebaseMessaging.onMessage;
  initFCM() async{
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('user_id');

    if (userId == null) {
      print("FCM Init Gagal: User ID tidak ditemukan di SharedPreferences.");
      return;
    }

    NotificationSettings settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');

      // 2. Ambil Token saat ini
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        print("FCM Token: $token");
        // Kirim ke server
        await sendTokenToServer(userId, token);
      };

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        print("FCM Token Refreshed: $newToken");
        sendTokenToServer(userId, newToken);
      });
    FirebaseMessaging.onBackgroundMessage(handleNotification);
    } else {
      print('User declined or has not accepted permission');
    }
  }
}

Future<void> sendTokenToServer(int userId, String token) async {
  final url = Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/update-fcm-token');
  // final url = Uri.parse('http://172.20.10.11:8000/api/update-fcm-token');
  // final url = Uri.parse('http://10.0.2.2:8000/api/update-fcm-token');
  try {
    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json", // WAJIB: Agar Laravel baca JSON
        "Accept": "application/json",
      },
      body: jsonEncode({
        "user_id": userId,
        "fcm_token": token,
      }),
    );

    if (response.statusCode == 200) {
      print("Berhasil update token ke server: ${response.body}");
    } else {
      print("Gagal update token: ${response.statusCode} - ${response.body}");
    }
  } catch (e) {
    print("Error koneksi ke server: $e");
  }
}


Future<void> handleNotification(RemoteMessage msg) async{
  print("Background Message: ${msg.notification?.title}");
}