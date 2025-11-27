// qr_scanner_page.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  // MAIN CAMERA CONTROLLER
  final MobileScannerController cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Hide keyboard and then start the camera after first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // Defensive: hide keyboard if previous screen left it open
        FocusScope.of(context).unfocus();
        await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
      } catch (_) {}

      // small delay helps avoid race with IME animations on some devices
      await Future.delayed(const Duration(milliseconds: 120));

      if (mounted && !_disposed) {
        await _safeStartCamera();
      }
    });
  }

  // Safely start camera with defense against thrown exceptions
  Future<void> _safeStartCamera() async {
    if (_disposed) return;
    if (_starting) return;
    _starting = true;
    try {
      await cameraController.start();
      debugPrint("Camera started");
    } catch (e) {
      debugPrint("camera start error: $e");
      // If start fails, try a small delay and retry once (helps on some devices)
      try {
        await Future.delayed(const Duration(milliseconds: 300));
        await cameraController.start();
        debugPrint("Camera started on retry");
      } catch (e2) {
        debugPrint("camera start retry failed: $e2");
      }
    } finally {
      _starting = false;
    }
  }

  // Safely stop camera
  Future<void> _safeStopCamera() async {
    if (_disposed) return;
    try {
      await cameraController.stop();
      debugPrint("Camera stopped");
    } catch (e) {
      debugPrint("camera stop error: $e");
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    // Defensive stop + dispose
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

  // Handle app lifecycle so camera does not keep running in background
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // App going to background/overlay -> stop camera
      _safeStopCamera();
    } else if (state == AppLifecycleState.resumed) {
      // App returned to foreground -> restart camera
      _safeStartCamera();
    }
  }

  // -------------------------------
  // VALIDATE LECTURE IN FIRESTORE
  // -------------------------------
  Future<void> _validateLecture(String lectureId) async {
    lectureId = lectureId.trim();
    debugPrint("SCAN DEBUG: $lectureId");

    try {
      final doc = await FirebaseFirestore.instance
          .collection("lectures")
          .doc(lectureId)
          .get();

      if (!doc.exists) {
        _showMsg("INVALID QR", true);
        return;
      }

      final data = doc.data()!;
      final now = DateTime.now().millisecondsSinceEpoch;

      final expiry = data["expiryAt"];
      if (expiry is int && expiry < now) {
        _showMsg("QR EXPIRED", true);
        return;
      }

      _showMsg("VALID QR ✔", false);

      // allow snackbar to appear briefly
      await Future.delayed(const Duration(milliseconds: 200));

      // --- CRITICAL: stop the camera and wait before navigation ---
      await _safeStopCamera();

      // small delay to allow native camera driver to settle on problematic devices
      await Future.delayed(const Duration(milliseconds: 300));

      if (!mounted || _disposed) return;

      // Navigate to selfie capture page. Use push so user can come back.
      // If you prefer replacing scanner, use pushReplacementNamed.
      try {
        Navigator.pushNamed(
          context,
          "/capture-selfie",
          arguments: {"lectureId": lectureId},
        ).then((_) async {
          // When user returns to scanner, re-enable scanning
          if (!mounted || _disposed) return;
          setState(() {
            isScanned = false;
          });
          await _safeStartCamera();
        });
      } catch (navErr) {
        debugPrint("Navigation error: $navErr");
        // If navigation fails, resume camera and reset scanning
        setState(() => isScanned = false);
        await _safeStartCamera();
      }
    } catch (e, st) {
      debugPrint("VALIDATION ERROR → $e\n$st");
      _showMsg("Validation failed!", true);
    }
  }

  void _showMsg(String msg, bool resetScan) {
    if (!mounted || _disposed) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));

    if (resetScan) {
      setState(() => isScanned = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep a dark background so camera preview blends well
    return Scaffold(
      appBar: AppBar(title: const Text("Scan Attendance")),
      body: Stack(
        children: [
          // MobileScanner view
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) async {
              // Prevent double triggering
              if (isScanned) return;

              if (capture.barcodes.isEmpty) {
                _showMsg("Unable to read QR — try again", true);
                return;
              }

              final barcode = capture.barcodes.first;
              final code = barcode.rawValue;

              if (code == null || code.trim().isEmpty) {
                _showMsg("Unable to read QR — try again", true);
                return;
              }

              setState(() => isScanned = true);
              debugPrint("RAW QR → $code");

              // Validate and navigate
              await _validateLecture(code.trim());
            },
          ),

          // Center scanning frame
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

          // Optional: small instruction on top
          Positioned(
            top: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "Align QR code inside the frame",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
