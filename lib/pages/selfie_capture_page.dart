// selfie_capture_page.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SelfieCapturePage extends StatefulWidget {
  const SelfieCapturePage({super.key});

  @override
  State<SelfieCapturePage> createState() => _SelfieCapturePageState();
}

class _SelfieCapturePageState extends State<SelfieCapturePage>
    with SingleTickerProviderStateMixin {
  File? _captured;
  bool isSaving = false;
  bool isCapturing = false;

  late AnimationController _controller;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ----------------------------
  // TAKE SELFIE (called when user taps button)
  // ----------------------------
  Future<void> _takeSelfie() async {
    if (isCapturing) return;
    isCapturing = true;

    try {
      // EXTRA safety wait to ensure system freed camera
      await Future.delayed(const Duration(milliseconds: 300));

      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 50, // reduce JPEG size
        maxWidth: 900,
        maxHeight: 1200,
      );

      if (!mounted) return;
      if (picked != null) {
        setState(() => _captured = File(picked.path));
        _controller.forward();
      } else {
        // user cancelled: just return
      }
    } catch (e, st) {
      debugPrint("takeSelfie error: $e\n$st");
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Camera error: $e")));
      }
    } finally {
      isCapturing = false;
    }
  }

  // ----------------------------
  // SUBMIT ATTENDANCE (Firestore)
  // ----------------------------
  Future<void> _submitAttendance(String lectureId) async {
    if (_captured == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Capture selfie first")));
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Not signed in")));
      return;
    }

    setState(() => isSaving = true);

    final docId = "${lectureId}_${user.uid}";

    try {
      await FirebaseFirestore.instance.collection("attendances").doc(docId).set({
        "lectureId": lectureId,
        "studentId": user.uid,
        "imagePath": _captured!.path,
        "createdAt": DateTime.now().millisecondsSinceEpoch,
        "status": "pending",
      });

      if (!mounted) return;

      // go to success page (replace)
      Navigator.pushReplacementNamed(
        context,
        "/success",
        arguments: {"time": DateTime.now().toString()},
      );
    } catch (e, st) {
      debugPrint("submit error: $e\n$st");
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Submit failed: $e")));
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final Map<String, dynamic> data = (args is Map<String, dynamic>) ? args : {};
    final lectureId = (data["lectureId"] ?? "Unknown").toString();

    return Scaffold(
      appBar: AppBar(title: const Text("Selfie Verification")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text("Lecture: $lectureId",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),
            Expanded(
              child: Center(
                child: _captured == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_front, size: 90, color: Colors.indigo.shade300),
                          const SizedBox(height: 12),
                          const Text("Tap OPEN CAMERA to take selfie"),
                        ],
                      )
                    : FadeTransition(
                        opacity: _fade,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(_captured!, width: double.infinity, fit: BoxFit.cover),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            _captured == null
                ? ElevatedButton.icon(
                    onPressed: _takeSelfie,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text("Open Camera"),
                  )
                : (isSaving
                    ? const CircularProgressIndicator()
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () {
                              setState(() {
                                _captured = null;
                                _controller.reset();
                              });
                            },
                            child: const Text("Retake"),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            onPressed: () => _submitAttendance(lectureId),
                            child: const Text("Submit"),
                          ),
                        ],
                      )),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
