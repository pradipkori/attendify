// lib/pages/selfie_capture_page.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';

import '../utils/face_utils.dart';
import '../utils/face_matcher.dart';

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

  Future<void> _takeSelfie() async {
    if (isCapturing) return;
    isCapturing = true;
    try {
      await Future.delayed(const Duration(milliseconds: 200));
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 70,
        maxWidth: 1000,
      );
      if (!mounted) return;
      if (picked != null) {
        setState(() => _captured = File(picked.path));
        _controller.forward();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Camera error: $e")));
      }
    } finally {
      isCapturing = false;
    }
  }

  /// Load student embeddings from Firestore.
  /// For each student doc:
  /// - if `faceEmbedding` exists -> use it (expects array of numbers)
  /// - else if `faceBase64` exists -> decode and compute embedding (slower)
  Future<List<Map<String, dynamic>>> _loadStudentEmbeddings() async {
    final List<Map<String, dynamic>> list = [];
    final qs = await FirebaseFirestore.instance.collection('students').get();
    for (final doc in qs.docs) {
      final data = doc.data();
      final roll = (data['rollNo'] ?? doc.id).toString();
      // try direct embedding
      if (data.containsKey('faceEmbedding') && data['faceEmbedding'] is List) {
        try {
          final emb = (data['faceEmbedding'] as List).map((e) => (e as num).toDouble()).toList();
          if (emb.isNotEmpty) {
            list.add({'roll': roll, 'embedding': emb});
            continue;
          }
        } catch (_) {}
      }

      // fallback: compute embedding from stored base64 image (if present)
      if (data.containsKey('faceBase64') && data['faceBase64'] is String) {
        try {
          final String b64 = data['faceBase64'] as String;
          if (b64.isNotEmpty) {
            final bytes = base64Decode(b64);
            final tmpDir = await getTemporaryDirectory();
            final tmpFile = File('${tmpDir.path}/student_${doc.id}.jpg');
            await tmpFile.writeAsBytes(bytes, flush: true);
            final emb = await FaceUtils.extractEmbedding(tmpFile);
            if (emb != null) {
              list.add({'roll': roll, 'embedding': emb});
              // optionally remove tmp file to save space
              try { await tmpFile.delete(); } catch (_) {}
              continue;
            }
            try { await tmpFile.delete(); } catch (_) {}
          }
        } catch (_) {}
      }

      // No usable face embedding for this student -> skip
    }
    return list;
  }

  Future<void> _submitAttendance(String lectureId) async {
    if (_captured == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Capture selfie first")));
      return;
    }

    setState(() => isSaving = true);
    try {
      // extract embedding from captured selfie
      final emb = await FaceUtils.extractEmbedding(_captured!);
      if (emb == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No face detected — try again")));
        return;
      }

      // load student embeddings (docs)
      final db = await _loadStudentEmbeddings();
      if (db.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No student embeddings found in database")));
        return;
      }

      // find best match using cosine similarity
      final match = FaceMatcher.findBestMatch(dbEmbeddings: db, inputEmbedding: emb, threshold: 0.80);
      if (match == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error: Student not found!")));
        return;
      }

      final matchedRoll = match['roll'] as String;
      final score = (match['score'] as double).toDouble();

      // Save attendance doc
      final docId = "${lectureId}_$matchedRoll";
      final bytes = await _captured!.readAsBytes();
      final selfieB64 = base64Encode(bytes);

      await FirebaseFirestore.instance.collection('attendances').doc(docId).set({
        'lectureId': lectureId,
        'studentRoll': matchedRoll,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'present',
        'score': score,
        'selfieBase64': selfieB64,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Attendance recorded for $matchedRoll (score ${score.toStringAsFixed(3)})")));
      // navigate to success page if you have one, or pop
      Navigator.pushReplacementNamed(context, "/success", arguments: {'time': DateTime.now().toString(), 'roll': matchedRoll});
    } catch (e, st) {
      debugPrint("submitAttendance error: $e\n$st");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Submit failed: $e")));
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final Map<String, dynamic> data = (args is Map<String, dynamic>) ? args : {};
    final lectureId = data["lectureId"]?.toString() ?? "Unknown";

    return Scaffold(
      appBar: AppBar(title: const Text("Selfie Verification")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text("Lecture: $lectureId", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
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
            const SizedBox(height: 16),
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
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
