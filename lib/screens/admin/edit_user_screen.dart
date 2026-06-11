import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';

class EditUserScreen extends StatefulWidget {
  final AppUser user;
  const EditUserScreen({super.key, required this.user});

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  DateTime? _birthday;
  late UserRole _role;
  bool _isSaving = false;
  final AuthService _auth = AuthService();

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.user.username ?? '');
    _emailController = TextEditingController(text: widget.user.email);
    _phoneController = TextEditingController(text: widget.user.phone ?? '');
    _birthday = widget.user.birthday;
    _role = widget.user.role;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    final updates = <String, dynamic>{};
    if (_usernameController.text.trim() != (widget.user.username ?? '')) {
      updates['username'] = _usernameController.text.trim().isEmpty ? null : _usernameController.text.trim();
    }
    if (_emailController.text.trim() != widget.user.email) {
      updates['email'] = _emailController.text.trim();
    }
    if (_phoneController.text.trim() != (widget.user.phone ?? '')) {
      updates['phone'] = _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim();
    }
    if (_birthday != widget.user.birthday) {
      updates['birthday'] = _birthday?.toIso8601String();
    }
    if (_role != widget.user.role) {
      updates['role'] = _role.name;
    }
    if (updates.isNotEmpty) {
      await _auth.updateUserProfile(widget.user.uid, updates);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
      Navigator.pop(context, true);
    }
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit User')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextFormField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            ListTile(
              title: Text(_birthday == null ? 'Birthday' : DateFormat.yMMMd().format(_birthday!)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (date != null) setState(() => _birthday = date);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<UserRole>(
              value: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: UserRole.values.map((role) => DropdownMenuItem(value: role, child: Text(role.name))).toList(),
              onChanged: (value) => setState(() => _role = value!),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveChanges,
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
              child: _isSaving ? const CircularProgressIndicator() : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}