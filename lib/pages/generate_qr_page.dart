import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GenerateQRPage extends StatefulWidget {
  const GenerateQRPage({super.key});

  @override
  State<GenerateQRPage> createState() => _GenerateQRPageState();
}

class _GenerateQRPageState extends State<GenerateQRPage> {
  String? lectureId;
  int? expiryTime;

  @override
  void initState() {
    super.initState();
    generateQR();
  }

  void generateQR() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 9999);

    setState(() {
      lectureId = "LECTURE_${timestamp}_$random";

      expiryTime = timestamp + (5 * 60 * 1000); // 5 min expiry
    });
  }

  Future<void> saveQRtoFirebase() async {
    final user = FirebaseAuth.instance.currentUser;

    await FirebaseFirestore.instance
        .collection('lectures')
        .doc(lectureId)
        .set({
      'lectureId': lectureId,
      'professorId': user?.uid,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'expiryAt': expiryTime,
      'status': "active",
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("QR saved to Firebase")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Generate QR")),
      body: Center(
        child: Column(
          children: [
            const SizedBox(height: 20),

            const Text(
              "Lecture QR Code",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text(lectureId ?? "Loading..."),

            const SizedBox(height: 20),

            if (lectureId != null)
              QrImageView(
                data: lectureId!,
                size: 260,
                backgroundColor: Colors.white,
              ),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: generateQR,
              child: const Text("Generate New QR"),
            ),

            ElevatedButton(
              onPressed: saveQRtoFirebase,
              child: const Text("Save QR to Firebase"),
            ),
          ],
        ),
      ),
    );
  }
}
