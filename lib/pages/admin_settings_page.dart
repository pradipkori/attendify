// lib/pages/admin_settings_page.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final _displayNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _loading = false;
  User? user;

  @override
  void initState() {
    super.initState();
    user = FirebaseAuth.instance.currentUser;
    _displayNameCtrl.text = user?.displayName ?? '';
    _emailCtrl.text = user?.email ?? '';
  }

  Future<void> _updateProfile() async {
    setState(() => _loading = true);
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (u == null) throw Exception('No user');

      final newName = _displayNameCtrl.text.trim();
      if (newName.isNotEmpty) {
        await u.updateDisplayName(newName);
      }

      final newEmail = _emailCtrl.text.trim();
      if (newEmail.isNotEmpty && newEmail != u.email) {
        // changing email may require reauth — attempt and catch
        try {
          await u.updateEmail(newEmail);
        } catch (e) {
          // reauth required — inform user
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Changing email requires re-login. Please sign out and sign in again.')));
        }
      }

      await u.reload();
      user = FirebaseAuth.instance.currentUser;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    // navigate to admin login
    Navigator.pushNamedAndRemoveUntil(context, '/admin-login', (route) => false);
  }

  @override
  void dispose() {
    _displayNameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f5f5),
      appBar: AppBar(title: const Text('Admin Settings'), backgroundColor: const Color(0xFFFF6A00)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.orange.shade100,
                  child: Icon(Icons.admin_panel_settings, color: Colors.orange.shade800),
                ),
                title: Text(user?.displayName ?? 'Admin'),
                subtitle: Text(user?.email ?? ''),
              ),
            ),
            const SizedBox(height: 12),
            TextField(controller: _displayNameCtrl, decoration: const InputDecoration(labelText: 'Display Name')),
            const SizedBox(height: 8),
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save),
                    label: _loading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Save'),
                    onPressed: _loading ? null : _updateProfile,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                    onPressed: _signOut,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
