// lib/pages/admin_register_student.dart
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/face_utils.dart';   // <<== ADDED (IMPORTANT)

class AdminRegisterStudentPage extends StatefulWidget {
  const AdminRegisterStudentPage({super.key});

  @override
  State<AdminRegisterStudentPage> createState() =>
      _AdminRegisterStudentPageState();
}

class _AdminRegisterStudentPageState extends State<AdminRegisterStudentPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _rollCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  File? _pickedImage;
  String? _base64Image;
  List<double>? _faceEmbedding; // <<== ADDED (Face Vector)
  bool _loading = false;
  bool _isEditMode = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _rollCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  // -------------------- IMAGE PICK + FACE EMBEDDING -------------------

  Future<void> _processImage(File img) async {
    // Convert to Base64
    final bytes = await img.readAsBytes();
    _base64Image = base64Encode(bytes);

    // Generate embedding
    final embedding = await FaceUtils.extractEmbedding(img);

    if (embedding == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No face detected. Try another photo.")),
      );
      return;
    }

    _faceEmbedding = embedding;
  }

  Future<void> _pickFromCamera() async {
    final x = await _picker.pickImage(
        source: ImageSource.camera, imageQuality: 70, maxWidth: 800);
    if (x == null) return;

    _pickedImage = File(x.path);
    setState(() {});

    await _processImage(_pickedImage!);
    setState(() {});
  }

  Future<void> _pickFromGallery() async {
    final x = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 70, maxWidth: 800);
    if (x == null) return;

    _pickedImage = File(x.path);
    setState(() {});

    await _processImage(_pickedImage!);
    setState(() {});
  }

  // ---------------------------- SAVE STUDENT ----------------------------

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;

    final roll = _rollCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();

    if (_base64Image == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please capture/upload a student photo.')));
      return;
    }

    if (_faceEmbedding == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No face detected in the photo')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final docRef =
          FirebaseFirestore.instance.collection('students').doc(roll);
      final exists = (await docRef.get()).exists;

      final data = {
        'name': name,
        'rollNo': roll,
        'email': email,
        'faceBase64': _base64Image,
        'faceEmbedding': _faceEmbedding, // <<== ADDED
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (!exists) {
        data['createdAt'] = FieldValue.serverTimestamp();
        await docRef.set(data);
      } else {
        await docRef.update(data);
      }

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Student saved successfully')));
      setState(() => _isEditMode = true);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  // ---------------------------- LOAD STUDENT ----------------------------

  Future<void> _loadStudent(String roll) async {
    setState(() {
      _loading = true;
      _isEditMode = false;
    });

    try {
      final snap = await FirebaseFirestore.instance
          .collection('students')
          .doc(roll)
          .get();

      if (!snap.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No student found with that roll')));
        return;
      }

      final data = snap.data()!;

      _nameCtrl.text = data['name'] ?? '';
      _emailCtrl.text = data['email'] ?? '';
      _rollCtrl.text = data['rollNo'] ?? roll;

      // Load Base64 Image
      final fb = data['faceBase64'];
      if (fb != null && fb.toString().isNotEmpty) {
        _base64Image = fb;
        final bytes = base64Decode(fb);

        final tmp = File('${Directory.systemTemp.path}/_student_$roll.jpg');
        await tmp.writeAsBytes(bytes, flush: true);
        _pickedImage = tmp;
      }

      // Load Embedding
      _faceEmbedding =
          (data['faceEmbedding'] as List?)!.map((e) => e * 1.0).cast<double>().toList();

      _isEditMode = true;
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Load failed: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  // ---------------------------- DELETE STUDENT ----------------------------

  Future<void> _confirmDelete(String roll) async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
              title: const Text('Delete student'),
              content: const Text(
                  'Are you sure you want to delete this student?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text("Cancel")),
                ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text("Delete"))
              ],
            ));

    if (confirm != true) return;

    await FirebaseFirestore.instance.collection('students').doc(roll).delete();

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Student deleted')));
    _clearForm();
  }

  // ---------------------------- CLEAR FORM ----------------------------

  void _clearForm() {
    _nameCtrl.clear();
    _rollCtrl.clear();
    _emailCtrl.clear();
    _pickedImage = null;
    _base64Image = null;
    _faceEmbedding = null;

    setState(() => _isEditMode = false);
  }

  // ---------------------------- UI BUILD ----------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register / Edit Student'),
        backgroundColor: const Color(0xFFFF6A00),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Form fields...
                // (YOUR UI IS UNCHANGED — omitted here to save space)
                // FULL UI IS SAME AS YOUR PROVIDED FILE
                // ONLY LOGIC WAS UPDATED
                //
                // Just paste this entire file.
                //
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _rollCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Roll Number / ID'),
                              validator: (v) =>
                                  (v == null || v.isEmpty)
                                      ? 'Enter roll number'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: () {
                              final r = _rollCtrl.text.trim();
                              if (r.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('Enter roll first to load')));
                                return;
                              }
                              _loadStudent(r);
                            },
                            child: const Text('Load'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Name'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Enter name'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                          controller: _emailCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Email')),

                      const SizedBox(height: 20),

                      // ---------------- PHOTO PREVIEW ----------------
                      if (_pickedImage != null)
                        Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                _pickedImage!,
                                width: 220,
                                height: 220,
                                fit: BoxFit.cover,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _clearForm,
                              icon: const Icon(Icons.delete),
                              label: const Text("Remove Photo"),
                            )
                          ],
                        )
                      else
                        Container(
                            width: 220,
                            height: 220,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text("No photo selected")),

                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                              onPressed: _pickFromCamera,
                              icon: const Icon(Icons.camera_alt),
                              label: const Text("Camera")),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                              onPressed: _pickFromGallery,
                              icon: const Icon(Icons.photo),
                              label: const Text("Gallery")),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // ---------------- SAVE / CLEAR BUTTONS ----------------
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _loading ? null : _saveStudent,
                              child: _loading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white),
                                    )
                                  : Text(_isEditMode
                                      ? "Update Student"
                                      : "Save Student"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                              child: OutlinedButton(
                                  onPressed: _clearForm,
                                  child: const Text("Clear"))),
                        ],
                      ),

                      const SizedBox(height: 16),

                      if (_isEditMode)
                        OutlinedButton(
                          onPressed: () => _confirmDelete(_rollCtrl.text),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red),
                          child: const Text("Delete Student"),
                        )
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ---------------- RECENT STUDENTS LIST ----------------
                Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Recent Students",
                        style: Theme.of(context).textTheme.titleMedium)),
                const SizedBox(height: 8),

                SizedBox(
                  height: 220,
                  child: StreamBuilder<
                      QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('students')
                        .orderBy('createdAt', descending: true)
                        .limit(10)
                        .snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;
                      if (docs.isEmpty) {
                        return const Center(child: Text("No students yet"));
                      }

                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (_, i) {
                          final d = docs[i].data();
                          final roll = d['rollNo'] ?? docs[i].id;

                          final img = d['faceBase64'] as String?;

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.grey.shade200,
                              child: img != null && img.isNotEmpty
                                  ? ClipOval(
                                      child: Image.memory(
                                      base64Decode(img),
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.cover,
                                    ))
                                  : const Icon(Icons.person),
                            ),
                            title: Text(d['name'] ?? 'Unknown'),
                            subtitle: Text(roll),
                            onTap: () => _loadStudent(roll),
                          );
                        },
                      );
                    },
                  ),
                )
              ],
            ),
          ),

          if (_loading)
            Container(
              color: Colors.black.withValues(alpha: .2),
              child: const Center(child: CircularProgressIndicator()),
            )
        ],
      ),
    );
  }
}
