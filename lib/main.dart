import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:mobile_skripsi/firebase_options.dart';
import 'package:mobile_skripsi/service/fcm_service.dart';
import 'package:mobile_skripsi/viewModels/login_viewModel.dart';
import 'package:mobile_skripsi/viewModels/home_viewModel.dart';
import 'package:mobile_skripsi/viewModels/notification_viewModel.dart';
import 'package:mobile_skripsi/views/login_page.dart';
import 'package:mobile_skripsi/views/notifikasi_page.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await FcmService().initFCM();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LoginViewModel()),
        ChangeNotifierProvider(
          create: (_) => HomeViewModel()..loadDevices(),
        ),
        ChangeNotifierProvider(create: (_) => NotificationViewModel())
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: LoginPage(),
      ),
    );
  }
}
