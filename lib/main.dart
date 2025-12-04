import 'package:attendify/pages/admin_register_student.dart';
import 'package:attendify/pages/admin_settings_page.dart';
import 'package:attendify/pages/attendance_records_page.dart';
import 'package:attendify/pages/manage_students_page.dart';
import 'package:attendify/pages/qr_scanner_page.dart';
import 'package:attendify/pages/selfie_capture_page.dart';
import 'package:attendify/pages/success_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

// USER IMPORTS
import 'package:provider/provider.dart';
import 'pages/student_provider.dart';
//import 'providers/student_provider.dart';

// PAGES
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

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => StudentProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Smart Attendance System",
      theme: ThemeData(primarySwatch: Colors.indigo),

      // FIRST PAGE
      home: const SplashPage(),

      // ROUTES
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
        '/admin-settings': (context) => const AdminSettingsPage(),
        '/manage-students': (context) => const ManageStudentsPage(),
        '/attendance-records': (context) => const AttendanceRecordsPage(),
        '/admin-register-student': (context) => const AdminRegisterStudentPage(),
      },
    );
  }
}
