// qr_scanner_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class QRScannerPage extends StatefulWidget {
  const QRScannerPage({super.key});

  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage>
    with WidgetsBindingObserver {
  bool isScanned = false;
  bool _disposed = false;
  bool _starting = false;

  final MobileScannerController cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      FocusScope.of(context).unfocus();
      await SystemChannels.textInput.invokeMethod('TextInput.hide');
      await Future.delayed(const Duration(milliseconds: 120));
      if (mounted && !_disposed) _safeStartCamera();
    });
  }

  Future<void> _safeStartCamera() async {
    if (_starting || _disposed) return;

    _starting = true;
    try {
      await cameraController.start();
    } catch (_) {
      await Future.delayed(const Duration(milliseconds: 300));
      try {
        await cameraController.start();
      } catch (_) {}
    }
    _starting = false;
  }

  Future<void> _safeStopCamera() async {
    if (_disposed) return;
    try {
      await cameraController.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    if (!_disposed) {
      _disposed = true;
      try {
        cameraController.stop();
      } catch (_) {}
      try {
        cameraController.dispose();
      } catch (_) {}
    }

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _safeStopCamera();
    } else if (state == AppLifecycleState.resumed) {
      _safeStartCamera();
    }
  }

  // --------------------------
  // GET LOGGED-IN STUDENT ROLL NUMBER
  // --------------------------
  Future<String?> _getStudentRollNo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return null;

    final snap = await FirebaseFirestore.instance
        .collection("students")
        .where("email", isEqualTo: user.email)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;

    return snap.docs.first["rollNo"].toString();
  }

  // --------------------------
  // VALIDATE QR + PASS DATA
  // --------------------------
  Future<void> _validateLecture(String lectureId) async {
    lectureId = lectureId.trim();

    try {
      final doc = await FirebaseFirestore.instance
          .collection("lectures")
          .doc(lectureId)
          .get();

      if (!doc.exists) {
        _showMsg("INVALID QR", true);
        return;
      }

      // Check expiry
      final expiry = doc["expiryAt"];
      final now = DateTime.now().millisecondsSinceEpoch;
      if (expiry is int && expiry < now) {
        _showMsg("QR EXPIRED", true);
        return;
      }

      // Get roll number of logged-in student
      final rollNo = await _getStudentRollNo();
      if (rollNo == null) {
        _showMsg("Error: Student not found!", true);
        return;
      }

      _showMsg("QR VALID ✔", false);
      await Future.delayed(const Duration(milliseconds: 250));

      await _safeStopCamera();
      await Future.delayed(const Duration(milliseconds: 250));

      if (!mounted || _disposed) return;

      Navigator.pushNamed(
        context,
        "/capture-selfie",
        arguments: {
          "lectureId": lectureId,
          "rollNo": rollNo,
        },
      ).then((_) async {
        if (!mounted || _disposed) return;
        setState(() => isScanned = false);
        await _safeStartCamera();
      });
    } catch (e) {
      _showMsg("Validation failed!", true);
    }
  }

  void _showMsg(String msg, bool resetScan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

    if (resetScan) setState(() => isScanned = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan Attendance")),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) async {
              if (isScanned) return;

              final barcode = capture.barcodes.first;
              final code = barcode.rawValue;

              if (code == null || code.trim().isEmpty) {
                _showMsg("Scan failed. Try again.", true);
                return;
              }

              setState(() => isScanned = true);
              await _validateLecture(code.trim());
            },
          ),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
