
import 'package:attendify/pages/qr_scanner_page.dart';
import 'package:attendify/pages/selfie_capture_page.dart';
import 'package:attendify/pages/success_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'pages/splash_page.dart';
import 'pages/login_page.dart';
import 'pages/student_login_page.dart';
import 'pages/admin_login_page.dart';
import 'pages/home_page.dart';
import 'pages/profile_page.dart';
import 'pages/settings_page.dart';
import 'pages/attendance_history_page.dart';
import 'pages/admin_dashboard.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Smart Attendance System",
      theme: ThemeData(primarySwatch: Colors.indigo),

      // START SCREEN
      home: const SplashPage(),

      // ALL ROUTES
      routes: {
        '/login': (context) => const LoginPage(),
        '/student-login': (context) => const StudentLoginPage(),
        '/admin-login': (context) => const AdminLoginPage(),
        '/home': (context) => const HomePage(),
        '/profile': (context) => const ProfilePage(),
        '/settings': (context) => const SettingsPage(),
        '/history': (context) => const AttendanceHistoryPage(),
        '/admin-dashboard': (context) => const AdminDashboard(),
        '/scan': (context) => const QRScannerPage(),
        '/capture-selfie': (context) => const SelfieCapturePage(),
        '/success': (context) => const SuccessPage(),

      },
    );
  }
}
