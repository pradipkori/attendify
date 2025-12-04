// lib/pages/manage_students_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageStudentsPage extends StatefulWidget {
  const ManageStudentsPage({super.key});

  @override
  State<ManageStudentsPage> createState() => _ManageStudentsPageState();
}

class _ManageStudentsPageState extends State<ManageStudentsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _search = "";

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _search = _searchController.text.trim().toLowerCase();
      });
    });
  }

  Future<void> _showStudentForm({DocumentSnapshot<Map<String, dynamic>>? doc}) async {
    final isEdit = doc != null;
    final nameCtrl = TextEditingController(text: isEdit ? doc['name'] ?? '' : '');
    final rollCtrl = TextEditingController(text: isEdit ? doc['roll'] ?? '' : '');
    final emailCtrl = TextEditingController(text: isEdit ? doc['email'] ?? '' : '');

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEdit ? 'Edit Student' : 'Add Student'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: rollCtrl, decoration: const InputDecoration(labelText: 'Roll/ID')),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email (optional)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final roll = rollCtrl.text.trim();
              final email = emailCtrl.text.trim();
              if (name.isEmpty || roll.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name and Roll are required')));
                return;
              }
              final col = FirebaseFirestore.instance.collection('students');
              if (isEdit) {
                await col.doc(doc.id).update({'name': name, 'roll': roll, 'email': email});
              } else {
                await col.add({'name': name, 'roll': roll, 'email': email, 'createdAt': FieldValue.serverTimestamp()});
              }
              Navigator.pop(context);
            },
            child: Text(isEdit ? 'Save' : 'Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(String docId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Student'),
        content: const Text('Are you sure you want to delete this student? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await FirebaseFirestore.instance.collection('students').doc(docId).delete();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student deleted')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentsQuery = FirebaseFirestore.instance.collection('students').orderBy('name');

    return Scaffold(
      backgroundColor: const Color(0xfff5f5f5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6A00),
        title: const Text('Manage Students'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: () => _showStudentForm()),
        ],
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or roll',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear), onPressed: () => _searchController.clear())
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),

          // List
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: studentsQuery.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('Error loading students'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs.where((d) {
                  if (_search.isEmpty) return true;
                  final n = (d['name'] ?? '').toString().toLowerCase();
                  final r = (d['roll'] ?? '').toString().toLowerCase();
                  return n.contains(_search) || r.contains(_search);
                }).toList();

                if (docs.isEmpty) {
                  return const Center(child: Text('No students found'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final d = docs[index];
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        title: Text(d['name'] ?? ''),
                        subtitle: Text('Roll: ${d['roll'] ?? ''}${(d['email'] ?? '') != '' ? ' • ${d['email']}' : ''}'),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _showStudentForm(doc: d),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _confirmDelete(d.id),
                          ),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
